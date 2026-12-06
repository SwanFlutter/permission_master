// ignore_for_file: unreachable_switch_default

import 'package:material_ui/material_ui.dart';
import 'package:permission_master/permission_master_platform_interface.dart';

import 'src/messages.g.dart';

/// An implementation of [PermissionMasterPlatform] that uses Pigeon, for
/// non-web platforms.
class PigeonPermissionMaster extends PermissionMasterPlatform {
  /// Creates a new plugin implementation instance.
  PigeonPermissionMaster({@visibleForTesting PermissionMasterPluginApi? api})
    : _hostApi = api ?? PermissionMasterPluginApi();

  final PermissionMasterPluginApi _hostApi;

  @override
  Future<String?> getPlatformVersion() async {
    return _hostApi.getPlatformVersion();
  }

  // ===== Generic permission requests =====

  @override
  Future<String> requestPermission(String method) => switch (method) {
    'requestCameraPermission' => requestCameraPermission(),
    'requestLocationPermission' => requestLocationPermission(),
    'requestStoragePermission' => requestStoragePermission(),
    'requestBluetoothPermission' => requestBluetoothPermission(),
    'requestSensorsPermission' => requestSensorsPermission(),
    'requestWifiPermission' => requestWifiPermission(),
    'requestContactsPermission' => requestContactsPermission(),
    'requestSmsPermission' => requestSmsPermission(),
    'requestNotificationPermission' => requestNotificationPermission(),
    'requestAlarmPermission' => requestAlarmPermission(),
    'requestMicrophonePermission' => requestMicrophonePermission(),
    'requestCalendarPermission' => requestCalendarPermission(),
    'requestPhonePermission' => requestPhonePermission(),
    'requestActivityRecognitionPermission' =>
      requestActivityRecognitionPermission(),
    'requestNearbyDevicesPermission' => requestNearbyDevicesPermission(),
    'requestHealthPermission' => requestHealthPermission(),
    'requestRemindersPermission' => requestRemindersPermission(),
    'requestSpeechRecognitionPermission' =>
      requestSpeechRecognitionPermission(),
    'requestMusicLibraryPermission' => requestMusicLibraryPermission(),
    'requestManageExternalStorage' => requestManageExternalStorage(),
    _ => Future.value('NOT_SUPPORTED'),
  };

  @override
  Future<String> requestCameraPermission() {
    return _hostApi.requestCameraPermission();
  }

  @override
  Future<String> requestLocationPermission() {
    return _hostApi.requestLocationPermission();
  }

  @override
  Future<String> requestStoragePermission() {
    return _hostApi.requestStoragePermission();
  }

  @override
  Future<String> requestBluetoothPermission() {
    return _hostApi.requestBluetoothPermission();
  }

  @override
  Future<String> requestSensorsPermission() {
    return _hostApi.requestSensorsPermission();
  }

  @override
  Future<String> requestWifiPermission() {
    return _hostApi.requestWifiPermission();
  }

  @override
  Future<String> requestContactsPermission() {
    return _hostApi.requestContactsPermission();
  }

  @override
  Future<String> requestSmsPermission() {
    return _hostApi.requestSmsPermission();
  }

  @override
  Future<String> requestNotificationPermission() {
    return _hostApi.requestNotificationPermission();
  }

  @override
  Future<String> requestAlarmPermission() {
    return _hostApi.requestAlarmPermission();
  }

  @override
  Future<String> requestMicrophonePermission() {
    return _hostApi.requestMicrophonePermission();
  }

  @override
  Future<String> requestCalendarPermission() {
    return _hostApi.requestCalendarPermission();
  }

  @override
  Future<String> requestPhonePermission() {
    return _hostApi.requestPhonePermission();
  }

  @override
  Future<String> requestActivityRecognitionPermission() {
    return _hostApi.requestActivityRecognitionPermission();
  }

  @override
  Future<String> requestNearbyDevicesPermission() {
    return _hostApi.requestNearbyDevicesPermission();
  }

  @override
  Future<String> requestHealthPermission() {
    return _hostApi.requestHealthPermission();
  }

  @override
  Future<String> requestRemindersPermission() {
    return _hostApi.requestRemindersPermission();
  }

  @override
  Future<String> requestSpeechRecognitionPermission() {
    return _hostApi.requestSpeechRecognitionPermission();
  }

  @override
  Future<String> requestMusicLibraryPermission() {
    return _hostApi.requestMusicLibraryPermission();
  }

  @override
  Future<String> requestManageExternalStorage() {
    return _hostApi.requestManageExternalStorage();
  }

  @override
  Future<Map<String, String>> requestDynamicPermissions(
    List<String> permissions,
  ) {
    return _hostApi.requestDynamicPermissions(permissions);
  }

