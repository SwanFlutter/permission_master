import Flutter
import UIKit
import AVFoundation
import Photos
import CoreLocation
import Contacts
import CoreBluetooth
import UserNotifications
import EventKit
import CoreMotion
import Speech
import MediaPlayer
import HealthKit

/// Native host implementation of `PermissionMasterPluginApi` for iOS.
public class PermissionMasterPlugin: NSObject, PermissionMasterPluginApi, CLLocationManagerDelegate, CBCentralManagerDelegate {
  private var locationManager: CLLocationManager?
  private var locationResult: ((String) -> Void)?
  private var bluetoothManager: CBCentralManager?
  private var bluetoothResult: ((String) -> Void)?
  private var motionManager: CMMotionActivityManager?
  private var motionResult: ((String) -> Void)?
  private let healthStore = HKHealthStore()
  private let storage = GetStorage()
  private let permissionHelper = PermissionHelper.shared

  public static func register(with registrar: FlutterPluginRegistrar) {
    let instance = PermissionMasterPlugin()
    PermissionMasterPluginApiSetup.setUp(binaryMessenger: registrar.messenger(), api: instance)
  }

  // MARK: - Continuation Helper

  /// Bridges a callback-based system API into an async method.
  private func awaitCallback<T>(_ body: @escaping (@escaping (T) -> Void) -> Void) async throws -> T {
    return try await withCheckedThrowingContinuation { continuation in
      body { value in
        continuation.resume(returning: value)
      }
    }
  }

  // MARK: - PermissionMasterPluginApi Implementation

  public func getPlatformVersion() throws -> String {
    return "iOS " + UIDevice.current.systemVersion
  }

  public func requestCameraPermission() async throws -> String {
    let status = AVCaptureDevice.authorizationStatus(for: .video)

    if status == .notDetermined {
      if permissionHelper.canRequestPermission(for: "camera") {
        permissionHelper.incrementRequestCount(for: "camera")
        let statusString: String = try await awaitCallback { completion in
          AVCaptureDevice.requestAccess(for: .video) { granted in
            DispatchQueue.main.async {
              completion(granted ? "GRANTED" : "DENIED")
            }
          }
        }
        try? storage.write("permission_camera_status", value: statusString)
        return statusString
      }
    }

    let statusString = mapCameraStatus(status)
    try? storage.write("permission_camera_status", value: statusString)
    return statusString
  }

  public func requestLocationPermission() async throws -> String {
    return try await awaitCallback { completion in
      self.locationResult = completion
      let manager = CLLocationManager()
      manager.delegate = self
      self.locationManager = manager
      manager.requestWhenInUseAuthorization()
    }
  }

  public func requestStoragePermission() async throws -> String {
    return try await requestPhotosPermission()
  }

  public func requestBluetoothPermission() async throws -> String {
    return try await awaitCallback { completion in
      self.bluetoothResult = completion
      self.bluetoothManager = CBCentralManager(delegate: self, queue: nil)
    }
  }

  public func requestSensorsPermission() async throws -> String {
    // On iOS, body sensors are typically handled through HealthKit or CoreMotion
    return try await requestMotionPermission()
  }

  public func requestWifiPermission() async throws -> String {
    // iOS doesn't have a direct WiFi permission, it's handled through network access
    return "GRANTED"
  }

  public func requestContactsPermission() async throws -> String {
    let store = CNContactStore()
    let status = CNContactStore.authorizationStatus(for: .contacts)
    if status == .notDetermined {
      return try await awaitCallback { completion in
        store.requestAccess(for: .contacts) { granted, _ in
          DispatchQueue.main.async {
            completion(granted ? "GRANTED" : "DENIED")
          }
        }
      }
    }
    return mapContactsStatus(status)
  }

  public func requestSmsPermission() async throws -> String {
    // iOS doesn't have a direct SMS permission
    return "NOT_SUPPORTED"
  }

