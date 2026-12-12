#include "flutter_window.h"

#include <windows.h>

#include <commctrl.h>
#include <shellapi.h>
#include <shobjidl.h>
#include <wincodec.h>
#include <wrl/client.h>

#include <flutter/standard_method_codec.h>

#include <algorithm>
#include <atomic>
#include <cstdint>
#include <memory>
#include <optional>
#include <string>
#include <thread>
#include <utility>
#include <vector>

#include "flutter/generated_plugin_registrant.h"

namespace {

constexpr UINT_PTR kFlutterViewSubclassId = 1;
constexpr UINT kMsgEncodeDone = WM_APP + 101;

struct EncodeCompletion {
  uint64_t id = 0;
  bool ok = false;
};

// Launches an HTTP(S) URL out-of-process via %SystemRoot%\explorer.exe so
// ShellExecuteW never loads Windows.System.Launcher / RdpShellExecuteRedirector
// into the Flutter STA UI thread or spins a nested COM message pump during
// modal dialog teardown.
bool LaunchUrlOutOfProcess(const std::wstring& url) {
  constexpr size_t kMaxUrlLength = 2048;
  if (url.empty() || url.size() > kMaxUrlLength || url.back() == L'\\') {
    return false;
  }
  for (wchar_t ch : url) {
    if (ch <= 0x20 || ch == L'"') return false;
  }
  wchar_t win_dir[MAX_PATH];
  const UINT len = ::GetWindowsDirectoryW(win_dir, MAX_PATH);
  if (len == 0 || len >= MAX_PATH) return false;
  const std::wstring explorer = std::wstring(win_dir, len) + L"\\explorer.exe";
  const std::wstring cmd = L"\"" + explorer + L"\" \"" + url + L"\"";
  std::vector<wchar_t> cmd_buf(cmd.begin(), cmd.end());
  cmd_buf.push_back(L'\0');

  STARTUPINFOW si{};
  si.cb = sizeof(si);
  PROCESS_INFORMATION pi{};
  const BOOL ok = ::CreateProcessW(explorer.c_str(), cmd_buf.data(), nullptr,
                                   nullptr, FALSE, 0, nullptr, nullptr, &si,
                                   &pi);
  if (!ok) return false;
  ::CloseHandle(pi.hThread);
  ::CloseHandle(pi.hProcess);
  return true;
}

// Opens a local folder out-of-process via %SystemRoot%\explorer.exe so
// ShellExecuteW never runs on Flutter's STA UI thread during modal teardown.
bool OpenFolderOutOfProcess(const std::wstring& raw_path) {
  constexpr size_t kMaxPathLength = 4096;
  if (raw_path.empty() || raw_path.size() > kMaxPathLength) {
    return false;
  }
  std::wstring cleaned = raw_path;
  for (wchar_t ch : cleaned) {
    if (ch < 0x20 || ch == L'"') return false;
  }
  // Avoid trailing backslash escaping the closing quote in CreateProcessW
  // command-line parsing (keep drive root like "C:\\" as "C:\\.").
  while (cleaned.size() > 3 &&
         (cleaned.back() == L'\\' || cleaned.back() == L'/')) {
    cleaned.pop_back();
  }
  if (!cleaned.empty() && cleaned.back() == L'\\') {
    cleaned.push_back(L'.');
  }
  const DWORD attrs = ::GetFileAttributesW(cleaned.c_str());
  if (attrs == INVALID_FILE_ATTRIBUTES ||
      (attrs & FILE_ATTRIBUTE_DIRECTORY) == 0) {
    return false;
  }
  wchar_t win_dir[MAX_PATH];
  const UINT len = ::GetWindowsDirectoryW(win_dir, MAX_PATH);
  if (len == 0 || len >= MAX_PATH) return false;
  const std::wstring explorer = std::wstring(win_dir, len) + L"\\explorer.exe";
  const std::wstring cmd = L"\"" + explorer + L"\" \"" + cleaned + L"\"";
  std::vector<wchar_t> cmd_buf(cmd.begin(), cmd.end());
  cmd_buf.push_back(L'\0');

  STARTUPINFOW si{};
  si.cb = sizeof(si);
  PROCESS_INFORMATION pi{};
  const BOOL ok = ::CreateProcessW(explorer.c_str(), cmd_buf.data(), nullptr,
                                   nullptr, FALSE, 0, nullptr, nullptr, &si,
                                   &pi);
  if (!ok) return false;
  ::CloseHandle(pi.hThread);
  ::CloseHandle(pi.hProcess);
  return true;
}

LRESULT CALLBACK FlutterViewSubclassProc(HWND hwnd,
                                         UINT message,
                                         WPARAM wparam,
                                         LPARAM lparam,
                                         UINT_PTR /*subclass_id*/,
                                         DWORD_PTR /*ref_data*/) {
  // Prevent Flutter Windows 3.50's AccessibilityBridgeWindows from crashing
  // with a null parent dereference (flutter_windows.dll+0x3cf16) when UIA or
  // clipboard/IME monitors send WM_GETOBJECT during modal or tree updates.
  if (message == WM_GETOBJECT) {
    return ::DefWindowProcW(hwnd, message, wparam, lparam);
  }
  return ::DefSubclassProc(hwnd, message, wparam, lparam);
}

bool EncodeRawFileToJpgFileWic(const std::wstring& raw_path,
                               UINT width,
                               UINT height,
                               int quality,
                               const std::wstring& out_path) {
  if (width == 0 || height == 0 || raw_path.empty() || out_path.empty()) {
    return false;
  }

  HANDLE raw_handle = ::CreateFileW(raw_path.c_str(), GENERIC_READ,
                                    FILE_SHARE_READ, nullptr, OPEN_EXISTING,
                                    FILE_FLAG_SEQUENTIAL_SCAN, nullptr);
  if (raw_handle == INVALID_HANDLE_VALUE) {
    return false;
  }

  const HRESULT co_hr = ::CoInitializeEx(nullptr, COINIT_MULTITHREADED);
  const bool need_uninit = SUCCEEDED(co_hr);
  if (FAILED(co_hr) && co_hr != RPC_E_CHANGED_MODE) {
    ::CloseHandle(raw_handle);
    return false;
  }

  bool success = false;
  {
    using Microsoft::WRL::ComPtr;
    ComPtr<IWICImagingFactory> factory;
    HRESULT hr = ::CoCreateInstance(CLSID_WICImagingFactory, nullptr,
                                    CLSCTX_INPROC_SERVER,
                                    IID_PPV_ARGS(&factory));
    ComPtr<IWICStream> stream;
    if (SUCCEEDED(hr)) {
      hr = factory->CreateStream(&stream);
    }
    if (SUCCEEDED(hr)) {
      hr = stream->InitializeFromFilename(out_path.c_str(), GENERIC_WRITE);
    }
    ComPtr<IWICBitmapEncoder> encoder;
    if (SUCCEEDED(hr)) {
      hr = factory->CreateEncoder(GUID_ContainerFormatJpeg, nullptr, &encoder);
    }
    if (SUCCEEDED(hr)) {
      hr = encoder->Initialize(stream.Get(), WICBitmapEncoderNoCache);
    }
    ComPtr<IWICBitmapFrameEncode> frame;
    ComPtr<IPropertyBag2> props;
    if (SUCCEEDED(hr)) {
      hr = encoder->CreateNewFrame(&frame, &props);
    }
    if (SUCCEEDED(hr) && props) {
      PROPBAG2 option{};
      option.pstrName = const_cast<LPOLESTR>(L"ImageQuality");
      VARIANT value;
      ::VariantInit(&value);
      value.vt = VT_R4;
      value.fltVal =
          static_cast<float>(std::clamp(quality, 1, 100)) / 100.0f;
      props->Write(1, &option, &value);
      ::VariantClear(&value);
    }
    if (SUCCEEDED(hr)) {
      hr = frame->Initialize(props.Get());
    }
    if (SUCCEEDED(hr)) {
      hr = frame->SetSize(width, height);
    }
    WICPixelFormatGUID pixel_format = GUID_WICPixelFormat24bppBGR;
    if (SUCCEEDED(hr)) {
      hr = frame->SetPixelFormat(&pixel_format);
    }
    if (SUCCEEDED(hr) && pixel_format == GUID_WICPixelFormat24bppBGR) {
      const UINT bgr_stride = ((width * 3u + 3u) / 4u) * 4u;
      const UINT rgba_stride = width * 4u;
      constexpr UINT kStripRows = 64;
      std::vector<uint8_t> rgba_strip(
          static_cast<size_t>(rgba_stride) * kStripRows);
      std::vector<uint8_t> bgr_strip(
          static_cast<size_t>(bgr_stride) * kStripRows);
      for (UINT y = 0; y < height && SUCCEEDED(hr); y += kStripRows) {
        const UINT rows = std::min(kStripRows, height - y);
        const DWORD need_bytes = rows * rgba_stride;
        DWORD total_read = 0;
        while (total_read < need_bytes) {
          DWORD chunk = 0;
          if (!::ReadFile(raw_handle, rgba_strip.data() + total_read,
                          need_bytes - total_read, &chunk, nullptr) ||
              chunk == 0) {
            hr = E_FAIL;
            break;
          }
          total_read += chunk;
        }
        if (FAILED(hr)) {
          break;
        }
        for (UINT r = 0; r < rows; ++r) {
          const uint8_t* src =
              rgba_strip.data() + static_cast<size_t>(r) * rgba_stride;
          uint8_t* dst =
              bgr_strip.data() + static_cast<size_t>(r) * bgr_stride;
          for (UINT x = 0; x < width; ++x) {
            dst[x * 3u + 0u] = src[x * 4u + 2u];
            dst[x * 3u + 1u] = src[x * 4u + 1u];
            dst[x * 3u + 2u] = src[x * 4u + 0u];
          }
        }
        hr = frame->WritePixels(rows, bgr_stride, rows * bgr_stride,
                                bgr_strip.data());
      }
    } else if (SUCCEEDED(hr)) {
      hr = E_FAIL;
    }
    if (SUCCEEDED(hr)) {
      hr = frame->Commit();
    }
    if (SUCCEEDED(hr)) {
      hr = encoder->Commit();
    }
    success = SUCCEEDED(hr);
  }

  ::CloseHandle(raw_handle);
  if (need_uninit) {
    ::CoUninitialize();
  }
  return success;
}

std::wstring Utf8ToWide(const std::string& value) {
  if (value.empty()) {
    return std::wstring();
  }
  int size = ::MultiByteToWideChar(CP_UTF8, 0, value.data(),
                                   static_cast<int>(value.size()), nullptr, 0);
  if (size <= 0) {
    return std::wstring();
  }
  std::wstring result(size, L'\0');
  ::MultiByteToWideChar(CP_UTF8, 0, value.data(),
                        static_cast<int>(value.size()), result.data(), size);
  return result;
}

std::string WideToUtf8(const std::wstring& value) {
  if (value.empty()) {
    return std::string();
  }
  int size = ::WideCharToMultiByte(CP_UTF8, 0, value.data(),
                                   static_cast<int>(value.size()), nullptr, 0,
                                   nullptr, nullptr);
  if (size <= 0) {
    return std::string();
  }
  std::string result(size, '\0');
  ::WideCharToMultiByte(CP_UTF8, 0, value.data(),
                        static_cast<int>(value.size()), result.data(), size,
                        nullptr, nullptr);
  return result;
}

std::wstring QueryDroppedPath(HDROP drop, UINT index) {
  UINT length = ::DragQueryFileW(drop, index, nullptr, 0);
  if (length == 0) {
    return std::wstring();
  }
  std::vector<wchar_t> buffer(length + 1, L'\0');
  UINT copied = ::DragQueryFileW(drop, index, buffer.data(), length + 1);
  return std::wstring(buffer.data(), copied);
}

bool PickFolderDialog(HWND owner,
                      const std::wstring& title,
                      const std::wstring& initial_dir,
                      std::wstring* out_path,
                      bool* out_cancelled) {
  *out_cancelled = false;
  out_path->clear();

  IFileOpenDialog* dialog = nullptr;
  HRESULT hr = ::CoCreateInstance(CLSID_FileOpenDialog, nullptr,
                                  CLSCTX_INPROC_SERVER,
                                  IID_PPV_ARGS(&dialog));
  if (FAILED(hr) || dialog == nullptr) {
    return false;
  }

  FILEOPENDIALOGOPTIONS options = 0;
  if (SUCCEEDED(dialog->GetOptions(&options))) {
    dialog->SetOptions(options | FOS_PICKFOLDERS | FOS_FORCEFILESYSTEM |
                       FOS_NOCHANGEDIR | FOS_PATHMUSTEXIST);
  }

  if (!title.empty()) {
    dialog->SetTitle(title.c_str());
  }

  if (!initial_dir.empty()) {
    IShellItem* initial_item = nullptr;
    if (SUCCEEDED(::SHCreateItemFromParsingName(
            initial_dir.c_str(), nullptr, IID_PPV_ARGS(&initial_item))) &&
        initial_item != nullptr) {
      dialog->SetFolder(initial_item);
      initial_item->Release();
    }
  }

  hr = dialog->Show(owner);
  if (hr == HRESULT_FROM_WIN32(ERROR_CANCELLED)) {
    *out_cancelled = true;
    dialog->Release();
    return true;
  }
  if (FAILED(hr)) {
    dialog->Release();
    return false;
  }

  IShellItem* selected = nullptr;
  hr = dialog->GetResult(&selected);
  dialog->Release();
  if (FAILED(hr) || selected == nullptr) {
    return false;
  }

  PWSTR raw_path = nullptr;
  hr = selected->GetDisplayName(SIGDN_FILESYSPATH, &raw_path);
  selected->Release();
  if (FAILED(hr) || raw_path == nullptr) {
    return false;
  }

  *out_path = raw_path;
  ::CoTaskMemFree(raw_path);
  return true;
}

}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }
  // Win32Window::Create calls Destroy() -> OnDestroy() before CreateWindow(),
  // which clears alive_. Restore it here so background WIC encode threads post
  // kMsgEncodeDone back to this window and resolve MethodResult immediately.
  alive_->store(true);

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  flutter_view_hwnd_ = flutter_controller_->view()->GetNativeWindow();
  SetChildContent(flutter_view_hwnd_);
  if (flutter_view_hwnd_ != nullptr) {
    ::SetWindowSubclass(flutter_view_hwnd_, FlutterViewSubclassProc,
                        kFlutterViewSubclassId, 0);
  }

  // Accept file/folder drops without requiring a plugin or elevated rights.
  ::DragAcceptFiles(GetHandle(), TRUE);
  drag_drop_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(), "gearlab/drag_drop",
          &flutter::StandardMethodCodec::GetInstance());
  drag_drop_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                 result) {
        if (call.method_name() == "setDarkMode") {
          const auto* dark = std::get_if<bool>(call.arguments());
          if (dark == nullptr) {
            result->Error("bad_args", "Expected a bool");
            return;
          }
          SetPreferredDarkMode(*dark);
          result->Success();
          return;
        }
        if (call.method_name() == "pickFolder") {
          std::wstring title;
          std::wstring initial_dir;
          if (const auto* args =
                  std::get_if<flutter::EncodableMap>(call.arguments())) {
            const auto title_it =
                args->find(flutter::EncodableValue("title"));
            if (title_it != args->end()) {
              if (const auto* value =
                      std::get_if<std::string>(&title_it->second)) {
                title = Utf8ToWide(*value);
              }
            }
            const auto dir_it =
                args->find(flutter::EncodableValue("initialDirectory"));
            if (dir_it != args->end()) {
              if (const auto* value =
                      std::get_if<std::string>(&dir_it->second)) {
                initial_dir = Utf8ToWide(*value);
              }
            }
          }
          std::wstring picked;
          bool cancelled = false;
          if (!PickFolderDialog(GetHandle(), title, initial_dir, &picked,
                                &cancelled)) {
            result->Error("pick_failed", "Could not open folder picker");
            return;
          }
          if (cancelled || picked.empty()) {
            result->Success();
            return;
          }
          result->Success(flutter::EncodableValue(WideToUtf8(picked)));
          return;
        }
        if (call.method_name() == "openFolder") {
          const auto* path = std::get_if<std::string>(call.arguments());
          if (path == nullptr) {
            result->Error("bad_args", "Expected a folder path");
            return;
          }
          const std::wstring wide = Utf8ToWide(*path);
          result->Success(
              flutter::EncodableValue(OpenFolderOutOfProcess(wide)));
          return;
        }
        if (call.method_name() == "openUrl") {
          const auto* url = std::get_if<std::string>(call.arguments());
          if (url == nullptr ||
              (url->rfind("https://", 0) != 0 &&
               url->rfind("http://", 0) != 0)) {
            result->Success(flutter::EncodableValue(false));
            return;
          }
          const std::wstring wide = Utf8ToWide(*url);
          result->Success(flutter::EncodableValue(LaunchUrlOutOfProcess(wide)));
          return;
        }
        if (call.method_name() == "encodeJpgFromRawFile") {
          const auto* args =
              std::get_if<flutter::EncodableMap>(call.arguments());
          if (args == nullptr) {
            result->Success(flutter::EncodableValue(false));
            return;
          }
          auto get_int = [&](const char* key) -> int {
            const auto it = args->find(flutter::EncodableValue(key));
            if (it == args->end()) return 0;
            if (const auto* v32 = std::get_if<int32_t>(&it->second)) {
              return static_cast<int>(*v32);
            }
            if (const auto* v64 = std::get_if<int64_t>(&it->second)) {
              return static_cast<int>(*v64);
            }
            return 0;
          };
          const auto raw_it = args->find(flutter::EncodableValue("rawPath"));
          const auto path_it = args->find(flutter::EncodableValue("path"));
          if (raw_it == args->end() || path_it == args->end()) {
            result->Success(flutter::EncodableValue(false));
            return;
          }
          const auto* raw_ptr = std::get_if<std::string>(&raw_it->second);
          const auto* path_ptr = std::get_if<std::string>(&path_it->second);
          const int width = get_int("width");
          const int height = get_int("height");
          const int quality = get_int("quality");
          if (raw_ptr == nullptr || path_ptr == nullptr || width <= 0 ||
              height <= 0) {
            result->Success(flutter::EncodableValue(false));
            return;
          }
          std::wstring wide_raw = Utf8ToWide(*raw_ptr);
          std::wstring wide_path = Utf8ToWide(*path_ptr);
          HWND target_hwnd = GetHandle();
          std::shared_ptr<std::atomic<bool>> alive = alive_;
          const uint64_t encode_id = next_encode_id_++;
          pending_encodes_.emplace(encode_id, std::move(result));
          auto* completion = new EncodeCompletion{encode_id, false};
          std::thread([raw_path = std::move(wide_raw),
                       w = static_cast<UINT>(width),
                       h = static_cast<UINT>(height), quality,
                       out_path = std::move(wide_path), target_hwnd, alive,
                       completion]() mutable {
            completion->ok =
                EncodeRawFileToJpgFileWic(raw_path, w, h, quality, out_path);
            ::DeleteFileW(raw_path.c_str());
            if (!alive->load() ||
                !::PostMessageW(target_hwnd, kMsgEncodeDone, 0,
                                reinterpret_cast<LPARAM>(completion))) {
              delete completion;
            }
          }).detach();
          return;
        }
        result->NotImplemented();
      });

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  alive_->store(false);
  pending_encodes_.clear();
  drag_drop_channel_.reset();
  if (flutter_view_hwnd_ != nullptr) {
    ::RemoveWindowSubclass(flutter_view_hwnd_, FlutterViewSubclassProc,
                           kFlutterViewSubclassId);
    flutter_view_hwnd_ = nullptr;
  }
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  if (message == kMsgEncodeDone) {
    std::unique_ptr<EncodeCompletion> completion(
        reinterpret_cast<EncodeCompletion*>(lparam));
    if (completion) {
      auto it = pending_encodes_.find(completion->id);
      if (it != pending_encodes_.end()) {
        auto result = std::move(it->second);
        pending_encodes_.erase(it);
        if (result && flutter_controller_) {
          result->Success(flutter::EncodableValue(completion->ok));
        }
      }
    }
    return 0;
  }
  if (message == WM_GETOBJECT) {
    return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
  }
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_GETMINMAXINFO: {
      auto* info = reinterpret_cast<MINMAXINFO*>(lparam);
      const UINT dpi = ::GetDpiForWindow(hwnd);
      const double scale = (dpi == 0 ? 96 : dpi) / 96.0;
      LONG min_width = static_cast<LONG>(960 * scale);
      LONG min_height = static_cast<LONG>(560 * scale);
      HMONITOR monitor =
          ::MonitorFromWindow(hwnd, MONITOR_DEFAULTTONEAREST);
      MONITORINFO monitor_info{};
      monitor_info.cbSize = sizeof(MONITORINFO);
      if (monitor != nullptr && ::GetMonitorInfoW(monitor, &monitor_info)) {
        const LONG work_width =
            monitor_info.rcWork.right - monitor_info.rcWork.left;
        const LONG work_height =
            monitor_info.rcWork.bottom - monitor_info.rcWork.top;
        if (work_width > 0 && min_width > work_width) {
          min_width = work_width;
        }
        if (work_height > 0 && min_height > work_height) {
          min_height = work_height;
        }
      }
      info->ptMinTrackSize.x = min_width;
      info->ptMinTrackSize.y = min_height;
      return 0;
    }
    case WM_FONTCHANGE:
      if (flutter_controller_ && flutter_controller_->engine()) {
        flutter_controller_->engine()->ReloadSystemFonts();
      }
      break;
    case WM_DROPFILES: {
      HDROP drop = reinterpret_cast<HDROP>(wparam);
      UINT count = ::DragQueryFileW(drop, 0xFFFFFFFF, nullptr, 0);
      flutter::EncodableList paths;
      for (UINT i = 0; i < count; ++i) {
        std::wstring path = QueryDroppedPath(drop, i);
        if (!path.empty()) {
          paths.push_back(flutter::EncodableValue(WideToUtf8(path)));
        }
      }
      ::DragFinish(drop);
      if (drag_drop_channel_ && !paths.empty()) {
        drag_drop_channel_->InvokeMethod(
            "drop", std::make_unique<flutter::EncodableValue>(paths));
      }
      return 0;
    }
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
