#include "permission_master_plugin.h"

// This must be included before many other Windows headers.
#include <windows.h>
#include <VersionHelpers.h>
#include <flutter/plugin_registrar_windows.h>
#include <flutter/standard_message_codec.h>
#include <mfapi.h>
#include <mfidl.h>
#include <mfreadwrite.h>
#include <mmdeviceapi.h>
#include <endpointvolume.h>
#include <functiondiscoverykeys_devpkey.h>
#include <shellapi.h>
#include <winsvc.h>
#include <winreg.h>

#include <algorithm>
#include <cctype>
#include <cmath>
#include <cstdlib>
#include <cstring>
#include <optional>
#include <sstream>
#include <string>
#include <vector>

#pragma comment(lib, "mf.lib")
#pragma comment(lib, "mfplat.lib")
#pragma comment(lib, "mfreadwrite.lib")
#pragma comment(lib, "mfuuid.lib")
#pragma comment(lib, "ole32.lib")
#pragma comment(lib, "shell32.lib")
#pragma comment(lib, "windowsapp.lib")

namespace permission_master {
namespace {

class WindowsPermissionHelper {
 public:
  static std::string CheckCameraPermissionWindows() {
    if (IsCapabilityDenied("camera")) return "DENIED";
    HRESULT hr = CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);
    const bool com_initialized = SUCCEEDED(hr);
    if (FAILED(hr) && hr != RPC_E_CHANGED_MODE) return "DENIED";
    hr = MFStartup(MF_VERSION);
    if (FAILED(hr)) {
      if (com_initialized) CoUninitialize();
      return "DENIED";
    }
    IMFAttributes* attributes = nullptr;
    IMFActivate** devices = nullptr;
    UINT32 count = 0;
    if (SUCCEEDED(hr = MFCreateAttributes(&attributes, 1))) {
      hr = attributes->SetGUID(MF_DEVSOURCE_ATTRIBUTE_SOURCE_TYPE,
                               MF_DEVSOURCE_ATTRIBUTE_SOURCE_TYPE_VIDCAP_GUID);
    }
    if (SUCCEEDED(hr)) hr = MFEnumDeviceSources(attributes, &devices, &count);
    std::string result = "NOT_AVAILABLE";
    if (SUCCEEDED(hr) && count != 0) {
      IMFMediaSource* source = nullptr;
      hr = devices[0]->ActivateObject(__uuidof(IMFMediaSource),
                                      reinterpret_cast<void**>(&source));
      if (SUCCEEDED(hr)) {
        result = "GRANTED";
        source->Release();
      } else {
        result = "DENIED";
      }
    }
    if (devices != nullptr) {
      for (UINT32 i = 0; i < count; ++i) devices[i]->Release();
      CoTaskMemFree(devices);
    }
    if (attributes != nullptr) attributes->Release();
    MFShutdown();
    if (com_initialized) CoUninitialize();
    return result;
  }

  static std::string CheckMicrophonePermissionWindows() {
    if (IsCapabilityDenied("microphone")) return "DENIED";
    HRESULT hr = CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);
    const bool com_initialized = SUCCEEDED(hr);
    if (FAILED(hr) && hr != RPC_E_CHANGED_MODE) return "DENIED";
    IMMDeviceEnumerator* enumerator = nullptr;
    hr = CoCreateInstance(__uuidof(MMDeviceEnumerator), nullptr, CLSCTX_ALL,
                          __uuidof(IMMDeviceEnumerator),
                          reinterpret_cast<void**>(&enumerator));
    std::string result = "DENIED";
    if (SUCCEEDED(hr) && enumerator != nullptr) {
      IMMDevice* device = nullptr;
      if (SUCCEEDED(enumerator->GetDefaultAudioEndpoint(eCapture, eConsole,
                                                         &device))) {
        result = "GRANTED";
        device->Release();
      }
      enumerator->Release();
    }
    if (com_initialized) CoUninitialize();
    return result;
  }