  public func requestNotificationPermission() async throws -> String {
    return try await awaitCallback { completion in
      let center = UNUserNotificationCenter.current()
      center.getNotificationSettings { settings in
        if settings.authorizationStatus == .notDetermined {
          center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
              completion(granted ? "GRANTED" : "DENIED")
            }
          }
          return
        }
        DispatchQueue.main.async {
          completion(self.mapNotificationStatus(settings.authorizationStatus))
        }
      }
    }
  }

  public func requestAlarmPermission() throws -> String {
    // iOS doesn't have a direct alarm permission like Android
    return "GRANTED"
  }

  public func requestMicrophonePermission() async throws -> String {
    let status = AVAudioSession.sharedInstance().recordPermission

    if status == .undetermined {
      if permissionHelper.canRequestPermission(for: "microphone") {
        permissionHelper.incrementRequestCount(for: "microphone")
        let statusString: String = try await awaitCallback { completion in
          AVAudioSession.sharedInstance().requestRecordPermission { granted in
            DispatchQueue.main.async {
              completion(granted ? "GRANTED" : "DENIED")
            }
          }
        }
        try? storage.write("permission_microphone_status", value: statusString)
        return statusString
      }
    }

    let statusString = mapMicrophoneStatus(status)
    try? storage.write("permission_microphone_status", value: statusString)
    return statusString
  }

  public func requestCalendarPermission() async throws -> String {
    let store = EKEventStore()
    let status = EKEventStore.authorizationStatus(for: .event)
    if status == .notDetermined {
      return try await awaitCallback { completion in
        store.requestAccess(to: .event) { granted, _ in
          DispatchQueue.main.async {
            completion(granted ? "GRANTED" : "DENIED")
          }
        }
      }
    }
    return mapCalendarStatus(status)
  }

  public func requestPhonePermission() async throws -> String {
    // iOS doesn't have a direct phone permission
    return "NOT_SUPPORTED"
  }

  public func requestActivityRecognitionPermission() async throws -> String {
    return try await requestMotionPermission()
  }

  public func requestNearbyDevicesPermission() async throws -> String {
    // iOS 13+ uses Bluetooth permissions for nearby devices
    return try await requestBluetoothPermission()
  }

  public func requestHealthPermission() async throws -> String {
    if !HKHealthStore.isHealthDataAvailable() {
      return "NOT_SUPPORTED"
    }

    // Define health data types to read
    let readTypes: Set<HKObjectType> = [
      HKObjectType.workoutType(),
      HKObjectType.quantityType(forIdentifier: .stepCount)!,
      HKObjectType.quantityType(forIdentifier: .heartRate)!,
      HKObjectType.quantityType(forIdentifier: .activeEnergyBurned)!,
      HKObjectType.quantityType(forIdentifier: .distanceWalkingRunning)!,
    ]

    // Define health data types to write (optional)
    let writeTypes: Set<HKSampleType> = [
      HKObjectType.workoutType(),
      HKObjectType.quantityType(forIdentifier: .stepCount)!,
    ]

    let success: Bool = try await awaitCallback { completion in
      healthStore.requestAuthorization(toShare: writeTypes, read: readTypes) { result, error in
        DispatchQueue.main.async {
          completion(error == nil && result)
        }
      }
    }

    if !success {
      return "DENIED"
    }

    let stepCountType = HKObjectType.quantityType(forIdentifier: .stepCount)!
    let status = healthStore.authorizationStatus(for: stepCountType)
    return mapHealthStatus(status)
  }

  public func requestRemindersPermission() async throws -> String {
    let store = EKEventStore()
    let status = EKEventStore.authorizationStatus(for: .reminder)
    if status == .notDetermined {
      return try await awaitCallback { completion in
        store.requestAccess(to: .reminder) { granted, _ in
          DispatchQueue.main.async {
            completion(granted ? "GRANTED" : "DENIED")
          }
        }
      }
    }
    return mapCalendarStatus(status)
  }

  public func requestSpeechRecognitionPermission() async throws -> String {
    let status = SFSpeechRecognizer.authorizationStatus()
    if status == .notDetermined {
      return try await awaitCallback { completion in
        SFSpeechRecognizer.requestAuthorization { newStatus in
          DispatchQueue.main.async {
            completion(self.mapSpeechStatus(newStatus))
          }
        }
      }
    }
    return mapSpeechStatus(status)
  }

  public func requestMusicLibraryPermission() async throws -> String {
    let status = MPMediaLibrary.authorizationStatus()
    if status == .notDetermined {
      return try await awaitCallback { completion in
        MPMediaLibrary.requestAuthorization { newStatus in
          DispatchQueue.main.async {
            completion(self.mapMusicStatus(newStatus))
          }
        }
      }
    }
    return mapMusicStatus(status)
  }

  public func requestManageExternalStorage() throws -> String {
    return "NOT_SUPPORTED"
  }

  public func requestDynamicPermissions(permissions: [String]) async throws -> [String: String] {
    var result: [String: String] = [:]
    for permission in permissions {
      let status: String
      switch permission {
      case "camera":
        status = try await requestCameraPermission()
      case "location", "fine_location", "coarse_location":
        status = try await requestLocationPermission()
      case "storage", "photos", "photo_library":
        status = try await requestStoragePermission()
      case "microphone":
        status = try await requestMicrophonePermission()
      case "contacts":
        status = try await requestContactsPermission()
      case "bluetooth":
        status = try await requestBluetoothPermission()
      case "notification", "notifications":
        status = try await requestNotificationPermission()
      case "calendar":
        status = try await requestCalendarPermission()
      case "reminders":
        status = try await requestRemindersPermission()
      case "speech":
        status = try await requestSpeechRecognitionPermission()
      case "music":
        status = try await requestMusicLibraryPermission()
      case "motion", "activity_recognition":
        status = try await requestActivityRecognitionPermission()
      default:
        status = "NOT_SUPPORTED"
      }
      result[permission] = status
    }
    return result
  }

  public func checkPermissionStatus(permission: String) async throws -> String {
    switch permission {
    case "camera":
      return mapCameraStatus(AVCaptureDevice.authorizationStatus(for: .video))
    case "photos":
      return mapPhotosStatus(PHPhotoLibrary.authorizationStatus(for: .readWrite))
    case "microphone":
      return mapMicrophoneStatus(AVAudioSession.sharedInstance().recordPermission)
    case "health":
      if !HKHealthStore.isHealthDataAvailable() {
        return "NOT_SUPPORTED"
      }
      let stepCountType = HKObjectType.quantityType(forIdentifier: .stepCount)!
      let status = healthStore.authorizationStatus(for: stepCountType)
      return mapHealthStatus(status)
    case "location":
      if #available(iOS 14.0, *) {
        return mapLocationStatus(CLLocationManager().authorizationStatus)
      }
      return mapLocationStatus(CLLocationManager.authorizationStatus())
    case "contacts":
      return mapContactsStatus(CNContactStore.authorizationStatus(for: .contacts))
    case "bluetooth":
      if #available(iOS 13.0, *) {
        return mapBluetoothStatus(CBManager.authorization)
      }
      return "GRANTED"
    case "notifications":
      // Async lookup avoids blocking the main thread.
      return try await awaitCallback { completion in
        UNUserNotificationCenter.current().getNotificationSettings { settings in
          DispatchQueue.main.async {
            completion(self.mapNotificationStatus(settings.authorizationStatus))
          }
        }
      }
    case "calendar":
      return mapCalendarStatus(EKEventStore.authorizationStatus(for: .event))
    case "motion":
      return mapMotionStatus(CMMotionActivityManager.authorizationStatus())
    case "speech":
      return mapSpeechStatus(SFSpeechRecognizer.authorizationStatus())
    case "reminders":
      return mapCalendarStatus(EKEventStore.authorizationStatus(for: .reminder))
    case "music":
      return mapMusicStatus(MPMediaLibrary.authorizationStatus())
    default:
      return "NOT_DETERMINED"
    }
  }

  public func checkMultiplePermissions(permissions: [String]) async throws -> [String: String] {
    var result: [String: String] = [:]
    for permission in permissions {
      result[permission] = try await checkPermissionStatus(permission: permission)
    }
    return result
  }

  public func openAppSettings() async throws -> Bool {
    guard let settingsUrl = URL(string: UIApplication.openSettingsURLString) else {
      return false
    }
    if !UIApplication.shared.canOpenURL(settingsUrl) {
      return false
    }
    return try await awaitCallback { completion in
      UIApplication.shared.open(settingsUrl, options: [:]) { success in
        completion(success)
      }
    }
  }

  public func openCameraSettings() async throws {
    _ = try await openAppSettings()
  }

  public func openMicrophoneSettings() async throws {
    _ = try await openAppSettings()
  }

  public func openLocationSettings() async throws {
    _ = try await openAppSettings()
  }

  public func openNotificationSettings() async throws {
    _ = try await openAppSettings()
  }

  public func openAlarmSettings() async throws {
    _ = try await openAppSettings()
  }

  // MARK: - Windows Methods (Not implemented on iOS)

  public func requestCameraPermissionWindows() throws -> String { return "NOT_SUPPORTED" }
  public func requestMicrophonePermissionWindows() throws -> String { return "NOT_SUPPORTED" }
  public func checkCameraPermissionWindows() throws -> String { return "NOT_SUPPORTED" }
  public func checkMicrophonePermissionWindows() throws -> String { return "NOT_SUPPORTED" }
  public func checkPermissionStatusWindows(permission: String) throws -> String { return "NOT_SUPPORTED" }
  public func openAppSettingsWindows() async throws {}
  public func openCameraSettingsWindows() async throws {}
  public func openMicrophoneSettingsWindows() async throws {}
  public func requestLocationPermissionWindows() throws -> String { return "NOT_SUPPORTED" }
  public func checkLocationPermissionWindows() throws -> String { return "NOT_SUPPORTED" }
  public func requestNotificationPermissionWindows() throws -> String { return "NOT_SUPPORTED" }
  public func checkNotificationPermissionWindows() throws -> String { return "NOT_SUPPORTED" }
  public func requestRadiosPermissionWindows() throws -> String { return "NOT_SUPPORTED" }
  public func checkRadiosPermissionWindows() throws -> String { return "NOT_SUPPORTED" }
  public func requestVoiceActivationPermissionWindows() throws -> String { return "NOT_SUPPORTED" }
  public func checkVoiceActivationPermissionWindows() throws -> String { return "NOT_SUPPORTED" }
  public func requestEmailPermissionWindows() throws -> String { return "NOT_SUPPORTED" }
  public func checkEmailPermissionWindows() throws -> String { return "NOT_SUPPORTED" }
  public func openLocationSettingsWindows() async throws {}
  public func openNotificationSettingsWindows() async throws {}
  public func openRadiosSettingsWindows() async throws {}
  public func openSpeechSettingsWindows() async throws {}

  // MARK: - macOS Methods (Not implemented on iOS)

  public func requestCameraPermissionMac() async throws -> String { return "NOT_SUPPORTED" }
  public func requestMicrophonePermissionMac() async throws -> String { return "NOT_SUPPORTED" }
  public func requestLocationPermissionMac() async throws -> String { return "NOT_SUPPORTED" }
  public func requestPhotoLibraryPermissionMac() async throws -> String { return "NOT_SUPPORTED" }
  public func requestContactsPermissionMac() async throws -> String { return "NOT_SUPPORTED" }
  public func requestNotificationPermissionMac() async throws -> String { return "NOT_SUPPORTED" }
  public func requestBluetoothPermissionMac() async throws -> String { return "NOT_SUPPORTED" }
  public func requestCalendarPermissionMac() async throws -> String { return "NOT_SUPPORTED" }
  public func requestRemindersPermissionMac() async throws -> String { return "NOT_SUPPORTED" }
  public func requestSpeechRecognitionPermissionMac() async throws -> String { return "NOT_SUPPORTED" }
  public func checkCameraPermissionMac() async throws -> String { return "NOT_SUPPORTED" }
  public func checkMicrophonePermissionMac() async throws -> String { return "NOT_SUPPORTED" }
  public func checkLocationPermissionMac() async throws -> String { return "NOT_SUPPORTED" }
  public func checkPhotoLibraryPermissionMac() async throws -> String { return "NOT_SUPPORTED" }
  public func checkContactsPermissionMac() async throws -> String { return "NOT_SUPPORTED" }
  public func checkNotificationPermissionMac() async throws -> String { return "NOT_SUPPORTED" }
  public func checkBluetoothPermissionMac() async throws -> String { return "NOT_SUPPORTED" }
  public func checkCalendarPermissionMac() async throws -> String { return "NOT_SUPPORTED" }
  public func checkRemindersPermissionMac() async throws -> String { return "NOT_SUPPORTED" }
  public func checkSpeechRecognitionPermissionMac() async throws -> String { return "NOT_SUPPORTED" }
  public func openAppSettingsMac() async throws {}

  // MARK: - Linux Methods (Not implemented on iOS)

  public func requestCameraPermissionLinux() async throws -> String { return "NOT_SUPPORTED" }
  public func requestMicrophonePermissionLinux() async throws -> String { return "NOT_SUPPORTED" }
  public func requestLocationPermissionLinux() async throws -> String { return "NOT_SUPPORTED" }
  public func requestStoragePermissionLinux() async throws -> String { return "NOT_SUPPORTED" }
  public func requestContactsPermissionLinux() async throws -> String { return "NOT_SUPPORTED" }
  public func requestCalendarPermissionLinux() async throws -> String { return "NOT_SUPPORTED" }
  public func requestNotificationPermissionLinux() async throws -> String { return "NOT_SUPPORTED" }
  public func requestBluetoothPermissionLinux() async throws -> String { return "NOT_SUPPORTED" }
  public func requestNetworkPermissionLinux() async throws -> String { return "NOT_SUPPORTED" }
  public func requestUsbPermissionLinux() async throws -> String { return "NOT_SUPPORTED" }
  public func openAppSettingsLinux() async throws {}

  // MARK: - Storage Methods

  public func storageWrite(key: String, value: Any?) throws -> Bool {
    guard let value = value else { return false }
    do {
      try storage.write(key, value: value)
      return true
    } catch {
      return false
    }
  }

  public func storageRead(key: String, defaultValue: Any?) throws -> Any? {
    return storage.read(key) ?? defaultValue
  }

  public func storageContains(key: String) throws -> Bool {
    return storage.contains(key)
  }

  public func storageRemove(key: String) throws -> Bool {
    storage.remove(key)
    return true
  }

  public func storageClear() throws -> Bool {
    storage.clear()
    return true
  }

  // MARK: - Android Specific Methods (Not implemented on iOS)

  public func openHealthConnectPlayStore() throws -> Bool { return false }
  public func canScheduleExactAlarms() throws -> Bool { return true }
  public func checkAlarmPermissionAfterSettings() throws -> Bool { return true }
  public func getAndroidVersion() throws -> Int64 { return 0 }
  public func hasModernStorageAccess() throws -> Bool { return true }
  public func clearPermissionCounts() throws -> Bool { return true }

  // MARK: - Private Request Methods

  private func requestPhotosPermission() async throws -> String {
    let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)

    if status == .notDetermined {
      if permissionHelper.canRequestPermission(for: "photos") {
        permissionHelper.incrementRequestCount(for: "photos")
        let statusString: String = try await awaitCallback { completion in
          PHPhotoLibrary.requestAuthorization(for: .readWrite) { newStatus in
            DispatchQueue.main.async {
              completion(self.mapPhotosStatus(newStatus))
            }
          }
        }
        try? storage.write("permission_photos_status", value: statusString)
        return statusString
      }
    }

    let statusString = mapPhotosStatus(status)
    try? storage.write("permission_photos_status", value: statusString)
    return statusString
  }

  private func requestMotionPermission() async throws -> String {
    let status = CMMotionActivityManager.authorizationStatus()
    if status == .notDetermined {
      return try await awaitCallback { completion in
        self.motionResult = completion
        let manager = CMMotionActivityManager()
        self.motionManager = manager
        manager.startActivityUpdates(to: .main) { _ in
          manager.stopActivityUpdates()
          let updatedStatus = CMMotionActivityManager.authorizationStatus()
          let result = self.motionResult
          self.motionResult = nil
          self.motionManager = nil
          result?(self.mapMotionStatus(updatedStatus))
        }
      }
    }
    return mapMotionStatus(status)
  }

  // MARK: - CLLocationManagerDelegate

  public func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
    guard let locationResult = locationResult else { return }
    locationResult(mapLocationStatus(status))
    self.locationResult = nil
    self.locationManager = nil
  }

  public func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
    if #available(iOS 14.0, *) {
      let status = manager.authorizationStatus
      guard let locationResult = locationResult else { return }
      locationResult(mapLocationStatus(status))
      self.locationResult = nil
      self.locationManager = nil
    }
  }

  // MARK: - CBCentralManagerDelegate

  public func centralManagerDidUpdateState(_ central: CBCentralManager) {
    guard let bluetoothResult = bluetoothResult else { return }
    if #available(iOS 13.0, *) {
      bluetoothResult(mapBluetoothStatus(CBManager.authorization))
    } else {
      switch central.state {
      case .poweredOn:
        bluetoothResult("GRANTED")
      case .unauthorized:
        bluetoothResult("DENIED")
      case .unsupported, .poweredOff, .resetting, .unknown:
        bluetoothResult("RESTRICTED")
      @unknown default:
        bluetoothResult("NOT_DETERMINED")
      }
    }
    self.bluetoothResult = nil
    self.bluetoothManager = nil
  }

  // MARK: - Status Mapping Functions

  private func mapCameraStatus(_ status: AVAuthorizationStatus) -> String {
    switch status {
    case .authorized: return "GRANTED"
    case .denied: return "DENIED"
    case .restricted: return "RESTRICTED"
    case .notDetermined: return "NOT_DETERMINED"
    @unknown default: return "NOT_DETERMINED"
    }
  }

  private func mapPhotosStatus(_ status: PHAuthorizationStatus) -> String {
    switch status {
    case .authorized: return "GRANTED"
    case .limited: return "LIMITED"
    case .denied: return "DENIED"
    case .restricted: return "RESTRICTED"
    case .notDetermined: return "NOT_DETERMINED"
    @unknown default: return "NOT_DETERMINED"
    }
  }

  private func mapLocationStatus(_ status: CLAuthorizationStatus) -> String {
    switch status {
    case .authorizedAlways, .authorizedWhenInUse: return "GRANTED"
    case .denied: return "DENIED"
    case .restricted: return "RESTRICTED"
    case .notDetermined: return "NOT_DETERMINED"
    @unknown default: return "NOT_DETERMINED"
    }
  }

  private func mapContactsStatus(_ status: CNAuthorizationStatus) -> String {
    switch status {
    case .authorized: return "GRANTED"
    case .denied: return "DENIED"
    case .restricted: return "RESTRICTED"
    case .notDetermined: return "NOT_DETERMINED"
    @unknown default: return "NOT_DETERMINED"
    }
  }

  private func mapBluetoothStatus(_ status: CBManagerAuthorization) -> String {
    switch status {
    case .allowedAlways: return "GRANTED"
    case .denied: return "DENIED"
    case .restricted: return "RESTRICTED"
    case .notDetermined: return "NOT_DETERMINED"
    @unknown default: return "NOT_DETERMINED"
    }
  }

  private func mapMicrophoneStatus(_ status: AVAudioSession.RecordPermission) -> String {
    switch status {
    case .granted: return "GRANTED"
    case .denied: return "DENIED"
    case .undetermined: return "NOT_DETERMINED"
    @unknown default: return "NOT_DETERMINED"
    }
  }

  private func mapNotificationStatus(_ status: UNAuthorizationStatus) -> String {
    switch status {
    case .authorized: return "GRANTED"
    case .denied: return "DENIED"
    case .provisional: return "LIMITED"
    case .ephemeral: return "LIMITED"
    case .notDetermined: return "NOT_DETERMINED"
    @unknown default: return "NOT_DETERMINED"
    }
  }

  private func mapCalendarStatus(_ status: EKAuthorizationStatus) -> String {
    switch status {
    case .authorized: return "GRANTED"
    case .denied: return "DENIED"
    case .restricted: return "RESTRICTED"
    case .notDetermined: return "NOT_DETERMINED"
    @unknown default: return "NOT_DETERMINED"
    }
  }

  private func mapMotionStatus(_ status: CMAuthorizationStatus) -> String {
    switch status {
    case .authorized: return "GRANTED"
    case .denied: return "DENIED"
    case .restricted: return "RESTRICTED"
    case .notDetermined: return "NOT_DETERMINED"
    @unknown default: return "NOT_DETERMINED"
    }
  }

  private func mapSpeechStatus(_ status: SFSpeechRecognizerAuthorizationStatus) -> String {
    switch status {
    case .authorized: return "GRANTED"
    case .denied: return "DENIED"
    case .restricted: return "RESTRICTED"
    case .notDetermined: return "NOT_DETERMINED"
    @unknown default: return "NOT_DETERMINED"
    }
  }

  private func mapMusicStatus(_ status: MPMediaLibraryAuthorizationStatus) -> String {
    switch status {
    case .authorized: return "GRANTED"
    case .denied: return "DENIED"
    case .restricted: return "RESTRICTED"
    case .notDetermined: return "NOT_DETERMINED"
    @unknown default: return "NOT_DETERMINED"
    }
  }

  private func mapHealthStatus(_ status: HKAuthorizationStatus) -> String {
    switch status {
    case .sharingAuthorized: return "GRANTED"
    case .sharingDenied: return "DENIED"
    case .notDetermined: return "NOT_DETERMINED"
    @unknown default: return "NOT_DETERMINED"
    }
  }
}

