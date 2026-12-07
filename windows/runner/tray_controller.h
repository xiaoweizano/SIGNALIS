#ifndef RUNNER_TRAY_CONTROLLER_H_
#define RUNNER_TRAY_CONTROLLER_H_

#include <windows.h>

#include <flutter/binary_messenger.h>
#include <flutter/encodable_value.h>
#include <flutter/method_channel.h>
#include <flutter/method_result.h>

#include <memory>
#include <string>

class FlutterWindow;

/// Owns the Windows notification-area (system tray) icon and menu, and bridges
/// it to Dart over the `signalis/tray` method channel.
///
/// Kept out of the general library so it only drags shell32 into the runner.
class TrayController {
 public:
  explicit TrayController(FlutterWindow* window);
  ~TrayController();

  TrayController(const TrayController&) = delete;
  TrayController& operator=(const TrayController&) = delete;

  /// Wires up the method channel; called once the engine is available.
  void Register(flutter::BinaryMessenger* messenger, HWND hwnd, HICON icon);

  /// Handles clicks on the tray icon. Returns true when consumed.
  bool HandleTrayMessage(WPARAM wparam, LPARAM lparam);

  void RemoveIcon();

  static constexpr UINT kCallbackMessage = WM_APP + 1;

 private:
  void HandleMethodCall(
      const flutter::MethodCall<flutter::EncodableValue>& call,
      std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);
  void InstallIcon();
  void PopupMenu();
  void Notify(const std::string& event);

  FlutterWindow* window_;
  HWND hwnd_ = nullptr;
  HICON icon_handle_ = nullptr;
  HMENU menu_ = nullptr;
  bool installed_ = false;
  std::string tooltip_ = "SIGNALIS";

  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel_;
};

#endif  // RUNNER_TRAY_CONTROLLER_H_