  static bool ReadRegString(HKEY root, const std::string& subkey,
                            const char* value_name, std::string& out) {
    HKEY key = nullptr;
    if (RegOpenKeyExA(root, subkey.c_str(), 0, KEY_READ, &key) != ERROR_SUCCESS)
      return false;
    DWORD type = 0;
    DWORD bytes = 0;
    LONG result = RegQueryValueExA(key, value_name, nullptr, &type, nullptr, &bytes);
    if (result != ERROR_SUCCESS || (type != REG_SZ && type != REG_EXPAND_SZ) ||
        bytes == 0) {
      RegCloseKey(key);
      return false;
    }
    std::vector<char> buffer(bytes + 1, 0);
    result = RegQueryValueExA(key, value_name, nullptr, &type,
                              reinterpret_cast<LPBYTE>(buffer.data()), &bytes);
    RegCloseKey(key);
    if (result != ERROR_SUCCESS) return false;
    out.assign(buffer.data(), strnlen(buffer.data(), buffer.size()));
    return true;
  }

  static bool ReadRegDword(HKEY root, const std::string& subkey,
                           const char* value_name, DWORD& out) {
    HKEY key = nullptr;
    if (RegOpenKeyExA(root, subkey.c_str(), 0, KEY_READ, &key) != ERROR_SUCCESS)
      return false;
    DWORD type = 0;
    DWORD bytes = sizeof(out);
    LONG result = RegQueryValueExA(key, value_name, nullptr, &type,
                                   reinterpret_cast<LPBYTE>(&out), &bytes);
    RegCloseKey(key);
    return result == ERROR_SUCCESS && type == REG_DWORD && bytes == sizeof(out);
  }

  static bool IsCapabilityDenied(const std::string& capability) {
    const std::string key =
        "SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\CapabilityAccessManager\\"
        "ConsentStore\\" + capability;
    std::string value;
    return ReadRegString(HKEY_CURRENT_USER, key, "Value", value) &&
           _stricmp(value.c_str(), "Deny") == 0;
  }

  static bool IsLocationServiceRunning() {
    SC_HANDLE manager = OpenSCManagerA(nullptr, nullptr, SC_MANAGER_CONNECT);
    if (manager == nullptr) return false;
    SC_HANDLE service = OpenServiceA(manager, "lfsvc", SERVICE_QUERY_STATUS);
    if (service == nullptr) {
      CloseServiceHandle(manager);
      return false;
    }
    SERVICE_STATUS_PROCESS status = {};
    DWORD bytes = 0;
    const BOOL ok = QueryServiceStatusEx(service, SC_STATUS_PROCESS_INFO,
                                         reinterpret_cast<LPBYTE>(&status),
                                         sizeof(status), &bytes);
    CloseServiceHandle(service);
    CloseServiceHandle(manager);
    return ok && status.dwCurrentState == SERVICE_RUNNING;
  }

  static bool ConsentDenied(HKEY root, const std::string& key) {
    std::string text;
    if (ReadRegString(root, key, "Value", text) &&
        _stricmp(text.c_str(), "Deny") == 0) return true;
    DWORD value = 1;
    return ReadRegDword(root, key, "Value", value) && value == 0;
  }

  static std::string CheckLocationPermissionWindows() {
    if (!IsLocationServiceRunning()) return "DENIED";
    const std::string consent =
        "SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\CapabilityAccessManager\\"
        "ConsentStore\\location";
    if (ConsentDenied(HKEY_LOCAL_MACHINE, consent) ||
        ConsentDenied(HKEY_CURRENT_USER, consent)) return "DENIED";
    const std::string legacy =
        "SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\DeviceAccess\\Global\\"
        "{BFA794E4-F964-4FDB-90F6-51056BFE4B44}";
    DWORD value = 1;
    if (ReadRegDword(HKEY_CURRENT_USER, legacy, "Value", value) && value == 0)
      return "DENIED";
    const std::string privacy =
        "SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Privacy";
    if (ReadRegDword(HKEY_CURRENT_USER, privacy,
                     "TailoredExperiencesWithDiagnosticDataEnabled", value) &&
        value == 0)
      return "DENIED";
    return "GRANTED";
  }

  static std::string CheckNotificationPermissionWindows() { return "GRANTED"; }
  static std::string CheckRadiosPermissionWindows() { return "GRANTED"; }
  static std::string CheckVoiceActivationPermissionWindows() {
    return CheckMicrophonePermissionWindows();
  }
  static std::string CheckEmailPermissionWindows() { return "NOT_APPLICABLE"; }
};

