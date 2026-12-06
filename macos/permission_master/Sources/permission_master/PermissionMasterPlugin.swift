import Cocoa
import FlutterMacOS
import Photos
import CoreLocation
import Contacts
import CoreBluetooth
import UserNotifications
import AVFoundation
import EventKit
import Speech

/// Native host implementation of `PermissionMasterPluginApi` for macOS.
public class PermissionMasterPlugin: NSObject, PermissionMasterPluginApi, CLLocationManagerDelegate {
    private let locationManager = CLLocationManager()
    private let contactStore = CNContactStore()
    private var centralManager: CBCentralManager?
    private var eventStore: EKEventStore?
    private let storage = GetStorage()

    // Pending continuations for async permission requests
    private var locationResult: ((String) -> Void)?
    private var bluetoothResult: ((String) -> Void)?

    public static func register(with registrar: FlutterPluginRegistrar) {
        let instance = PermissionMasterPlugin()
        PermissionMasterPluginApiSetup.setUp(binaryMessenger: registrar.messenger, api: instance)
    }

    override init() {
        super.init()
        locationManager.delegate = self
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
        return "macOS " + ProcessInfo.processInfo.operatingSystemVersionString
    }

    public func requestCameraPermission() async throws -> String {
        return try await requestCameraPermissionMac()
    }

    public func requestLocationPermission() async throws -> String {
        return try await requestLocationPermissionMac()
    }

    public func requestStoragePermission() async throws -> String {
        return try await requestPhotoLibraryPermissionMac()
    }

    public func requestBluetoothPermission() async throws -> String {
        return try await requestBluetoothPermissionMac()
    }

    public func requestContactsPermission() async throws -> String {
        return try await requestContactsPermissionMac()
    }

    public func requestNotificationPermission() async throws -> String {
        return try await requestNotificationPermissionMac()
    }

    public func requestMicrophonePermission() async throws -> String {
        return try await requestMicrophonePermissionMac()
    }

    public func requestCalendarPermission() async throws -> String {
        return try await requestCalendarPermissionMac()
    }

    public func requestSmsPermission() async throws -> String { return "NOT_SUPPORTED" }
    public func requestWifiPermission() async throws -> String { return "NOT_SUPPORTED" }
    public func requestSensorsPermission() async throws -> String { return "NOT_SUPPORTED" }
    public func requestPhonePermission() async throws -> String { return "NOT_SUPPORTED" }
    public func requestActivityRecognitionPermission() async throws -> String { return "NOT_SUPPORTED" }
    public func requestNearbyDevicesPermission() async throws -> String { return "NOT_SUPPORTED" }
    public func requestHealthPermission() async throws -> String { return "NOT_SUPPORTED" }
    public func requestMusicLibraryPermission() async throws -> String { return "NOT_SUPPORTED" }
    public func requestManageExternalStorage() throws -> String { return "NOT_SUPPORTED" }

    public func requestAlarmPermission() throws -> String {
        // macOS doesn't have a direct alarm permission
        return "GRANTED"
    }

    public func requestRemindersPermission() async throws -> String {
        return try await requestRemindersPermissionMac()
    }