// MARK: - Helper Classes

class GetStorage {
  private let userDefaults = UserDefaults.standard
  private let prefix = "permission_master_"

  func write(_ key: String, value: Any) throws {
    userDefaults.set(value, forKey: prefix + key)
  }

  func read(_ key: String) -> Any? {
    return userDefaults.object(forKey: prefix + key)
  }

  func contains(_ key: String) -> Bool {
    return userDefaults.object(forKey: prefix + key) != nil
  }

  func remove(_ key: String) {
    userDefaults.removeObject(forKey: prefix + key)
  }

  func clear() {
    let keys = userDefaults.dictionaryRepresentation().keys.filter { $0.hasPrefix(prefix) }
    for key in keys {
      userDefaults.removeObject(forKey: key)
    }
  }
}

class PermissionHelper {
  static let shared = PermissionHelper()
  private let userDefaults = UserDefaults.standard
  private let prefix = "permission_master_"
  private let maxRequestCount = 2

  private init() {}

  func canRequestPermission(for permission: String) -> Bool {
    let key = prefix + "request_count_" + permission
    return userDefaults.integer(forKey: key) < maxRequestCount
  }

  func incrementRequestCount(for permission: String) {
    let key = prefix + "request_count_" + permission
    let currentCount = userDefaults.integer(forKey: key)
    userDefaults.set(currentCount + 1, forKey: key)
    userDefaults.set(Date().timeIntervalSince1970 * 1000, forKey: prefix + "last_request_time_" + permission)
  }

  func getRequestCount(for permission: String) -> Int {
    let key = prefix + "request_count_" + permission
    return userDefaults.integer(forKey: key)
  }

  func resetRequestCount(for permission: String) {
    userDefaults.removeObject(forKey: prefix + "request_count_" + permission)
    userDefaults.removeObject(forKey: prefix + "last_request_time_" + permission)
  }
}