const char* const kStoragePath = "Software\\permission_master\\PermissionMaster";
const char* const kStoragePrefix = "PM1|";

bool Unescape(const std::string& input, std::string& output) {
  output.clear();
  bool escaped = false;
  for (char c : input) {
    if (escaped) {
      switch (c) {
        case '\\': output += '\\'; break;
        case ';': output += ';'; break;
        case '=': output += '='; break;
        case 'n': output += '\n'; break;
        case 'r': output += '\r'; break;
        default: return false;
      }
      escaped = false;
    } else if (c == '\\') {
      escaped = true;
    } else {
      output += c;
    }
  }
  return !escaped;
}

bool DeserializeStorage(const std::string& encoded, ::flutter::EncodableMap& output) {
  if (encoded.compare(0, std::strlen(kStoragePrefix), kStoragePrefix) != 0)
    return false;
  std::vector<std::string> entries;
  std::string current;
  bool escaped = false;
  for (size_t i = std::strlen(kStoragePrefix); i < encoded.size(); ++i) {
    const char c = encoded[i];
    if (!escaped && c == ';') {
      entries.push_back(current);
      current.clear();
    } else {
      current += c;
      if (c == '\\' && !escaped) escaped = true;
      else escaped = false;
    }
  }
  if (!current.empty() || encoded.size() > std::strlen(kStoragePrefix))
    entries.push_back(current);
  for (const auto& entry : entries) {
    size_t separator = std::string::npos;
    escaped = false;
    for (size_t i = 0; i < entry.size(); ++i) {
      if (!escaped && entry[i] == '=') { separator = i; break; }
      if (entry[i] == '\\' && !escaped) escaped = true;
      else escaped = false;
    }
    if (separator == std::string::npos) return false;
    std::string key;
    std::string value;
    if (!Unescape(entry.substr(0, separator), key) ||
        !Unescape(entry.substr(separator + 1), value)) return false;
    output[::flutter::EncodableValue(key)] = ::flutter::EncodableValue(value);
  }
  return true;
}

void OpenSettings(const char* uri) {
  ShellExecuteA(nullptr, "open", uri, nullptr, nullptr, SW_SHOWNORMAL);
}

std::string CheckPermission(const std::string& permission) {
  std::string name = permission.substr(permission.find_last_of('.') + 1);
  std::transform(name.begin(), name.end(), name.begin(), [](unsigned char c) {
    return static_cast<char>(std::tolower(c));
  });
  if (name == "camera")
    return WindowsPermissionHelper::CheckCameraPermissionWindows();
  if (name == "microphone" || name == "record_audio")
    return WindowsPermissionHelper::CheckMicrophonePermissionWindows();
  if (name == "location" || name == "access_fine_location")
    return WindowsPermissionHelper::CheckLocationPermissionWindows();
  if (name == "notification" || name == "notifications" ||
      name == "post_notifications")
    return WindowsPermissionHelper::CheckNotificationPermissionWindows();
  if (name == "radios" || name == "bluetooth")
    return WindowsPermissionHelper::CheckRadiosPermissionWindows();
  if (name == "voice" || name == "voiceactivation" ||
      name == "voice_activation" || name == "speech")
    return WindowsPermissionHelper::CheckVoiceActivationPermissionWindows();
  if (name == "email")
    return WindowsPermissionHelper::CheckEmailPermissionWindows();
  return "NOT_SUPPORTED";
}

ErrorOr<std::string> NotSupported() { return "NOT_SUPPORTED"; }

}  // namespace

void PermissionMasterPlugin::RegisterWithRegistrar(
    flutter::PluginRegistrarWindows* registrar) {
  auto plugin = std::make_unique<PermissionMasterPlugin>();
  PermissionMasterPluginApi::SetUp(registrar->messenger(), plugin.get());
  registrar->AddPlugin(std::move(plugin));
}

PermissionMasterPlugin::PermissionMasterPlugin() {}
PermissionMasterPlugin::~PermissionMasterPlugin() {}

ErrorOr<std::string> PermissionMasterPlugin::GetPlatformVersion() {
  std::ostringstream stream;
  stream << "Windows ";
  if (IsWindows10OrGreater()) stream << "10+";
  else if (IsWindows8OrGreater()) stream << "8";
  else if (IsWindows7OrGreater()) stream << "7";
  return stream.str();
}

