#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include <atomic>
#include <cstdint>
#include <cstdio>

#include "flutter_window.h"
#include "utils.h"

namespace {

std::atomic<bool> g_in_crash_handler{false};
char g_crash_buf[4096]{};

void FormatAddressWithModule(void* addr, char* out, size_t out_size) {
  HMODULE mod = nullptr;
  if (addr != nullptr &&
      ::GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS |
                               GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT,
                           reinterpret_cast<LPCWSTR>(addr), &mod) &&
      mod != nullptr) {
    wchar_t mod_path[MAX_PATH]{};
    const DWORD len = ::GetModuleFileNameW(mod, mod_path, MAX_PATH);
    const wchar_t* base_name = mod_path;
    for (DWORD i = 0; i < len; ++i) {
      if (mod_path[i] == L'\\' || mod_path[i] == L'/') {
        base_name = mod_path + i + 1;
      }
    }
    char narrow_name[128]{};
    ::WideCharToMultiByte(CP_UTF8, 0, base_name, -1, narrow_name,
                          sizeof(narrow_name), nullptr, nullptr);
    const uintptr_t offset =
        reinterpret_cast<uintptr_t>(addr) - reinterpret_cast<uintptr_t>(mod);
    std::snprintf(out, out_size, "%s+0x%llx (0x%p)", narrow_name,
                  static_cast<unsigned long long>(offset), addr);
    return;
  }
  std::snprintf(out, out_size, "<unknown> (0x%p)", addr);
}

// Minimal, stack-safe, UEF-only crash summary writer (no dynamic DLL loads,
// no minidumps, static buffer with clamped length, single-file overwrite).
LONG WINAPI GearLabUnhandledExceptionFilter(EXCEPTION_POINTERS* ep) {
  if (ep == nullptr || ep->ExceptionRecord == nullptr) {
    return EXCEPTION_CONTINUE_SEARCH;
  }
  if (ep->ExceptionRecord->ExceptionCode == EXCEPTION_STACK_OVERFLOW) {
    return EXCEPTION_CONTINUE_SEARCH;
  }
  if (g_in_crash_handler.exchange(true)) {
    return EXCEPTION_CONTINUE_SEARCH;
  }

  wchar_t temp_dir[MAX_PATH]{};
  const DWORD dir_len = ::GetTempPathW(MAX_PATH, temp_dir);
  if (dir_len == 0 || dir_len + 24 >= MAX_PATH) {
    g_in_crash_handler.store(false);
    return EXCEPTION_CONTINUE_SEARCH;
  }

  wchar_t log_path[MAX_PATH]{};
  std::swprintf(log_path, MAX_PATH, L"%sgearlab_crash.log", temp_dir);
  HANDLE file = ::CreateFileW(log_path, GENERIC_WRITE, FILE_SHARE_READ,
                              nullptr, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL,
                              nullptr);
  if (file != INVALID_HANDLE_VALUE) {
    SYSTEMTIME st{};
    ::GetLocalTime(&st);
    size_t pos = 0;
    constexpr size_t kBufCap = sizeof(g_crash_buf);
    auto append = [&](const char* text) {
      if (pos + 1 >= kBufCap) return;
      const size_t avail = kBufCap - pos;
      const int n = std::snprintf(g_crash_buf + pos, avail, "%s", text);
      if (n <= 0) return;
      const size_t wrote = static_cast<size_t>(n);
      pos += (wrote < avail) ? wrote : (avail - 1);
    };

    char line[256]{};
    std::snprintf(
        line, sizeof(line),
        "GearLab Crash %04u-%02u-%02u %02u:%02u:%02u PID=%lu TID=%lu\r\n",
        st.wYear, st.wMonth, st.wDay, st.wHour, st.wMinute, st.wSecond,
        ::GetCurrentProcessId(), ::GetCurrentThreadId());
    append(line);

    const EXCEPTION_RECORD* rec = ep->ExceptionRecord;
    char addr_desc[192]{};
    FormatAddressWithModule(rec->ExceptionAddress, addr_desc,
                            sizeof(addr_desc));
    std::snprintf(line, sizeof(line),
                  "Code=0x%08lx Addr=%s Params=%lu\r\n",
                  static_cast<unsigned long>(rec->ExceptionCode), addr_desc,
                  static_cast<unsigned long>(rec->NumberParameters));
    append(line);
    if (rec->NumberParameters >= 2) {
      std::snprintf(
          line, sizeof(line), "AccessType=%llu TargetAddr=0x%llx\r\n",
          static_cast<unsigned long long>(rec->ExceptionInformation[0]),
          static_cast<unsigned long long>(rec->ExceptionInformation[1]));
      append(line);
    }

    void* frames[24]{};
    const USHORT captured = ::CaptureStackBackTrace(0, 24, frames, nullptr);
    for (USHORT i = 0; i < captured; ++i) {
      char frame_desc[192]{};
      FormatAddressWithModule(frames[i], frame_desc, sizeof(frame_desc));
      std::snprintf(line, sizeof(line), "  #%02u %s\r\n", i, frame_desc);
      append(line);
    }

    DWORD written = 0;
    ::WriteFile(file, g_crash_buf, static_cast<DWORD>(pos), &written, nullptr);
    ::FlushFileBuffers(file);
    ::CloseHandle(file);
  }

  g_in_crash_handler.store(false);
  return EXCEPTION_CONTINUE_SEARCH;
}

}  // namespace

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  ::SetUnhandledExceptionFilter(GearLabUnhandledExceptionFilter);
  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(1360, 860);
  if (!window.Create(L"GearLab", origin, size)) {
    return EXIT_FAILURE;
  }
  ::SetUnhandledExceptionFilter(GearLabUnhandledExceptionFilter);
  // Clamp the initial window size to the monitor work area (excluding the
  // taskbar) and center it so small or high-DPI laptop screens never clip the
  // bottom action bar behind the taskbar.
  HMONITOR monitor =
      ::MonitorFromWindow(window.GetHandle(), MONITOR_DEFAULTTONEAREST);
  MONITORINFO monitor_info{};
  monitor_info.cbSize = sizeof(MONITORINFO);
  RECT work_area{};
  bool has_work_area = false;
  if (monitor != nullptr && ::GetMonitorInfoW(monitor, &monitor_info)) {
    work_area = monitor_info.rcWork;
    has_work_area = true;
  } else if (::SystemParametersInfoW(SPI_GETWORKAREA, 0, &work_area, 0)) {
    has_work_area = true;
  }
  RECT window_rect{};
  if (has_work_area && ::GetWindowRect(window.GetHandle(), &window_rect)) {
    const int work_width = work_area.right - work_area.left;
    const int work_height = work_area.bottom - work_area.top;
    const int raw_width = window_rect.right - window_rect.left;
    const int raw_height = window_rect.bottom - window_rect.top;
    const int target_width =
        (work_width > 0 && raw_width > work_width) ? work_width : raw_width;
    const int target_height =
        (work_height > 0 && raw_height > work_height) ? work_height : raw_height;
    const int x = work_area.left + (work_width - target_width) / 2;
    const int y = work_area.top + (work_height - target_height) / 2;
    ::SetWindowPos(window.GetHandle(), nullptr, x, y, target_width,
                   target_height, SWP_NOZORDER | SWP_NOACTIVATE);
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}