  // ===== Status checks =====

  @override
  Future<String> checkPermissionStatus(String permission) {
    return _hostApi.checkPermissionStatus(permission);
  }

  @override
  Future<Map<String, String>> checkMultiplePermissions(
    List<String> permissions,
  ) {
    return _hostApi.checkMultiplePermissions(permissions);
  }

  // ===== Settings screens =====

  @override
  Future<bool> openAppSettings() {
    return _hostApi.openAppSettings();
  }

  @override
  Future<void> openCameraSettings() {
    return _hostApi.openCameraSettings();
  }

  @override
  Future<void> openMicrophoneSettings() {
    return _hostApi.openMicrophoneSettings();
  }

  @override
  Future<void> openLocationSettings() {
    return _hostApi.openLocationSettings();
  }

  @override
  Future<void> openNotificationSettings() {
    return _hostApi.openNotificationSettings();
  }

  @override
  Future<void> openAlarmSettings() {
    return _hostApi.openAlarmSettings();
  }

  // ===== Windows methods =====

  @override
  Future<String> requestCameraPermissionWindows() {
    return _hostApi.requestCameraPermissionWindows();
  }

  @override
  Future<String> requestMicrophonePermissionWindows() {
    return _hostApi.requestMicrophonePermissionWindows();
  }

  @override
  Future<String> checkCameraPermissionWindows() {
    return _hostApi.checkCameraPermissionWindows();
  }

  @override
  Future<String> checkMicrophonePermissionWindows() {
    return _hostApi.checkMicrophonePermissionWindows();
  }

  @override
  Future<String> checkPermissionStatusWindows(String permission) {
    return _hostApi.checkPermissionStatusWindows(permission);
  }

  @override
  Future<void> openAppSettingsWindows() {
    return _hostApi.openAppSettingsWindows();
  }

  @override
  Future<void> openCameraSettingsWindows() {
    return _hostApi.openCameraSettingsWindows();
  }

  @override
  Future<void> openMicrophoneSettingsWindows() {
    return _hostApi.openMicrophoneSettingsWindows();
  }

  @override
  Future<String> requestLocationPermissionWindows() {
    return _hostApi.requestLocationPermissionWindows();
  }

  @override
  Future<String> checkLocationPermissionWindows() {
    return _hostApi.checkLocationPermissionWindows();
  }

  @override
  Future<String> requestNotificationPermissionWindows() {
    return _hostApi.requestNotificationPermissionWindows();
  }

  @override
  Future<String> checkNotificationPermissionWindows() {
    return _hostApi.checkNotificationPermissionWindows();
  }

  @override
  Future<String> requestRadiosPermissionWindows() {
    return _hostApi.requestRadiosPermissionWindows();
  }

  @override
  Future<String> checkRadiosPermissionWindows() {
    return _hostApi.checkRadiosPermissionWindows();
  }

  @override
  Future<String> requestVoiceActivationPermissionWindows() {
    return _hostApi.requestVoiceActivationPermissionWindows();
  }

  @override
  Future<String> checkVoiceActivationPermissionWindows() {
    return _hostApi.checkVoiceActivationPermissionWindows();
  }

  @override
  Future<String> requestEmailPermissionWindows() {
    return _hostApi.requestEmailPermissionWindows();
  }

  @override
  Future<String> checkEmailPermissionWindows() {
    return _hostApi.checkEmailPermissionWindows();
  }

  @override
  Future<void> openLocationSettingsWindows() {
    return _hostApi.openLocationSettingsWindows();
  }

  @override
  Future<void> openNotificationSettingsWindows() {
    return _hostApi.openNotificationSettingsWindows();
  }

  @override
  Future<void> openRadiosSettingsWindows() {
    return _hostApi.openRadiosSettingsWindows();
  }

  @override
  Future<void> openSpeechSettingsWindows() {
    return _hostApi.openSpeechSettingsWindows();
  }

  // ===== macOS methods =====

  @override
  Future<String> requestCameraPermissionMac() {
    return _hostApi.requestCameraPermissionMac();
  }

  @override
  Future<String> requestMicrophonePermissionMac() {
    return _hostApi.requestMicrophonePermissionMac();
  }

  @override
  Future<String> requestLocationPermissionMac() {
    return _hostApi.requestLocationPermissionMac();
  }

  @override
  Future<String> requestPhotoLibraryPermissionMac() {
    return _hostApi.requestPhotoLibraryPermissionMac();
  }

  @override
  Future<String> requestContactsPermissionMac() {
    return _hostApi.requestContactsPermissionMac();
  }

  @override
  Future<String> requestNotificationPermissionMac() {
    return _hostApi.requestNotificationPermissionMac();
  }