void PermissionMasterPlugin::RequestCameraPermission(
    std::function<void(ErrorOr<std::string> reply)> result) {
  OpenSettings("ms-settings:privacy-webcam");
  result(std::string("REQUESTED"));
}

void PermissionMasterPlugin::RequestLocationPermission(
    std::function<void(ErrorOr<std::string> reply)> result) {
  const std::string status = WindowsPermissionHelper::CheckLocationPermissionWindows();
  if (status == "GRANTED") {
    result(status);
  } else {
    OpenSettings("ms-settings:privacy-location");
    result(std::string("REQUESTED"));
  }
}

void PermissionMasterPlugin::RequestStoragePermission(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}

void PermissionMasterPlugin::RequestBluetoothPermission(
    std::function<void(ErrorOr<std::string> reply)> result) {
  OpenSettings("ms-settings:bluetooth");
  result(std::string("REQUESTED"));
}

void PermissionMasterPlugin::RequestSensorsPermission(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}

void PermissionMasterPlugin::RequestWifiPermission(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}

void PermissionMasterPlugin::RequestContactsPermission(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}

void PermissionMasterPlugin::RequestSmsPermission(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}

void PermissionMasterPlugin::RequestNotificationPermission(
    std::function<void(ErrorOr<std::string> reply)> result) {
  OpenSettings("ms-settings:notifications");
  result(std::string("REQUESTED"));
}

ErrorOr<std::string> PermissionMasterPlugin::RequestAlarmPermission() {
  return NotSupported();
}

void PermissionMasterPlugin::RequestMicrophonePermission(
    std::function<void(ErrorOr<std::string> reply)> result) {
  OpenSettings("ms-settings:privacy-microphone");
  result(std::string("REQUESTED"));
}

void PermissionMasterPlugin::RequestCalendarPermission(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}

void PermissionMasterPlugin::RequestPhonePermission(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}

void PermissionMasterPlugin::RequestActivityRecognitionPermission(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}

void PermissionMasterPlugin::RequestNearbyDevicesPermission(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}

void PermissionMasterPlugin::RequestHealthPermission(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}

void PermissionMasterPlugin::RequestRemindersPermission(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}

void PermissionMasterPlugin::RequestSpeechRecognitionPermission(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}

void PermissionMasterPlugin::RequestMusicLibraryPermission(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}

ErrorOr<std::string> PermissionMasterPlugin::RequestManageExternalStorage() {
  return NotSupported();
}

void PermissionMasterPlugin::RequestDynamicPermissions(
    const ::flutter::EncodableList& permissions,
    std::function<void(ErrorOr<::flutter::EncodableMap> reply)> result) {
  ::flutter::EncodableMap map;
  for (const auto& value : permissions) {
    const auto* permission = std::get_if<std::string>(&value);
    if (permission != nullptr)
      map[::flutter::EncodableValue(*permission)] =
          ::flutter::EncodableValue(CheckPermission(*permission));
  }
  result(map);
}

void PermissionMasterPlugin::CheckPermissionStatus(
    const std::string& permission,
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(CheckPermissionStatusWindows(permission));
}

void PermissionMasterPlugin::CheckMultiplePermissions(
    const ::flutter::EncodableList& permissions,
    std::function<void(ErrorOr<::flutter::EncodableMap> reply)> result) {
  ::flutter::EncodableMap map;
  for (const auto& value : permissions) {
    const auto* permission = std::get_if<std::string>(&value);
    if (permission != nullptr)
      map[::flutter::EncodableValue(*permission)] =
          ::flutter::EncodableValue(CheckPermission(*permission));
  }
  result(map);
}

void PermissionMasterPlugin::OpenAppSettings(
    std::function<void(ErrorOr<bool> reply)> result) {
  OpenSettings("ms-settings:privacy");
  result(true);
}

void PermissionMasterPlugin::OpenCameraSettings(
    std::function<void(std::optional<FlutterError> reply)> result) {
  OpenSettings("ms-settings:privacy-webcam");
  result(std::nullopt);
}

