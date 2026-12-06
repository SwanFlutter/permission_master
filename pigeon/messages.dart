import 'package:pigeon/pigeon.dart';

// This file is where you define the interface between Dart code and host
// platform code. After editing this file, run
//   dart run pigeon --input pigeon/messages.dart
// to re-generate all of the output files.
//
// To learn more about Pigeon, see https://pub.dev/packages/pigeon.

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'permission_master',
    dartOut: 'lib/src/messages.g.dart',
    cppHeaderOut: 'windows/messages.g.h',
    cppSourceOut: 'windows/messages.g.cpp',
    cppOptions: CppOptions(namespace: 'permission_master'),
    gobjectHeaderOut: 'linux/messages.g.h',
    gobjectSourceOut: 'linux/messages.g.cc',
    kotlinOut:
        'android/src/main/kotlin/com/example/permission_master/Messages.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.example.permission_master'),
    swiftOut: [
      'ios/permission_master/Sources/permission_master/Messages.g.swift',
      'macos/permission_master/Sources/permission_master/Messages.g.swift',
    ],
  ),
)
/// Every status string returned by a request or check method. Hosts always
/// answer with one of:
///
///   GRANTED, DENIED, DENIED_WITH_RATIONALE, PERMANENTLY_DENIED,
///   RESTRICTED, LIMITED, NOT_DETERMINED, OPEN_SETTINGS,
///   REQUIRES_HEALTH_CONNECT_APP, NOT_SUPPORTED, ERROR
@HostApi()
abstract class PermissionMasterPluginApi {
  /// Returns the system version of the host platform.
  String getPlatformVersion();

  // ===== Generic permission requests (wait for user interaction) =====

  /// Request camera permission
  @async
  String requestCameraPermission();

  /// Request location permission
  @async
  String requestLocationPermission();

  /// Request storage permission
  @async
  String requestStoragePermission();

  /// Request bluetooth permission
  @async
  String requestBluetoothPermission();

  /// Request body sensors permission
  @async
  String requestSensorsPermission();

  /// Request wifi permission
  @async
  String requestWifiPermission();

  /// Request contacts permission
  @async
  String requestContactsPermission();

  /// Request SMS permission
  @async
  String requestSmsPermission();

  /// Request notification permission
  @async
  String requestNotificationPermission();

  /// Request alarm permission. On Android 12+ this opens the exact-alarm
  /// settings screen and returns OPEN_SETTINGS when the permission is missing.
  String requestAlarmPermission();

  /// Request microphone permission
  @async
  String requestMicrophonePermission();

  /// Request calendar permission
  @async
  String requestCalendarPermission();

  /// Request phone permission
  @async
  String requestPhonePermission();

  /// Request activity recognition permission
  @async
  String requestActivityRecognitionPermission();

  /// Request nearby devices permission
  @async
  String requestNearbyDevicesPermission();

  /// Request health permission
  @async
  String requestHealthPermission();

  /// Request reminders permission (iOS / macOS)
  @async
  String requestRemindersPermission();

  /// Request speech recognition permission (iOS / macOS)
  @async
  String requestSpeechRecognitionPermission();

  /// Request music library permission (iOS)
  @async
  String requestMusicLibraryPermission();

  /// Request manage-all-files access (Android 11+). Returns immediately.
  String requestManageExternalStorage();

  /// Request a set of permissions one by one and report the final status of
  /// each permission.
  @async
  Map<String, String> requestDynamicPermissions(List<String> permissions);

  // ===== Status checks =====

  /// Check status of a specific permission.
  @async
  String checkPermissionStatus(String permission);

  /// Check status of multiple permissions.
  @async
  Map<String, String> checkMultiplePermissions(List<String> permissions);

  // ===== Settings screens =====

  /// Open app settings
  @async
  bool openAppSettings();

  /// Open camera settings
  @async
  void openCameraSettings();

  /// Open microphone settings
  @async
  void openMicrophoneSettings();

  /// Open location settings
  @async
  void openLocationSettings();

  /// Open notification settings
  @async
  void openNotificationSettings();

  /// Open the Android exact-alarm settings screen.
  @async
  void openAlarmSettings();

  // ===== Windows methods (open the matching settings page and return) =====

  /// Request camera permission on Windows
  String requestCameraPermissionWindows();

  /// Request microphone permission on Windows
  String requestMicrophonePermissionWindows();

  /// Check camera permission status on Windows
  String checkCameraPermissionWindows();

  /// Check microphone permission status on Windows
  String checkMicrophonePermissionWindows();

  /// Check permission status on Windows
  String checkPermissionStatusWindows(String permission);

  /// Open Windows app settings
  @async
  void openAppSettingsWindows();

  /// Open Windows camera settings
  @async
  void openCameraSettingsWindows();

  /// Open Windows microphone settings
  @async
  void openMicrophoneSettingsWindows();

  /// Request location permission on Windows
  String requestLocationPermissionWindows();

  /// Check location permission status on Windows
  String checkLocationPermissionWindows();