  @override
  Future<String> requestBluetoothPermissionMac() {
    return _hostApi.requestBluetoothPermissionMac();
  }

  @override
  Future<String> requestCalendarPermissionMac() {
    return _hostApi.requestCalendarPermissionMac();
  }

  @override
  Future<String> requestRemindersPermissionMac() {
    return _hostApi.requestRemindersPermissionMac();
  }

  @override
  Future<String> requestSpeechRecognitionPermissionMac() {
    return _hostApi.requestSpeechRecognitionPermissionMac();
  }

  @override
  Future<String> checkCameraPermissionMac() {
    return _hostApi.checkCameraPermissionMac();
  }

  @override
  Future<String> checkMicrophonePermissionMac() {
    return _hostApi.checkMicrophonePermissionMac();
  }

  @override
  Future<String> checkLocationPermissionMac() {
    return _hostApi.checkLocationPermissionMac();
  }

  @override
  Future<String> checkPhotoLibraryPermissionMac() {
    return _hostApi.checkPhotoLibraryPermissionMac();
  }

  @override
  Future<String> checkContactsPermissionMac() {
    return _hostApi.checkContactsPermissionMac();
  }

  @override
  Future<String> checkNotificationPermissionMac() {
    return _hostApi.checkNotificationPermissionMac();
  }

  @override
  Future<String> checkBluetoothPermissionMac() {
    return _hostApi.checkBluetoothPermissionMac();
  }

  @override
  Future<String> checkCalendarPermissionMac() {
    return _hostApi.checkCalendarPermissionMac();
  }

  @override
  Future<String> checkRemindersPermissionMac() {
    return _hostApi.checkRemindersPermissionMac();
  }

  @override
  Future<String> checkSpeechRecognitionPermissionMac() {
    return _hostApi.checkSpeechRecognitionPermissionMac();
  }

  @override
  Future<void> openAppSettingsMac() {
    return _hostApi.openAppSettingsMac();
  }

  // ===== Linux methods =====

  @override
  Future<String> requestCameraPermissionLinux() {
    return _hostApi.requestCameraPermissionLinux();
  }

  @override
  Future<String> requestMicrophonePermissionLinux() {
    return _hostApi.requestMicrophonePermissionLinux();
  }

  @override
  Future<String> requestLocationPermissionLinux() {
    return _hostApi.requestLocationPermissionLinux();
  }

  @override
  Future<String> requestStoragePermissionLinux() {
    return _hostApi.requestStoragePermissionLinux();
  }

  @override
  Future<String> requestContactsPermissionLinux() {
    return _hostApi.requestContactsPermissionLinux();
  }

  @override
  Future<String> requestCalendarPermissionLinux() {
    return _hostApi.requestCalendarPermissionLinux();
  }

  @override
  Future<String> requestNotificationPermissionLinux() {
    return _hostApi.requestNotificationPermissionLinux();
  }

  @override
  Future<String> requestBluetoothPermissionLinux() {
    return _hostApi.requestBluetoothPermissionLinux();
  }

  @override
  Future<String> requestNetworkPermissionLinux() {
    return _hostApi.requestNetworkPermissionLinux();
  }

  @override
  Future<String> requestUsbPermissionLinux() {
    return _hostApi.requestUsbPermissionLinux();
  }

  @override
  Future<void> openAppSettingsLinux() {
    return _hostApi.openAppSettingsLinux();
  }

  // ===== Storage bridge =====

  @override
  Future<bool> storageWrite(String key, Object? value) {
    return _hostApi.storageWrite(key, value);
  }

  @override
  Future<Object?> storageRead(String key, Object? defaultValue) {
    return _hostApi.storageRead(key, defaultValue);
  }

  @override
  Future<bool> storageContains(String key) {
    return _hostApi.storageContains(key);
  }

  @override
  Future<bool> storageRemove(String key) {
    return _hostApi.storageRemove(key);
  }

  @override
  Future<bool> storageClear() {
    return _hostApi.storageClear();
  }

  // ===== Android specific =====

  @override
  Future<bool> openHealthConnectPlayStore() {
    return _hostApi.openHealthConnectPlayStore();
  }

  @override
  Future<bool> canScheduleExactAlarms() {
    return _hostApi.canScheduleExactAlarms();
  }

  @override
  Future<bool> checkAlarmPermissionAfterSettings() {
    return _hostApi.checkAlarmPermissionAfterSettings();
  }

  @override
  Future<int> getAndroidVersion() {
    return _hostApi.getAndroidVersion();
  }

  @override
  Future<bool> hasModernStorageAccess() {
    return _hostApi.hasModernStorageAccess();
  }

  @override
  Future<bool> clearPermissionCounts() {
    return _hostApi.clearPermissionCounts();
  }
}