void PermissionMasterPlugin::OpenMicrophoneSettings(
    std::function<void(std::optional<FlutterError> reply)> result) {
  OpenSettings("ms-settings:privacy-microphone");
  result(std::nullopt);
}

void PermissionMasterPlugin::OpenLocationSettings(
    std::function<void(std::optional<FlutterError> reply)> result) {
  OpenSettings("ms-settings:privacy-location");
  result(std::nullopt);
}

void PermissionMasterPlugin::OpenNotificationSettings(
    std::function<void(std::optional<FlutterError> reply)> result) {
  OpenSettings("ms-settings:notifications");
  result(std::nullopt);
}

void PermissionMasterPlugin::OpenAlarmSettings(
    std::function<void(std::optional<FlutterError> reply)> result) {
  OpenSettings("ms-settings:privacy-alarms");
  result(std::nullopt);
}

// Windows-specific methods (synchronous, no callback)
ErrorOr<std::string> PermissionMasterPlugin::RequestCameraPermissionWindows() {
  OpenSettings("ms-settings:privacy-webcam");
  return "REQUESTED";
}

ErrorOr<std::string> PermissionMasterPlugin::RequestMicrophonePermissionWindows() {
  OpenSettings("ms-settings:privacy-microphone");
  return "REQUESTED";
}

ErrorOr<std::string> PermissionMasterPlugin::CheckCameraPermissionWindows() {
  return WindowsPermissionHelper::CheckCameraPermissionWindows();
}

ErrorOr<std::string> PermissionMasterPlugin::CheckMicrophonePermissionWindows() {
  return WindowsPermissionHelper::CheckMicrophonePermissionWindows();
}

ErrorOr<std::string> PermissionMasterPlugin::CheckPermissionStatusWindows(
    const std::string& permission) {
  return CheckPermission(permission);
}

void PermissionMasterPlugin::OpenAppSettingsWindows(
    std::function<void(std::optional<FlutterError> reply)> result) {
  OpenSettings("ms-settings:privacy");
  result(std::nullopt);
}

void PermissionMasterPlugin::OpenCameraSettingsWindows(
    std::function<void(std::optional<FlutterError> reply)> result) {
  OpenCameraSettings([](auto) {});
  result(std::nullopt);
}

void PermissionMasterPlugin::OpenMicrophoneSettingsWindows(
    std::function<void(std::optional<FlutterError> reply)> result) {
  OpenMicrophoneSettings([](auto) {});
  result(std::nullopt);
}

ErrorOr<std::string> PermissionMasterPlugin::RequestLocationPermissionWindows() {
  const std::string status = WindowsPermissionHelper::CheckLocationPermissionWindows();
  if (status == "GRANTED") return status;
  OpenSettings("ms-settings:privacy-location");
  return "REQUESTED";
}

ErrorOr<std::string> PermissionMasterPlugin::CheckLocationPermissionWindows() {
  return WindowsPermissionHelper::CheckLocationPermissionWindows();
}

ErrorOr<std::string> PermissionMasterPlugin::RequestNotificationPermissionWindows() {
  OpenSettings("ms-settings:notifications");
  return "REQUESTED";
}

ErrorOr<std::string> PermissionMasterPlugin::CheckNotificationPermissionWindows() {
  return WindowsPermissionHelper::CheckNotificationPermissionWindows();
}

ErrorOr<std::string> PermissionMasterPlugin::RequestRadiosPermissionWindows() {
  OpenSettings("ms-settings:bluetooth");
  return "REQUESTED";
}

ErrorOr<std::string> PermissionMasterPlugin::CheckRadiosPermissionWindows() {
  return WindowsPermissionHelper::CheckRadiosPermissionWindows();
}

ErrorOr<std::string> PermissionMasterPlugin::RequestVoiceActivationPermissionWindows() {
  OpenSettings("ms-settings:privacy-speech");
  return "REQUESTED";
}

ErrorOr<std::string> PermissionMasterPlugin::CheckVoiceActivationPermissionWindows() {
  return WindowsPermissionHelper::CheckVoiceActivationPermissionWindows();
}

ErrorOr<std::string> PermissionMasterPlugin::RequestEmailPermissionWindows() {
  return "NOT_SUPPORTED";
}