    public func requestSpeechRecognitionPermission() async throws -> String {
        return try await requestSpeechRecognitionPermissionMac()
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
                status = try await requestPhotoLibraryPermissionMac()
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
            default:
                status = "NOT_SUPPORTED"
            }
            result[permission] = status
        }
        return result
    }

    // MARK: - Status Checks

    public func checkPermissionStatus(permission: String) async throws -> String {
        switch permission {
        case "camera":
            return getCameraPermissionStatus()
        case "location", "fine_location", "coarse_location":
            return getLocationPermissionStatus()
        case "storage", "photos", "photo_library":
            return getPhotoLibraryPermissionStatus()
        case "bluetooth":
            return getBluetoothPermissionStatus()
        case "contacts":
            return getContactsPermissionStatus()
        case "notification", "notifications":
            return await getNotificationPermissionStatus()
        case "microphone":
            return getMicrophonePermissionStatus()
        case "calendar":
            return getCalendarPermissionStatus()
        case "reminders":
            return getRemindersPermissionStatus()
        case "speech":
            return getSpeechRecognitionPermissionStatus()
        default:
            return "NOT_SUPPORTED"
        }
    }

    public func checkMultiplePermissions(permissions: [String]) async throws -> [String: String] {
        var statusMap: [String: String] = [:]
        for permission in permissions {
            statusMap[permission] = try await checkPermissionStatus(permission: permission)
        }
        return statusMap
    }

    // MARK: - Camera Permission

    public func requestCameraPermissionMac() async throws -> String {
        let status = AVCaptureDevice.authorizationStatus(for: .video)

        switch status {
        case .authorized:
            return "GRANTED"
        case .notDetermined:
            return try await awaitCallback { completion in
                AVCaptureDevice.requestAccess(for: .video) { granted in
                    DispatchQueue.main.async {
                        completion(granted ? "GRANTED" : "DENIED")
                    }
                }
            }
        case .denied, .restricted:
            return "OPEN_SETTINGS"
        @unknown default:
            return "DENIED"
        }
    }

    private func getCameraPermissionStatus() -> String {
        let status = AVCaptureDevice.authorizationStatus(for: .video)

        switch status {
        case .authorized: return "GRANTED"
        case .notDetermined: return "NOT_DETERMINED"
        case .denied: return "DENIED"
        case .restricted: return "RESTRICTED"
        @unknown default: return "DENIED"
        }
    }

    public func checkCameraPermissionMac() async throws -> String {
        return getCameraPermissionStatus()
    }

    // MARK: - Microphone Permission

    public func requestMicrophonePermissionMac() async throws -> String {
        let status = AVCaptureDevice.authorizationStatus(for: .audio)

        switch status {
        case .authorized:
            return "GRANTED"
        case .notDetermined:
            return try await awaitCallback { completion in
                AVCaptureDevice.requestAccess(for: .audio) { granted in
                    DispatchQueue.main.async {
                        completion(granted ? "GRANTED" : "DENIED")
                    }
                }
            }
        case .denied, .restricted:
            return "OPEN_SETTINGS"
        @unknown default:
            return "DENIED"
        }
    }

    private func getMicrophonePermissionStatus() -> String {
        let status = AVCaptureDevice.authorizationStatus(for: .audio)

        switch status {
        case .authorized: return "GRANTED"
        case .notDetermined: return "NOT_DETERMINED"
        case .denied: return "DENIED"
        case .restricted: return "RESTRICTED"
        @unknown default: return "DENIED"
        }
    }

    public func checkMicrophonePermissionMac() async throws -> String {
        return getMicrophonePermissionStatus()
    }

    // MARK: - Location Permission

    public func requestLocationPermissionMac() async throws -> String {
        let status: CLAuthorizationStatus
        if #available(macOS 11.0, *) {
            status = locationManager.authorizationStatus
        } else {
            status = CLLocationManager.authorizationStatus()
        }

        switch status {
        case .authorizedAlways, .authorizedWhenInUse:
            return "GRANTED"
        case .notDetermined:
            return try await awaitCallback { completion in
                self.locationResult = completion
                self.locationManager.requestWhenInUseAuthorization()
            }
        case .denied, .restricted:
            return "OPEN_SETTINGS"
        @unknown default:
            return "DENIED"
        }
    }

    private func getLocationPermissionStatus() -> String {
        let status: CLAuthorizationStatus
        if #available(macOS 11.0, *) {
            status = locationManager.authorizationStatus
        } else {
            status = CLLocationManager.authorizationStatus()
        }

        switch status {
        case .authorizedAlways, .authorizedWhenInUse: return "GRANTED"
        case .notDetermined: return "NOT_DETERMINED"
        case .denied: return "DENIED"
        case .restricted: return "RESTRICTED"
        @unknown default: return "DENIED"
        }
    }

    public func checkLocationPermissionMac() async throws -> String {
        return getLocationPermissionStatus()
    }

    // MARK: - CLLocationManagerDelegate

    public func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
        guard let locationResult = locationResult else { return }
        switch status {
        case .authorizedAlways, .authorizedWhenInUse:
            locationResult("GRANTED")
        case .denied, .restricted:
            locationResult("DENIED")
        default:
            return // Wait for a final authorization change
        }
        self.locationResult = nil
    }

    // MARK: - Photo Library Permission

    public func requestPhotoLibraryPermissionMac() async throws -> String {
        let status = PHPhotoLibrary.authorizationStatus()

        switch status {
        case .authorized, .limited:
            return "GRANTED"
        case .notDetermined:
            return try await awaitCallback { completion in
                PHPhotoLibrary.requestAuthorization { newStatus in
                    DispatchQueue.main.async {
                        completion(newStatus == .authorized || newStatus == .limited ? "GRANTED" : "DENIED")
                    }
                }
            }
        case .denied, .restricted:
            return "OPEN_SETTINGS"
        @unknown default:
            return "DENIED"
        }
    }

    private func getPhotoLibraryPermissionStatus() -> String {
        let status = PHPhotoLibrary.authorizationStatus()

        switch status {
        case .authorized, .limited: return "GRANTED"
        case .notDetermined: return "NOT_DETERMINED"
        case .denied: return "DENIED"
        case .restricted: return "RESTRICTED"
        @unknown default: return "DENIED"
        }
    }

    public func checkPhotoLibraryPermissionMac() async throws -> String {
        return getPhotoLibraryPermissionStatus()
    }

    // MARK: - Bluetooth Permission

    public func requestBluetoothPermissionMac() async throws -> String {
        if #available(macOS 10.15, *) {
            if centralManager == nil {
                centralManager = CBCentralManager(delegate: self, queue: nil)
            }

            let status = centralManager?.authorization ?? .notDetermined

            switch status {
            case .allowedAlways:
                return "GRANTED"
            case .denied, .restricted:
                return "OPEN_SETTINGS"
            case .notDetermined:
                return try await awaitCallback { completion in
                    self.bluetoothResult = completion
                    // Bluetooth permission is requested automatically when
                    // CBCentralManager is initialized.
                }
            @unknown default:
                return "DENIED"
            }
        }
        return "GRANTED" // Older versions don't require explicit permission
    }

    private func getBluetoothPermissionStatus() -> String {
        if #available(macOS 10.15, *) {
            if centralManager == nil {
                centralManager = CBCentralManager(delegate: self, queue: nil)
            }

            let status = centralManager?.authorization ?? .notDetermined

            switch status {
            case .allowedAlways: return "GRANTED"
            case .denied: return "DENIED"
            case .restricted: return "RESTRICTED"
            case .notDetermined: return "NOT_DETERMINED"
            @unknown default: return "DENIED"
            }
        }
        return "GRANTED" // Older versions don't require explicit permission
    }

    public func checkBluetoothPermissionMac() async throws -> String {
        return getBluetoothPermissionStatus()
    }

    // MARK: - Contacts Permission

    public func requestContactsPermissionMac() async throws -> String {
        let status = CNContactStore.authorizationStatus(for: .contacts)

        switch status {
        case .authorized:
            return "GRANTED"
        case .notDetermined:
            return try await awaitCallback { completion in
                self.contactStore.requestAccess(for: .contacts) { granted, _ in
                    DispatchQueue.main.async {
                        completion(granted ? "GRANTED" : "DENIED")
                    }
                }
            }
        case .denied, .restricted:
            return "OPEN_SETTINGS"
        @unknown default:
            return "DENIED"
        }
    }

    private func getContactsPermissionStatus() -> String {
        let status = CNContactStore.authorizationStatus(for: .contacts)

        switch status {
        case .authorized: return "GRANTED"
        case .notDetermined: return "NOT_DETERMINED"
        case .denied: return "DENIED"
        case .restricted: return "RESTRICTED"
        @unknown default: return "DENIED"
        }
    }

    public func checkContactsPermissionMac() async throws -> String {
        return getContactsPermissionStatus()
    }

    // MARK: - Notification Permission

    public func requestNotificationPermissionMac() async throws -> String {
        let center = UNUserNotificationCenter.current()

        let granted: Bool = try await awaitCallback { completion in
            center.getNotificationSettings { settings in
                DispatchQueue.main.async {
                    switch settings.authorizationStatus {
                    case .authorized, .provisional:
                        completion(true)
                    case .notDetermined:
                        center.requestAuthorization(options: [.alert, .badge, .sound]) { granted, _ in
                            DispatchQueue.main.async {
                                completion(granted)
                            }
                        }
                    case .denied:
                        completion(false)
                    @unknown default:
                        completion(false)
                    }
                }
            }
        }

        if granted {
            return "GRANTED"
        }

        let status = await getNotificationAuthorizationStatus()
        return status == .denied ? "OPEN_SETTINGS" : "DENIED"
    }

    private func getNotificationAuthorizationStatus() async -> UNAuthorizationStatus {
        return await withCheckedContinuation { continuation in
            UNUserNotificationCenter.current().getNotificationSettings { settings in
                DispatchQueue.main.async {
                    continuation.resume(returning: settings.authorizationStatus)
                }
            }
        }
    }

    private func getNotificationPermissionStatus() async -> String {
        let status = await getNotificationAuthorizationStatus()
        switch status {
        case .authorized, .provisional: return "GRANTED"
        case .denied: return "DENIED"
        case .notDetermined: return "NOT_DETERMINED"
        @unknown default: return "DENIED"
        }
    }

    public func checkNotificationPermissionMac() async throws -> String {
        return await getNotificationPermissionStatus()
    }

    // MARK: - Calendar Permission

    public func requestCalendarPermissionMac() async throws -> String {
        if eventStore == nil {
            eventStore = EKEventStore()
        }

        let status = EKEventStore.authorizationStatus(for: .event)

        if #available(macOS 14.0, *) {
            switch status {
            case .fullAccess, .writeOnly, .authorized:
                return "GRANTED"
            case .notDetermined:
                return try await awaitCallback { completion in
                    self.eventStore?.requestFullAccessToEvents { granted, _ in
                        DispatchQueue.main.async {
                            completion(granted ? "GRANTED" : "DENIED")
                        }
                    }
                }
            case .denied, .restricted:
                return "DENIED"
            @unknown default:
                return "DENIED"
            }
        }

        switch status {
        case .authorized:
            return "GRANTED"
        case .notDetermined:
            return try await awaitCallback { completion in
                self.eventStore?.requestAccess(to: .event) { granted, _ in
                    DispatchQueue.main.async {
                        completion(granted ? "GRANTED" : "DENIED")
                    }
                }
            }
        case .denied, .restricted:
            return "DENIED"
        @unknown default:
            return "DENIED"
        }
    }

    private func getCalendarPermissionStatus() -> String {
        let status = EKEventStore.authorizationStatus(for: .event)

        if #available(macOS 14.0, *) {
            switch status {
            case .fullAccess, .writeOnly, .authorized: return "GRANTED"
            case .notDetermined: return "NOT_DETERMINED"
            case .denied: return "DENIED"
            case .restricted: return "RESTRICTED"
            @unknown default: return "DENIED"
            }
        }

        switch status {
        case .authorized: return "GRANTED"
        case .notDetermined: return "NOT_DETERMINED"
        case .denied: return "DENIED"
        case .restricted: return "RESTRICTED"
        @unknown default: return "DENIED"
        }
    }

    public func checkCalendarPermissionMac() async throws -> String {
        return getCalendarPermissionStatus()
    }

    // MARK: - Reminders Permission

    public func requestRemindersPermissionMac() async throws -> String {
        if eventStore == nil {
            eventStore = EKEventStore()
        }

        let status = EKEventStore.authorizationStatus(for: .reminder)

        if #available(macOS 14.0, *) {
            switch status {
            case .fullAccess, .writeOnly, .authorized:
                return "GRANTED"
            case .notDetermined:
                return try await awaitCallback { completion in
                    self.eventStore?.requestFullAccessToReminders { granted, _ in
                        DispatchQueue.main.async {
                            completion(granted ? "GRANTED" : "DENIED")
                        }
                    }
                }
            case .denied, .restricted:
                return "DENIED"
            @unknown default:
                return "DENIED"
            }
        }

        switch status {
        case .authorized:
            return "GRANTED"
        case .notDetermined:
            return try await awaitCallback { completion in
                self.eventStore?.requestAccess(to: .reminder) { granted, _ in
                    DispatchQueue.main.async {
                        completion(granted ? "GRANTED" : "DENIED")
                    }
                }
            }
        case .denied, .restricted:
            return "DENIED"
        @unknown default:
            return "DENIED"
        }
    }

    private func getRemindersPermissionStatus() -> String {
        let status = EKEventStore.authorizationStatus(for: .reminder)

        if #available(macOS 14.0, *) {
            switch status {
            case .fullAccess, .writeOnly, .authorized: return "GRANTED"
            case .notDetermined: return "NOT_DETERMINED"
            case .denied: return "DENIED"
            case .restricted: return "RESTRICTED"
            @unknown default: return "DENIED"
            }
        }

        switch status {
        case .authorized: return "GRANTED"
        case .notDetermined: return "NOT_DETERMINED"
        case .denied: return "DENIED"
        case .restricted: return "RESTRICTED"
        @unknown default: return "DENIED"
        }
    }

    public func checkRemindersPermissionMac() async throws -> String {
        return getRemindersPermissionStatus()
    }

    // MARK: - Speech Recognition Permission

    public func requestSpeechRecognitionPermissionMac() async throws -> String {
        let status = SFSpeechRecognizer.authorizationStatus()

        switch status {
        case .authorized:
            return "GRANTED"
        case .notDetermined:
            return try await awaitCallback { completion in
                SFSpeechRecognizer.requestAuthorization { newStatus in
                    DispatchQueue.main.async {
                        completion(newStatus == .authorized ? "GRANTED" : "DENIED")
                    }
                }
            }
        case .denied, .restricted:
            return "OPEN_SETTINGS"
        @unknown default:
            return "DENIED"
        }
    }

    private func getSpeechRecognitionPermissionStatus() -> String {
        let status = SFSpeechRecognizer.authorizationStatus()

        switch status {
        case .authorized: return "GRANTED"
        case .notDetermined: return "NOT_DETERMINED"
        case .denied: return "DENIED"
        case .restricted: return "RESTRICTED"
        @unknown default: return "DENIED"
        }
    }

    public func checkSpeechRecognitionPermissionMac() async throws -> String {
        return getSpeechRecognitionPermissionStatus()
    }

    // MARK: - Settings Methods

    public func openAppSettings() async throws -> Bool {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy") {
            NSWorkspace.shared.open(url)
            return true
        }
        return false
    }

    public func openAppSettingsMac() async throws {
        _ = try await openAppSettings()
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

    // MARK: - Windows Methods (Not implemented on macOS)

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

    // MARK: - Linux Methods (Not implemented on macOS)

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

    // MARK: - Android Specific Methods (Not implemented on macOS)

    public func openHealthConnectPlayStore() throws -> Bool { return false }
    public func canScheduleExactAlarms() throws -> Bool { return true }
    public func checkAlarmPermissionAfterSettings() throws -> Bool { return true }
    public func getAndroidVersion() throws -> Int64 { return 0 }
    public func hasModernStorageAccess() throws -> Bool { return true }
    public func clearPermissionCounts() throws -> Bool { return true }
}

// MARK: - CBCentralManagerDelegate

extension PermissionMasterPlugin: CBCentralManagerDelegate {
    public func centralManagerDidUpdateState(_ central: CBCentralManager) {
        guard let bluetoothResult = bluetoothResult else { return }
        if #available(macOS 10.15, *) {
            switch central.authorization {
            case .allowedAlways:
                bluetoothResult("GRANTED")
            case .denied, .restricted:
                bluetoothResult("DENIED")
            case .notDetermined:
                return // Wait for authorization change
            @unknown default:
                bluetoothResult("DENIED")
            }
        } else {
            bluetoothResult("GRANTED")
        }
        self.bluetoothResult = nil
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
