#ifndef FLUTTER_PLUGIN_PERMISSION_MASTER_PLUGIN_H_
#define FLUTTER_PLUGIN_PERMISSION_MASTER_PLUGIN_H_

#include <flutter/plugin_registrar_windows.h>

#include <functional>
#include <memory>
#include <optional>
#include <string>

#include "messages.g.h"

namespace permission_master {

class PermissionMasterPlugin : public flutter::Plugin,
                               public PermissionMasterPluginApi {
 public:
  static void RegisterWithRegistrar(flutter::PluginRegistrarWindows* registrar);

  PermissionMasterPlugin();
  virtual ~PermissionMasterPlugin();

  // Disallow copy and assign.
  PermissionMasterPlugin(const PermissionMasterPlugin&) = delete;
  PermissionMasterPlugin& operator=(const PermissionMasterPlugin&) = delete;

  // Generic permission API.
  ErrorOr<std::string> GetPlatformVersion() override;
  void RequestCameraPermission(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void RequestLocationPermission(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void RequestStoragePermission(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void RequestBluetoothPermission(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void RequestSensorsPermission(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void RequestWifiPermission(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void RequestContactsPermission(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void RequestSmsPermission(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void RequestNotificationPermission(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  ErrorOr<std::string> RequestAlarmPermission() override;
  void RequestMicrophonePermission(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void RequestCalendarPermission(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void RequestPhonePermission(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void RequestActivityRecognitionPermission(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void RequestNearbyDevicesPermission(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void RequestHealthPermission(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void RequestRemindersPermission(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void RequestSpeechRecognitionPermission(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void RequestMusicLibraryPermission(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  ErrorOr<std::string> RequestManageExternalStorage() override;
  void RequestDynamicPermissions(
      const ::flutter::EncodableList& permissions,
      std::function<void(ErrorOr<::flutter::EncodableMap> reply)> result) override;
  void CheckPermissionStatus(
      const std::string& permission,
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void CheckMultiplePermissions(
      const ::flutter::EncodableList& permissions,
      std::function<void(ErrorOr<::flutter::EncodableMap> reply)> result) override;
  void OpenAppSettings(
      std::function<void(ErrorOr<bool> reply)> result) override;
  void OpenCameraSettings(
      std::function<void(std::optional<FlutterError> reply)> result) override;
  void OpenMicrophoneSettings(
      std::function<void(std::optional<FlutterError> reply)> result) override;
  void OpenLocationSettings(
      std::function<void(std::optional<FlutterError> reply)> result) override;
  void OpenNotificationSettings(
      std::function<void(std::optional<FlutterError> reply)> result) override;
  void OpenAlarmSettings(
      std::function<void(std::optional<FlutterError> reply)> result) override;

  // Windows permission API.
  ErrorOr<std::string> RequestCameraPermissionWindows() override;
  ErrorOr<std::string> RequestMicrophonePermissionWindows() override;
  ErrorOr<std::string> CheckCameraPermissionWindows() override;
  ErrorOr<std::string> CheckMicrophonePermissionWindows() override;
  ErrorOr<std::string> CheckPermissionStatusWindows(
      const std::string& permission) override;
  void OpenAppSettingsWindows(
      std::function<void(std::optional<FlutterError> reply)> result) override;
  void OpenCameraSettingsWindows(
      std::function<void(std::optional<FlutterError> reply)> result) override;
  void OpenMicrophoneSettingsWindows(
      std::function<void(std::optional<FlutterError> reply)> result) override;
  ErrorOr<std::string> RequestLocationPermissionWindows() override;
  ErrorOr<std::string> CheckLocationPermissionWindows() override;
  ErrorOr<std::string> RequestNotificationPermissionWindows() override;
  ErrorOr<std::string> CheckNotificationPermissionWindows() override;
  ErrorOr<std::string> RequestRadiosPermissionWindows() override;
  ErrorOr<std::string> CheckRadiosPermissionWindows() override;
  ErrorOr<std::string> RequestVoiceActivationPermissionWindows() override;
  ErrorOr<std::string> CheckVoiceActivationPermissionWindows() override;
  ErrorOr<std::string> RequestEmailPermissionWindows() override;
  ErrorOr<std::string> CheckEmailPermissionWindows() override;
  void OpenLocationSettingsWindows(
      std::function<void(std::optional<FlutterError> reply)> result) override;
  void OpenNotificationSettingsWindows(
      std::function<void(std::optional<FlutterError> reply)> result) override;
  void OpenRadiosSettingsWindows(
      std::function<void(std::optional<FlutterError> reply)> result) override;
  void OpenSpeechSettingsWindows(
      std::function<void(std::optional<FlutterError> reply)> result) override;

  // Other platform entry points (not applicable on Windows).
  void RequestCameraPermissionMac(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void RequestMicrophonePermissionMac(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void RequestLocationPermissionMac(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void RequestPhotoLibraryPermissionMac(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void RequestContactsPermissionMac(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void RequestNotificationPermissionMac(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void RequestBluetoothPermissionMac(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void RequestCalendarPermissionMac(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void RequestRemindersPermissionMac(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void RequestSpeechRecognitionPermissionMac(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void CheckCameraPermissionMac(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void CheckMicrophonePermissionMac(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void CheckLocationPermissionMac(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void CheckPhotoLibraryPermissionMac(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void CheckContactsPermissionMac(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void CheckNotificationPermissionMac(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void CheckBluetoothPermissionMac(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void CheckCalendarPermissionMac(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void CheckRemindersPermissionMac(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void CheckSpeechRecognitionPermissionMac(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void OpenAppSettingsMac(
      std::function<void(std::optional<FlutterError> reply)> result) override;

  void RequestCameraPermissionLinux(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void RequestMicrophonePermissionLinux(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void RequestLocationPermissionLinux(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void RequestStoragePermissionLinux(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void RequestContactsPermissionLinux(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void RequestCalendarPermissionLinux(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void RequestNotificationPermissionLinux(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void RequestBluetoothPermissionLinux(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void RequestNetworkPermissionLinux(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void RequestUsbPermissionLinux(
      std::function<void(ErrorOr<std::string> reply)> result) override;
  void OpenAppSettingsLinux(
      std::function<void(std::optional<FlutterError> reply)> result) override;

  // Registry-backed storage bridge.
  ErrorOr<bool> StorageWrite(
      const std::string& key,
      const ::flutter::EncodableValue* value) override;
  ErrorOr<std::optional<::flutter::EncodableValue>> StorageRead(
      const std::string& key,
      const ::flutter::EncodableValue* default_value) override;
  ErrorOr<bool> StorageContains(const std::string& key) override;
  ErrorOr<bool> StorageRemove(const std::string& key) override;
  ErrorOr<bool> StorageClear() override;

  // Android entry points (not applicable on Windows).
  ErrorOr<bool> OpenHealthConnectPlayStore() override;
  ErrorOr<bool> CanScheduleExactAlarms() override;
  ErrorOr<bool> CheckAlarmPermissionAfterSettings() override;
  ErrorOr<int64_t> GetAndroidVersion() override;
  ErrorOr<bool> HasModernStorageAccess() override;
  ErrorOr<bool> ClearPermissionCounts() override;
};

}  // namespace permission_master

#endif  // FLUTTER_PLUGIN_PERMISSION_MASTER_PLUGIN_H_
