#ifndef RUNNER_FLUTTER_WINDOW_H_
#define RUNNER_FLUTTER_WINDOW_H_

#include <flutter/dart_project.h>
#include <flutter/encodable_value.h>
#include <flutter/flutter_view_controller.h>
#include <flutter/method_channel.h>

#include <atomic>
#include <cstdint>
#include <memory>
#include <unordered_map>

#include "win32_window.h"

// A window that does nothing but host a Flutter view.
class FlutterWindow : public Win32Window {
 public:
  // Creates a new FlutterWindow hosting a Flutter view running |project|.
  explicit FlutterWindow(const flutter::DartProject& project);
  virtual ~FlutterWindow();

 protected:
  // Win32Window:
  bool OnCreate() override;
  void OnDestroy() override;
  LRESULT MessageHandler(HWND window, UINT const message, WPARAM const wparam,
                         LPARAM const lparam) noexcept override;

 private:
  // The project to run.
  flutter::DartProject project_;

  // The Flutter instance hosted by this window.
  std::unique_ptr<flutter::FlutterViewController> flutter_controller_;

  // Sends dropped file paths to the Dart side.
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>>
      drag_drop_channel_;

  // Native child view handle subclassed to guard WM_GETOBJECT.
  HWND flutter_view_hwnd_ = nullptr;

  // Shared liveness token for detached background WIC encode threads.
  std::shared_ptr<std::atomic<bool>> alive_ =
      std::make_shared<std::atomic<bool>>(true);

  // UI-thread-owned pending WIC encode MethodResults keyed by request id so
  // background threads never construct or destroy Flutter MethodResult objects.
  uint64_t next_encode_id_ = 1;
  std::unordered_map<
      uint64_t,
      std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>>
      pending_encodes_;
};

#endif  // RUNNER_FLUTTER_WINDOW_H_