ErrorOr<std::string> PermissionMasterPlugin::CheckEmailPermissionWindows() {
  return WindowsPermissionHelper::CheckEmailPermissionWindows();
}

void PermissionMasterPlugin::OpenLocationSettingsWindows(
    std::function<void(std::optional<FlutterError> reply)> result) {
  OpenLocationSettings([](auto) {});
  result(std::nullopt);
}

void PermissionMasterPlugin::OpenNotificationSettingsWindows(
    std::function<void(std::optional<FlutterError> reply)> result) {
  OpenNotificationSettings([](auto) {});
  result(std::nullopt);
}

void PermissionMasterPlugin::OpenRadiosSettingsWindows(
    std::function<void(std::optional<FlutterError> reply)> result) {
  OpenSettings("ms-settings:bluetooth");
  result(std::nullopt);
}

void PermissionMasterPlugin::OpenSpeechSettingsWindows(
    std::function<void(std::optional<FlutterError> reply)> result) {
  OpenSettings("ms-settings:privacy-speech");
  result(std::nullopt);
}

// macOS methods (not on Windows)
void PermissionMasterPlugin::RequestCameraPermissionMac(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}
void PermissionMasterPlugin::RequestMicrophonePermissionMac(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}
void PermissionMasterPlugin::RequestLocationPermissionMac(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}
void PermissionMasterPlugin::RequestPhotoLibraryPermissionMac(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}
void PermissionMasterPlugin::RequestContactsPermissionMac(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}
void PermissionMasterPlugin::RequestNotificationPermissionMac(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}
void PermissionMasterPlugin::RequestBluetoothPermissionMac(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}
void PermissionMasterPlugin::RequestCalendarPermissionMac(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}
void PermissionMasterPlugin::RequestRemindersPermissionMac(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}
void PermissionMasterPlugin::RequestSpeechRecognitionPermissionMac(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}
void PermissionMasterPlugin::CheckCameraPermissionMac(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}
void PermissionMasterPlugin::CheckMicrophonePermissionMac(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}
void PermissionMasterPlugin::CheckLocationPermissionMac(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}
void PermissionMasterPlugin::CheckPhotoLibraryPermissionMac(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}
void PermissionMasterPlugin::CheckContactsPermissionMac(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}
void PermissionMasterPlugin::CheckNotificationPermissionMac(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}
void PermissionMasterPlugin::CheckBluetoothPermissionMac(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}
void PermissionMasterPlugin::CheckCalendarPermissionMac(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}
void PermissionMasterPlugin::CheckRemindersPermissionMac(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}
void PermissionMasterPlugin::CheckSpeechRecognitionPermissionMac(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}
void PermissionMasterPlugin::OpenAppSettingsMac(
    std::function<void(std::optional<FlutterError> reply)> result) {
  result(std::nullopt);
}

// Linux methods (not on Windows)
void PermissionMasterPlugin::RequestCameraPermissionLinux(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}
void PermissionMasterPlugin::RequestMicrophonePermissionLinux(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}
void PermissionMasterPlugin::RequestLocationPermissionLinux(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}
void PermissionMasterPlugin::RequestStoragePermissionLinux(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}
void PermissionMasterPlugin::RequestContactsPermissionLinux(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}
void PermissionMasterPlugin::RequestCalendarPermissionLinux(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}
void PermissionMasterPlugin::RequestNotificationPermissionLinux(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}
void PermissionMasterPlugin::RequestBluetoothPermissionLinux(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}
void PermissionMasterPlugin::RequestNetworkPermissionLinux(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}
void PermissionMasterPlugin::RequestUsbPermissionLinux(
    std::function<void(ErrorOr<std::string> reply)> result) {
  result(NotSupported());
}
void PermissionMasterPlugin::OpenAppSettingsLinux(
    std::function<void(std::optional<FlutterError> reply)> result) {
  result(std::nullopt);
}

