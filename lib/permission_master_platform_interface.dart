import 'package:material_ui/material_ui.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'permission_master_pigeon.dart';

/// The interface that implementations of permission_master must implement.
///
/// Platform implementations should extend this class rather than implement it as
/// permission_master does not consider newly added methods to be breaking changes.
abstract class PermissionMasterPlatform extends PlatformInterface {
  /// Constructs a PermissionMasterPlatform.
  PermissionMasterPlatform() : super(token: _token);

  static final Object _token = Object();

  static PermissionMasterPlatform _instance = PigeonPermissionMaster();

  /// The default instance of [PermissionMasterPlatform] to use.
  static PermissionMasterPlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [PermissionMasterPlatform] when
  /// they register themselves.
  static set instance(PermissionMasterPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  /// Sets the context for showing dialogs related to permissions
  static void setGlobalContext(BuildContext context) {
    _instance.setContext(context);
  }

  /// Gets the current context for showing dialogs
  static BuildContext? get context => _instance._context;

  /// Sets the context for showing dialogs related to permissions
  void setContext(BuildContext context) {
    _context = context;
  }

  // Private context storage for the platform interface
  BuildContext? _context;

  /// Gets the platform version.
  Future<String?> getPlatformVersion() {
    throw UnimplementedError('getPlatformVersion() has not been implemented.');
  }

  /// Generic method to request any permission
  Future<String> requestPermission(String method) {
    throw UnimplementedError('requestPermission() has not been implemented.');
  }

  /// Request camera permission
  Future<String> requestCameraPermission() {
    throw UnimplementedError(
      'requestCameraPermission() has not been implemented.',
    );
  }

  /// Request location permission
  Future<String> requestLocationPermission() {
    throw UnimplementedError(
      'requestLocationPermission() has not been implemented.',
    );
  }

  /// Request storage permission
  Future<String> requestStoragePermission() {
    throw UnimplementedError(
      'requestStoragePermission() has not been implemented.',
    );
  }

  /// Request bluetooth permission
  Future<String> requestBluetoothPermission() {
    throw UnimplementedError(
      'requestBluetoothPermission() has not been implemented.',
    );
  }

  /// Request body sensors permission
  Future<String> requestSensorsPermission() {
    throw UnimplementedError(
      'requestSensorsPermission() has not been implemented.',
    );
  }

  /// Request wifi permission
  Future<String> requestWifiPermission() {
    throw UnimplementedError(
      'requestWifiPermission() has not been implemented.',
    );
  }

  /// Request contacts permission
  Future<String> requestContactsPermission() {
    throw UnimplementedError(
      'requestContactsPermission() has not been implemented.',
    );
  }

  /// Request SMS permission
  Future<String> requestSmsPermission() {
    throw UnimplementedError(
      'requestSmsPermission() has not been implemented.',
    );
  }

  /// Request notification permission
  Future<String> requestNotificationPermission() {
    throw UnimplementedError(
      'requestNotificationPermission() has not been implemented.',
    );
  }

  /// Request alarm permission
  Future<String> requestAlarmPermission() {
    throw UnimplementedError(
      'requestAlarmPermission() has not been implemented.',
    );
  }

  /// Request microphone permission
  Future<String> requestMicrophonePermission() {
    throw UnimplementedError(
      'requestMicrophonePermission() has not been implemented.',
    );
  }

  /// Request calendar permission
  Future<String> requestCalendarPermission() {
    throw UnimplementedError(
      'requestCalendarPermission() has not been implemented.',
    );
  }

  /// Request phone permission
  Future<String> requestPhonePermission() {
    throw UnimplementedError(
      'requestPhonePermission() has not been implemented.',
    );
  }

  /// Request activity recognition permission
  Future<String> requestActivityRecognitionPermission() {
    throw UnimplementedError(
      'requestActivityRecognitionPermission() has not been implemented.',
    );
  }

  /// Request nearby devices permission
  Future<String> requestNearbyDevicesPermission() {
    throw UnimplementedError(
      'requestNearbyDevicesPermission() has not been implemented.',
    );
  }

  /// Request health permission
  Future<String> requestHealthPermission() {
    throw UnimplementedError(
      'requestHealthPermission() has not been implemented.',
    );
  }

  /// Request reminders permission (iOS/macOS)
  Future<String> requestRemindersPermission() {
    throw UnimplementedError(
      'requestRemindersPermission() has not been implemented.',
    );
  }

  /// Request speech recognition permission (iOS/macOS)
  Future<String> requestSpeechRecognitionPermission() {
    throw UnimplementedError(
      'requestSpeechRecognitionPermission() has not been implemented.',
    );
  }

  /// Request music library permission (iOS)
  Future<String> requestMusicLibraryPermission() {
    throw UnimplementedError(
      'requestMusicLibraryPermission() has not been implemented.',
    );
  }

  /// Request manage external storage (Android)
  Future<String> requestManageExternalStorage() {
    throw UnimplementedError(
      'requestManageExternalStorage() has not been implemented.',
    );
  }

  /// Request dynamic permissions (multiple)
  Future<Map<String, String>> requestDynamicPermissions(
    List<String> permissions,
  ) {
    throw UnimplementedError(
      'requestDynamicPermissions() has not been implemented.',
    );
  }

  /// Check status of a specific permission
  Future<String> checkPermissionStatus(String permission) {
    throw UnimplementedError(
      'checkPermissionStatus() has not been implemented.',
    );
  }

  /// Check status of multiple permissions
  Future<Map<String, String>> checkMultiplePermissions(
    List<String> permissions,
  ) {
    throw UnimplementedError(
      'checkMultiplePermissions() has not been implemented.',
    );
  }

  /// Open app settings
  Future<bool> openAppSettings() {
    throw UnimplementedError('openAppSettings() has not been implemented.');
  }

  /// Open camera settings
  Future<void> openCameraSettings() {
    throw UnimplementedError('openCameraSettings() has not been implemented.');
  }

  /// Open microphone settings
  Future<void> openMicrophoneSettings() {
    throw UnimplementedError(
      'openMicrophoneSettings() has not been implemented.',
    );
  }

  /// Open location settings
  Future<void> openLocationSettings() {
    throw UnimplementedError(
      'openLocationSettings() has not been implemented.',
    );
  }

  /// Open notification settings
  Future<void> openNotificationSettings() {
    throw UnimplementedError(
      'openNotificationSettings() has not been implemented.',
    );
  }

  /// Open alarm settings (Android)
  Future<void> openAlarmSettings() {
    throw UnimplementedError('openAlarmSettings() has not been implemented.');
  }

  // Windows specific methods
  /// Request camera permission on Windows
  Future<String> requestCameraPermissionWindows() {
    throw UnimplementedError(
      'requestCameraPermissionWindows() has not been implemented.',
    );
  }

  /// Request microphone permission on Windows
  Future<String> requestMicrophonePermissionWindows() {
    throw UnimplementedError(
      'requestMicrophonePermissionWindows() has not been implemented.',
    );
  }

  /// Check camera permission status on Windows
  Future<String> checkCameraPermissionWindows() {
    throw UnimplementedError(
      'checkCameraPermissionWindows() has not been implemented.',
    );
  }

  /// Check microphone permission status on Windows
  Future<String> checkMicrophonePermissionWindows() {
    throw UnimplementedError(
      'checkMicrophonePermissionWindows() has not been implemented.',
    );
  }

  /// Check permission status on Windows
  Future<String> checkPermissionStatusWindows(String permission) {
    throw UnimplementedError(
      'checkPermissionStatusWindows() has not been implemented.',
    );
  }

  /// Open Windows app settings
  Future<void> openAppSettingsWindows() {
    throw UnimplementedError(
      'openAppSettingsWindows() has not been implemented.',
    );
  }

  /// Open Windows camera settings
  Future<void> openCameraSettingsWindows() {
    throw UnimplementedError(
      'openCameraSettingsWindows() has not been implemented.',
    );
  }

  /// Open Windows microphone settings
  Future<void> openMicrophoneSettingsWindows() {
    throw UnimplementedError(
      'openMicrophoneSettingsWindows() has not been implemented.',
    );
  }

  /// Request location permission on Windows
  Future<String> requestLocationPermissionWindows() {
    throw UnimplementedError(
      'requestLocationPermissionWindows() has not been implemented.',
    );
  }

  /// Check location permission status on Windows
  Future<String> checkLocationPermissionWindows() {
    throw UnimplementedError(
      'checkLocationPermissionWindows() has not been implemented.',
    );
  }

  /// Request notification permission on Windows
  Future<String> requestNotificationPermissionWindows() {
    throw UnimplementedError(
      'requestNotificationPermissionWindows() has not been implemented.',
    );
  }

  /// Check notification permission status on Windows
  Future<String> checkNotificationPermissionWindows() {
    throw UnimplementedError(
      'checkNotificationPermissionWindows() has not been implemented.',
    );
  }

  /// Request radios permission on Windows
  Future<String> requestRadiosPermissionWindows() {
    throw UnimplementedError(
      'requestRadiosPermissionWindows() has not been implemented.',
    );
  }

  /// Check radios permission status on Windows
  Future<String> checkRadiosPermissionWindows() {
    throw UnimplementedError(
      'checkRadiosPermissionWindows() has not been implemented.',
    );
  }

  /// Request voice activation permission on Windows
  Future<String> requestVoiceActivationPermissionWindows() {
    throw UnimplementedError(
      'requestVoiceActivationPermissionWindows() has not been implemented.',
    );
  }

  /// Check voice activation permission status on Windows
  Future<String> checkVoiceActivationPermissionWindows() {
    throw UnimplementedError(
      'checkVoiceActivationPermissionWindows() has not been implemented.',
    );
  }

  /// Request email permission on Windows
  Future<String> requestEmailPermissionWindows() {
    throw UnimplementedError(
      'requestEmailPermissionWindows() has not been implemented.',
    );
  }

  /// Check email permission status on Windows
  Future<String> checkEmailPermissionWindows() {
    throw UnimplementedError(
      'checkEmailPermissionWindows() has not been implemented.',
    );
  }

  /// Open Windows location settings
  Future<void> openLocationSettingsWindows() {
    throw UnimplementedError(
      'openLocationSettingsWindows() has not been implemented.',
    );
  }

  /// Open Windows notification settings
  Future<void> openNotificationSettingsWindows() {
    throw UnimplementedError(
      'openNotificationSettingsWindows() has not been implemented.',
    );
  }

  /// Open Windows radios settings
  Future<void> openRadiosSettingsWindows() {
    throw UnimplementedError(
      'openRadiosSettingsWindows() has not been implemented.',
    );
  }

  /// Open Windows speech settings
  Future<void> openSpeechSettingsWindows() {
    throw UnimplementedError(
      'openSpeechSettingsWindows() has not been implemented.',
    );
  }

  // macOS specific methods
  /// Request camera permission on macOS
  Future<String> requestCameraPermissionMac() {
    throw UnimplementedError(
      'requestCameraPermissionMac() has not been implemented.',
    );
  }

  /// Request microphone permission on macOS
  Future<String> requestMicrophonePermissionMac() {
    throw UnimplementedError(
      'requestMicrophonePermissionMac() has not been implemented.',
    );
  }

  /// Request location permission on macOS
  Future<String> requestLocationPermissionMac() {
    throw UnimplementedError(
      'requestLocationPermissionMac() has not been implemented.',
    );
  }

  /// Request photo library permission on macOS
  Future<String> requestPhotoLibraryPermissionMac() {
    throw UnimplementedError(
      'requestPhotoLibraryPermissionMac() has not been implemented.',
    );
  }

  /// Request contacts permission on macOS
  Future<String> requestContactsPermissionMac() {
    throw UnimplementedError(
      'requestContactsPermissionMac() has not been implemented.',
    );
  }

  /// Request notification permission on macOS
  Future<String> requestNotificationPermissionMac() {
    throw UnimplementedError(
      'requestNotificationPermissionMac() has not been implemented.',
    );
  }

  /// Request Bluetooth permission on macOS
  Future<String> requestBluetoothPermissionMac() {
    throw UnimplementedError(
      'requestBluetoothPermissionMac() has not been implemented.',
    );
  }

  /// Request calendar permission on macOS
  Future<String> requestCalendarPermissionMac() {
    throw UnimplementedError(
      'requestCalendarPermissionMac() has not been implemented.',
    );
  }

  /// Request reminders permission on macOS
  Future<String> requestRemindersPermissionMac() {
    throw UnimplementedError(
      'requestRemindersPermissionMac() has not been implemented.',
    );
  }

  /// Request speech recognition permission on macOS
  Future<String> requestSpeechRecognitionPermissionMac() {
    throw UnimplementedError(
      'requestSpeechRecognitionPermissionMac() has not been implemented.',
    );
  }

  /// Check camera permission status on macOS
  Future<String> checkCameraPermissionMac() {
    throw UnimplementedError(
      'checkCameraPermissionMac() has not been implemented.',
    );
  }

  /// Check microphone permission status on macOS
  Future<String> checkMicrophonePermissionMac() {
    throw UnimplementedError(
      'checkMicrophonePermissionMac() has not been implemented.',
    );
  }

  /// Check location permission status on macOS
  Future<String> checkLocationPermissionMac() {
    throw UnimplementedError(
      'checkLocationPermissionMac() has not been implemented.',
    );
  }

  /// Check photo library permission status on macOS
  Future<String> checkPhotoLibraryPermissionMac() {
    throw UnimplementedError(
      'checkPhotoLibraryPermissionMac() has not been implemented.',
    );
  }

  /// Check contacts permission status on macOS
  Future<String> checkContactsPermissionMac() {
    throw UnimplementedError(
      'checkContactsPermissionMac() has not been implemented.',
    );
  }

  /// Check notification permission status on macOS
  Future<String> checkNotificationPermissionMac() {
    throw UnimplementedError(
      'checkNotificationPermissionMac() has not been implemented.',
    );
  }

  /// Check Bluetooth permission status on macOS
  Future<String> checkBluetoothPermissionMac() {
    throw UnimplementedError(
      'checkBluetoothPermissionMac() has not been implemented.',
    );
  }

  /// Check calendar permission status on macOS
  Future<String> checkCalendarPermissionMac() {
    throw UnimplementedError(
      'checkCalendarPermissionMac() has not been implemented.',
    );
  }

  /// Check reminders permission status on macOS
  Future<String> checkRemindersPermissionMac() {
    throw UnimplementedError(
      'checkRemindersPermissionMac() has not been implemented.',
    );
  }

  /// Check speech recognition permission status on macOS
  Future<String> checkSpeechRecognitionPermissionMac() {
    throw UnimplementedError(
      'checkSpeechRecognitionPermissionMac() has not been implemented.',
    );
  }

  /// Open macOS app settings
  Future<void> openAppSettingsMac() {
    throw UnimplementedError('openAppSettingsMac() has not been implemented.');
  }

  // Linux specific methods
  /// Request camera permission on Linux
  Future<String> requestCameraPermissionLinux() {
    throw UnimplementedError(
      'requestCameraPermissionLinux() has not been implemented.',
    );
  }

  /// Request microphone permission on Linux
  Future<String> requestMicrophonePermissionLinux() {
    throw UnimplementedError(
      'requestMicrophonePermissionLinux() has not been implemented.',
    );
  }

  /// Request location permission on Linux
  Future<String> requestLocationPermissionLinux() {
    throw UnimplementedError(
      'requestLocationPermissionLinux() has not been implemented.',
    );
  }

  /// Request storage permission on Linux
  Future<String> requestStoragePermissionLinux() {
    throw UnimplementedError(
      'requestStoragePermissionLinux() has not been implemented.',
    );
  }

  /// Request contacts permission on Linux
  Future<String> requestContactsPermissionLinux() {
    throw UnimplementedError(
      'requestContactsPermissionLinux() has not been implemented.',
    );
  }

  /// Request calendar permission on Linux
  Future<String> requestCalendarPermissionLinux() {
    throw UnimplementedError(
      'requestCalendarPermissionLinux() has not been implemented.',
    );
  }

  /// Request notification permission on Linux
  Future<String> requestNotificationPermissionLinux() {
    throw UnimplementedError(
      'requestNotificationPermissionLinux() has not been implemented.',
    );
  }

  /// Request Bluetooth permission on Linux
  Future<String> requestBluetoothPermissionLinux() {
    throw UnimplementedError(
      'requestBluetoothPermissionLinux() has not been implemented.',
    );
  }

  /// Request network permission on Linux
  Future<String> requestNetworkPermissionLinux() {
    throw UnimplementedError(
      'requestNetworkPermissionLinux() has not been implemented.',
    );
  }

  /// Request USB permission on Linux
  Future<String> requestUsbPermissionLinux() {
    throw UnimplementedError(
      'requestUsbPermissionLinux() has not been implemented.',
    );
  }

  /// Open Linux app settings
  Future<void> openAppSettingsLinux() {
    throw UnimplementedError(
      'openAppSettingsLinux() has not been implemented.',
    );
  }

  // Storage methods
  Future<bool> storageWrite(String key, Object? value) {
    throw UnimplementedError('storageWrite() has not been implemented.');
  }

  Future<Object?> storageRead(String key, Object? defaultValue) {
    throw UnimplementedError('storageRead() has not been implemented.');
  }

  Future<bool> storageContains(String key) {
    throw UnimplementedError('storageContains() has not been implemented.');
  }

  Future<bool> storageRemove(String key) {
    throw UnimplementedError('storageRemove() has not been implemented.');
  }

  Future<bool> storageClear() {
    throw UnimplementedError('storageClear() has not been implemented.');
  }

  // Android specific methods
  Future<bool> openHealthConnectPlayStore() {
    throw UnimplementedError(
      'openHealthConnectPlayStore() has not been implemented.',
    );
  }

  Future<bool> canScheduleExactAlarms() {
    throw UnimplementedError(
      'canScheduleExactAlarms() has not been implemented.',
    );
  }

  Future<bool> checkAlarmPermissionAfterSettings() {
    throw UnimplementedError(
      'checkAlarmPermissionAfterSettings() has not been implemented.',
    );
  }

  Future<int> getAndroidVersion() {
    throw UnimplementedError('getAndroidVersion() has not been implemented.');
  }

  Future<bool> hasModernStorageAccess() {
    throw UnimplementedError(
      'hasModernStorageAccess() has not been implemented.',
    );
  }

  Future<bool> clearPermissionCounts() {
    throw UnimplementedError(
      'clearPermissionCounts() has not been implemented.',
    );
  }
}