  /// Request notification permission on Windows
  String requestNotificationPermissionWindows();

  /// Check notification permission status on Windows
  String checkNotificationPermissionWindows();

  /// Request radios permission on Windows
  String requestRadiosPermissionWindows();

  /// Check radios permission status on Windows
  String checkRadiosPermissionWindows();

  /// Request voice activation permission on Windows
  String requestVoiceActivationPermissionWindows();

  /// Check voice activation permission status on Windows
  String checkVoiceActivationPermissionWindows();

  /// Request email permission on Windows
  String requestEmailPermissionWindows();

  /// Check email permission status on Windows
  String checkEmailPermissionWindows();

  /// Open Windows location settings
  @async
  void openLocationSettingsWindows();

  /// Open Windows notification settings
  @async
  void openNotificationSettingsWindows();

  /// Open Windows radios settings
  @async
  void openRadiosSettingsWindows();

  /// Open Windows speech settings
  @async
  void openSpeechSettingsWindows();

  // ===== macOS methods (wait for the native permission dialog) =====

  /// Request camera permission on macOS
  @async
  String requestCameraPermissionMac();

  /// Request microphone permission on macOS
  @async
  String requestMicrophonePermissionMac();

  /// Request location permission on macOS
  @async
  String requestLocationPermissionMac();

  /// Request photo library permission on macOS
  @async
  String requestPhotoLibraryPermissionMac();

  /// Request contacts permission on macOS
  @async
  String requestContactsPermissionMac();

  /// Request notification permission on macOS
  @async
  String requestNotificationPermissionMac();

  /// Request Bluetooth permission on macOS
  @async
  String requestBluetoothPermissionMac();

  /// Request calendar permission on macOS
  @async
  String requestCalendarPermissionMac();

  /// Request reminders permission on macOS
  @async
  String requestRemindersPermissionMac();

  /// Request speech recognition permission on macOS
  @async
  String requestSpeechRecognitionPermissionMac();

  /// Check camera permission status on macOS
  @async
  String checkCameraPermissionMac();

  /// Check microphone permission status on macOS
  @async
  String checkMicrophonePermissionMac();

  /// Check location permission status on macOS
  @async
  String checkLocationPermissionMac();

  /// Check photo library permission status on macOS
  @async
  String checkPhotoLibraryPermissionMac();

  /// Check contacts permission status on macOS
  @async
  String checkContactsPermissionMac();

  /// Check notification permission status on macOS
  @async
  String checkNotificationPermissionMac();

  /// Check Bluetooth permission status on macOS
  @async
  String checkBluetoothPermissionMac();

  /// Check calendar permission status on macOS
  @async
  String checkCalendarPermissionMac();

  /// Check reminders permission status on macOS
  @async
  String checkRemindersPermissionMac();

  /// Check speech recognition permission status on macOS
  @async
  String checkSpeechRecognitionPermissionMac();

  /// Open macOS app settings
  @async
  void openAppSettingsMac();

  // ===== Linux methods =====

  /// Request camera permission on Linux
  @async
  String requestCameraPermissionLinux();

  /// Request microphone permission on Linux
  @async
  String requestMicrophonePermissionLinux();

  /// Request location permission on Linux
  @async
  String requestLocationPermissionLinux();

  /// Request storage permission on Linux
  @async
  String requestStoragePermissionLinux();

  /// Request contacts permission on Linux
  @async
  String requestContactsPermissionLinux();

  /// Request calendar permission on Linux
  @async
  String requestCalendarPermissionLinux();

  /// Request notification permission on Linux
  @async
  String requestNotificationPermissionLinux();

  /// Request Bluetooth permission on Linux
  @async
  String requestBluetoothPermissionLinux();

  /// Request network permission on Linux
  @async
  String requestNetworkPermissionLinux();

  /// Request USB permission on Linux
  @async
  String requestUsbPermissionLinux();

  /// Open Linux app settings
  @async
  void openAppSettingsLinux();

  // ===== Storage bridge =====

  /// Storage write
  bool storageWrite(String key, Object? value);

  /// Storage read
  Object? storageRead(String key, Object? defaultValue);

  /// Storage contains
  bool storageContains(String key);

  /// Storage remove
  bool storageRemove(String key);

  /// Storage clear
  bool storageClear();

  // ===== Android specific =====

  /// Open Health Connect Play Store (Android)
  bool openHealthConnectPlayStore();

  /// Check if can schedule exact alarms (Android)
  bool canScheduleExactAlarms();

  /// Check alarm permission after settings (Android)
  bool checkAlarmPermissionAfterSettings();

  /// Get Android version (Android)
  int getAndroidVersion();

  /// Check modern storage access (Android)
  bool hasModernStorageAccess();

  /// Clear permission counts (Android)
  bool clearPermissionCounts();
}

@FlutterApi()
abstract class PermissionMasterFlutterApi {
  /// Native signals Dart that the user must grant the exact-alarm permission
  /// in the system settings screen.
  void onAlarmPermissionNeeded();
}