// Storage methods
ErrorOr<bool> PermissionMasterPlugin::StorageWrite(
    const std::string& key, const ::flutter::EncodableValue* value) {
  const auto encoded = ::flutter::StandardMessageCodec::GetInstance()
                           .EncodeMessage(value ? *value : ::flutter::EncodableValue());
  if (!encoded || encoded->size() > MAXDWORD) return false;
  HKEY root = nullptr;
  if (RegCreateKeyExA(HKEY_CURRENT_USER, kStoragePath, 0, nullptr, 0,
                      KEY_SET_VALUE, nullptr, &root, nullptr) != ERROR_SUCCESS)
    return false;
  const LONG result = RegSetValueExA(root, key.c_str(), 0, REG_BINARY,
                                     encoded->data(),
                                     static_cast<DWORD>(encoded->size()));
  RegCloseKey(root);
  return result == ERROR_SUCCESS;
}

ErrorOr<std::optional<::flutter::EncodableValue>>
PermissionMasterPlugin::StorageRead(
    const std::string& key, const ::flutter::EncodableValue* default_value) {
  const std::optional<::flutter::EncodableValue> fallback =
      default_value ? std::make_optional(*default_value) : std::nullopt;
  HKEY root = nullptr;
  if (RegOpenKeyExA(HKEY_CURRENT_USER, kStoragePath, 0, KEY_READ, &root) != ERROR_SUCCESS)
    return fallback;
  DWORD type = 0;
  DWORD bytes = 0;
  LONG result = RegQueryValueExA(root, key.c_str(), nullptr, &type, nullptr, &bytes);
  if (result != ERROR_SUCCESS || (type != REG_BINARY && type != REG_SZ) || bytes == 0) {
    RegCloseKey(root);
    return fallback;
  }
  std::vector<uint8_t> buffer(bytes);
  result = RegQueryValueExA(root, key.c_str(), nullptr, &type,
                            buffer.data(), &bytes);
  RegCloseKey(root);
  if (result != ERROR_SUCCESS || bytes == 0) return fallback;
  if (type == REG_BINARY) {
    auto value = ::flutter::StandardMessageCodec::GetInstance()
                     .DecodeMessage(buffer.data(), bytes);
    if (value) return std::optional<::flutter::EncodableValue>(std::move(*value));
  } else if (type == REG_SZ) {
    // Retain reads of maps from the original registry format.
    if (buffer[bytes - 1] == 0) --bytes;
    const std::string text(reinterpret_cast<const char*>(buffer.data()), bytes);
    ::flutter::EncodableMap map;
    if (DeserializeStorage(text, map))
      return std::make_optional(::flutter::EncodableValue(std::move(map)));
  }
  return fallback;
}

ErrorOr<bool> PermissionMasterPlugin::StorageContains(const std::string& key) {
  HKEY root = nullptr;
  if (RegOpenKeyExA(HKEY_CURRENT_USER, kStoragePath, 0, KEY_READ, &root) != ERROR_SUCCESS)
    return false;
  const LONG result = RegQueryValueExA(root, key.c_str(), nullptr, nullptr, nullptr, nullptr);
  RegCloseKey(root);
  return result == ERROR_SUCCESS;
}

ErrorOr<bool> PermissionMasterPlugin::StorageRemove(const std::string& key) {
  HKEY root = nullptr;
  if (RegOpenKeyExA(HKEY_CURRENT_USER, kStoragePath, 0, KEY_SET_VALUE, &root) != ERROR_SUCCESS)
    return false;
  const LONG result = RegDeleteValueA(root, key.c_str());
  RegCloseKey(root);
  return result == ERROR_SUCCESS;
}

ErrorOr<bool> PermissionMasterPlugin::StorageClear() {
  const LONG result = RegDeleteTreeA(HKEY_CURRENT_USER, kStoragePath);
  return result == ERROR_SUCCESS || result == ERROR_FILE_NOT_FOUND;
}

// Android-specific methods
ErrorOr<bool> PermissionMasterPlugin::OpenHealthConnectPlayStore() { return false; }
ErrorOr<bool> PermissionMasterPlugin::CanScheduleExactAlarms() { return true; }
ErrorOr<bool> PermissionMasterPlugin::CheckAlarmPermissionAfterSettings() { return true; }
ErrorOr<int64_t> PermissionMasterPlugin::GetAndroidVersion() { return 0; }
ErrorOr<bool> PermissionMasterPlugin::HasModernStorageAccess() { return true; }
ErrorOr<bool> PermissionMasterPlugin::ClearPermissionCounts() { return true; }

}  // namespace permission_master
