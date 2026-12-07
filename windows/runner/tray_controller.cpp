#include <windows.h>
#include <shellapi.h>
#include <flutter/method_channel.h>
#include <flutter/plugin_registrar_windows.h>
#include <flutter/standard_method_codec.h>

#include <memory>
#include <string>

#include "tray_controller.h"

namespace {

// Custom message posted by the tray icon back to the Flutter window.
constexpr UINT kTrayCallbackMessage = WM_APP + 1;
constexpr UINT kTrayMenuOpen = 40001;
constexpr UINT kTrayMenuBriefing = 40002;
constexpr UINT kTrayMenuSync = 40003;
constexpr UINT kTrayMenuShow = 40004;
constexpr UINT kTrayMenuQuit = 40005;

}  // namespace

TrayController::TrayController(FlutterWindow* window) : window_(window) {}

TrayController::~TrayController() {
  RemoveIcon();
  if (menu_) {
    DestroyMenu(menu_);
    menu_ = nullptr;
  }
}

void TrayController::Register(flutter::BinaryMessenger* messenger,
                              HWND hwnd,
                              HICON icon) {
  hwnd_ = hwnd;
  icon_handle_ = icon;
  channel_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      messenger, "signalis/tray",
      &flutter::StandardMethodCodec::GetInstance());
  channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                 result) { HandleMethodCall(call, std::move(result)); });
  channel_->InvokeMethod("ready", nullptr);
}

void TrayController::HandleMethodCall(
    const flutter::MethodCall<flutter::EncodableValue>& call,
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  const std::string& method = call.method_name();
  if (method == "show") {
    ShowWindow(hwnd_, SW_SHOWNORMAL);
    SetForegroundWindow(hwnd_);
    result->Success();
  } else if (method == "hide") {
    ShowWindow(hwnd_, SW_HIDE);
    result->Success();
  } else if (method == "setTooltip") {
    const auto* args = std::get_if<flutter::EncodableMap>(call.arguments());
    if (args != nullptr) {
      auto it = args->find(flutter::EncodableValue("text"));
      if (it != args->end()) {
        if (const auto* text = std::get_if<std::string>(&it->second)) {
          tooltip_ = *text;
          InstallIcon();
        }
      }
    }
    result->Success();
  } else if (method == "popup") {
    PopupMenu();
    result->Success();
  } else if (method == "quit") {
    PostMessage(hwnd_, WM_CLOSE, 0, 0);
    result->Success();
  } else {
    result->NotImplemented();
  }
}

void TrayController::InstallIcon() {
  if (icon_handle_ == nullptr || hwnd_ == nullptr) {
    return;
  }
  NOTIFYICONDATAW data{};
  data.cbSize = sizeof(NOTIFYICONDATAW);
  data.hWnd = hwnd_;
  data.uID = 1;
  data.uFlags = NIF_ICON | NIF_MESSAGE | NIF_TIP;
  data.uCallbackMessage = kTrayCallbackMessage;
  data.hIcon = icon_handle_;
  const std::wstring wide(tooltip_.begin(), tooltip_.end());
  wcsncpy_s(data.szTip, wide.c_str(), _TRUNCATE);
  installed_ = Shell_NotifyIconW(NIM_ADD, &data) != FALSE;
}

void TrayController::RemoveIcon() {
  if (!installed_ || hwnd_ == nullptr) {
    return;
  }
  NOTIFYICONDATAW data{};
  data.cbSize = sizeof(NOTIFYICONDATAW);
  data.hWnd = hwnd_;
  data.uID = 1;
  Shell_NotifyIconW(NIM_DELETE, &data);
  installed_ = false;
}

bool TrayController::HandleTrayMessage(WPARAM wparam, LPARAM lparam) {
  if (wparam != 1) {
    return false;
  }
  switch (LOWORD(lparam)) {
    case WM_LBUTTONUP:
    case WM_LBUTTONDBLCLK: {
      ShowWindow(hwnd_, SW_SHOWNORMAL);
      SetForegroundWindow(hwnd_);
      Notify("show");
      return true;
    }
    case WM_RBUTTONUP:
    case WM_CONTEXTMENU: {
      PopupMenu();
      return true;
    }
  }
  return true;
}

void TrayController::Notify(const std::string& event) {
  if (channel_) {
    channel_->InvokeMethod("trayEvent",
                           std::make_unique<flutter::EncodableValue>(event));
  }
}

void TrayController::PopupMenu() {
  if (menu_ == nullptr) {
    menu_ = CreatePopupMenu();
    AppendMenuW(menu_, MF_STRING, kTrayMenuShow, L"打开 SIGNALIS");
    AppendMenuW(menu_, MF_STRING, kTrayMenuBriefing, L"打开简报");
    AppendMenuW(menu_, MF_STRING, kTrayMenuSync, L"立即同步");
    AppendMenuW(menu_, MF_SEPARATOR, 0, nullptr);
    AppendMenuW(menu_, MF_STRING, kTrayMenuOpen, L"数据目录");
    AppendMenuW(menu_, MF_SEPARATOR, 0, nullptr);
    AppendMenuW(menu_, MF_STRING, kTrayMenuQuit, L"退出");
  }
  POINT cursor{};
  GetCursorPos(&cursor);
  SetForegroundWindow(hwnd_);
  const UINT command = TrackPopupMenu(
      menu_, TPM_RETURNCMD | TPM_RIGHTBUTTON, cursor.x, cursor.y, 0, hwnd_,
      nullptr);
  switch (command) {
    case kTrayMenuShow:
      ShowWindow(hwnd_, SW_SHOWNORMAL);
      SetForegroundWindow(hwnd_);
      Notify("show");
      break;
    case kTrayMenuBriefing:
      ShowWindow(hwnd_, SW_SHOWNORMAL);
      SetForegroundWindow(hwnd_);
      Notify("briefing");
      break;
    case kTrayMenuSync:
      Notify("sync");
      break;
    case kTrayMenuOpen:
      Notify("dataDir");
      break;
    case kTrayMenuQuit:
      Notify("quit");
      break;
    default:
      break;
  }
}
