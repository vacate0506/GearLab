#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include "flutter_window.h"
#include "utils.h"

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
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
