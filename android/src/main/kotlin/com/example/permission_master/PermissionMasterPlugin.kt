package com.example.permission_master

import android.Manifest
import android.app.Activity
import android.app.AlarmManager
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.Settings
import android.util.Log
import androidx.core.app.ActivityCompat
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import kotlin.coroutines.resume
import kotlinx.coroutines.suspendCancellableCoroutine

/** Native host implementation of [PermissionMasterPluginApi]. */
class PermissionMasterPlugin :
    FlutterPlugin,
    PermissionMasterPluginApi,
    ActivityAware {
    private var activity: Activity? = null
    private val requestCallbacks = mutableMapOf<Int, (Boolean) -> Unit>()
    private lateinit var storage: GetStorage
    private lateinit var permissionHelper: PermissionHelper

    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        PermissionMasterPluginApi.setUp(flutterPluginBinding.binaryMessenger, this)
        storage = GetStorage(flutterPluginBinding.applicationContext)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        PermissionMasterPluginApi.setUp(binding.binaryMessenger, null)
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
        permissionHelper = PermissionHelper(activity!!)
        registerPermissionResultListener(binding)
    }

    private fun registerPermissionResultListener(binding: ActivityPluginBinding) {
        binding.addRequestPermissionsResultListener { requestCode, permissions, grantResults ->
            val isOurs = requestCallbacks.containsKey(requestCode)
            handlePermissionResult(requestCode, permissions, grantResults)
            isOurs
        }
    }

    override fun onDetachedFromActivity() {
        activity = null
        val callbacks = requestCallbacks.values.toList()
        requestCallbacks.clear()
        callbacks.forEach { it(false) }
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
        permissionHelper = PermissionHelper(activity!!)
        registerPermissionResultListener(binding)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activity = null
    }

    // ========== Permission Request Methods ==========

    override fun getPlatformVersion(): String = "Android ${Build.VERSION.RELEASE}"

    override suspend fun requestCameraPermission(): String {
        return requestSinglePermission(Manifest.permission.CAMERA)
    }

    override suspend fun requestLocationPermission(): String {
        val permissions = PermissionVersionManager.getLocationPermissions()
        val granted = locationStatus()
        if (granted == "GRANTED") return granted
        // Android 12+ requires fine and coarse to be sent together, even when coarse is already granted.
        return when (val result = requestPermissionGroup(permissions)) {
            "ERROR", "NOT_SUPPORTED" -> result
            else -> locationStatus()
        }
    }

    override suspend fun requestStoragePermission(): String {
        val permissions = PermissionVersionManager.getStoragePermissions()
        Log.d(
            "PermissionMaster",
            "Requesting storage permissions for Android ${Build.VERSION.SDK_INT}: ${permissions.joinToString()}",
        )
        val requested = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            permissions + Manifest.permission.READ_MEDIA_VISUAL_USER_SELECTED
        } else {
            permissions
        }
        return when (val result = requestPermissionGroup(requested)) {
            "ERROR", "NOT_SUPPORTED" -> result
            else -> storageStatus()
        }
    }

    override suspend fun requestBluetoothPermission(): String {
        val permissions = PermissionVersionManager.getBluetoothPermissions()
        return requestPermissionGroup(permissions)
    }

    override suspend fun requestSensorsPermission(): String {
        Log.d("PermissionMaster", "Requesting BODY_SENSORS permission on Android ${Build.VERSION.SDK_INT}")

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.KITKAT_WATCH) {
            if (permissionHelper.isPermissionGranted(Manifest.permission.BODY_SENSORS)) {
                Log.d("PermissionMaster", "BODY_SENSORS already granted")
                savePermissionStatus(Manifest.permission.BODY_SENSORS, true)
                return "GRANTED"
            }

            val packageManager = activity?.packageManager
            val hasHeartRateFeature = packageManager?.hasSystemFeature(PackageManager.FEATURE_SENSOR_HEART_RATE) ?: false
            val hasStepCounterFeature = packageManager?.hasSystemFeature(PackageManager.FEATURE_SENSOR_STEP_COUNTER) ?: false

            Log.d("PermissionMaster", "Device features - HeartRate: $hasHeartRateFeature, StepCounter: $hasStepCounterFeature")

            if (!hasHeartRateFeature && !hasStepCounterFeature) {
                Log.w("PermissionMaster", "Device doesn't support body sensors, skipping permission")
                savePermissionStatus(Manifest.permission.BODY_SENSORS, true)
                return "GRANTED"
            }

            val requestCount = permissionHelper.getRequestCount(Manifest.permission.BODY_SENSORS)

            // This permission is automatically denied by the system on most
            // devices, so only try once and then accept the system decision.
            if (requestCount >= 1) {
                Log.w("PermissionMaster", "BODY_SENSORS already attempted, system restrictions may apply")
                savePermissionStatus(Manifest.permission.BODY_SENSORS, false)
                return "DENIED"
            }

            Log.d("PermissionMaster", "Attempting BODY_SENSORS permission request")
            return requestSinglePermission(Manifest.permission.BODY_SENSORS)
        } else {
            Log.d("PermissionMaster", "BODY_SENSORS not needed for Android ${Build.VERSION.SDK_INT}")
            savePermissionStatus(Manifest.permission.BODY_SENSORS, true)
            return "GRANTED"
        }
    }

    override suspend fun requestWifiPermission(): String {
        return requestSinglePermission(Manifest.permission.ACCESS_WIFI_STATE)
    }

    override suspend fun requestContactsPermission(): String {
        return requestSinglePermission(Manifest.permission.READ_CONTACTS)
    }

    override suspend fun requestSmsPermission(): String {
        return requestSinglePermission(Manifest.permission.SEND_SMS)
    }

    override suspend fun requestNotificationPermission(): String {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            return requestSinglePermission(Manifest.permission.POST_NOTIFICATIONS)
        }
        return "GRANTED"
    }

    override fun requestAlarmPermission(): String {
        Log.d("PermissionMaster", "Request Alarm Permission called")
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            if (canScheduleExactAlarms()) {
                Log.d("PermissionMaster", "Alarm permission already granted")
                savePermissionStatus(Manifest.permission.SCHEDULE_EXACT_ALARM, true)
                return "GRANTED"
            }
            Log.d("PermissionMaster", "Need to request alarm permission")
            val currentActivity = activity ?: return "ERROR"
            try {
                val intent = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
                    data = Uri.parse("package:${currentActivity.packageName}")
                }
                currentActivity.startActivity(intent)
                return "OPEN_SETTINGS"
            } catch (e: Exception) {
                Log.e("PermissionMaster", "Error opening alarm settings: ${e.message}", e)
                return "ERROR"
            }
        }
        Log.d("PermissionMaster", "Alarm permission not needed for this Android version")
        savePermissionStatus(Manifest.permission.SCHEDULE_EXACT_ALARM, true)
        return "GRANTED"
    }

    override suspend fun requestMicrophonePermission(): String {
        return requestSinglePermission(Manifest.permission.RECORD_AUDIO)
    }

    override suspend fun requestCalendarPermission(): String {
        return requestSinglePermission(Manifest.permission.READ_CALENDAR)
    }

    override suspend fun requestPhonePermission(): String {
        return requestSinglePermission(Manifest.permission.READ_PHONE_STATE)
    }

    override suspend fun requestActivityRecognitionPermission(): String {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            return requestSinglePermission(Manifest.permission.ACTIVITY_RECOGNITION)
        }
        return "GRANTED"
    }

    override suspend fun requestNearbyDevicesPermission(): String {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            return requestSinglePermission(Manifest.permission.NEARBY_WIFI_DEVICES)
        }
        return "GRANTED"
    }

    override suspend fun requestHealthPermission(): String {
        val currentActivity = activity ?: return "ERROR"
        val intent = healthSettingsIntent() ?: return "NOT_SUPPORTED"
        return try {
            currentActivity.startActivity(intent)
            "OPEN_SETTINGS"
        } catch (e: ActivityNotFoundException) {
            healthSettingsUnavailable()
        } catch (e: SecurityException) {
            Log.w("PermissionMaster", "Cannot open Health Connect settings", e)
            "ERROR"
        }
    }

    private fun healthSettingsIntent(): Intent? = when {
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE ->
            Intent("android.health.connect.action.HEALTH_HOME_SETTINGS")
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.P ->
            Intent("androidx.health.ACTION_HEALTH_CONNECT_SETTINGS")
                .setPackage("com.google.android.apps.healthdata")
        else -> null
    }

    private fun healthSettingsUnavailable(): String =
        if (Build.VERSION.SDK_INT in Build.VERSION_CODES.P until Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            "REQUIRES_HEALTH_CONNECT_APP"
        } else {
            "NOT_SUPPORTED"
        }

    override suspend fun requestRemindersPermission(): String = "NOT_SUPPORTED"

    override suspend fun requestSpeechRecognitionPermission(): String = "NOT_SUPPORTED"

    override suspend fun requestMusicLibraryPermission(): String = "NOT_SUPPORTED"

    override fun requestManageExternalStorage(): String {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val currentActivity = activity ?: return "ERROR"
            if (Environment.isExternalStorageManager()) {
                return "GRANTED"
            }
            try {
                val intent = Intent(Settings.ACTION_MANAGE_ALL_FILES_ACCESS_PERMISSION).apply {
                    data = Uri.parse("package:${currentActivity.packageName}")
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                currentActivity.startActivity(intent)
                return "OPEN_SETTINGS"
            } catch (e: Exception) {
                Log.e("PermissionMaster", "Error opening manage storage settings: ${e.message}", e)
                return "ERROR"
            }
        }
        return "GRANTED"
    }

    override suspend fun requestDynamicPermissions(permissions: List<String>): Map<String, String> =
        permissions.associateWith { permission ->
            when (permission) {
                Manifest.permission.ACCESS_FINE_LOCATION -> requestLocationPermission()
                Manifest.permission.READ_EXTERNAL_STORAGE -> requestStoragePermission()
                Manifest.permission.SCHEDULE_EXACT_ALARM -> requestAlarmPermission()
                Manifest.permission.MANAGE_EXTERNAL_STORAGE -> requestManageExternalStorage()
                else -> requestSinglePermission(permission)
            }
        }

    // Status checks never request permissions or write to disk.
    override suspend fun checkPermissionStatus(permission: String): String {
        val currentActivity = activity ?: return "ERROR"
        return when (permission) {
            Manifest.permission.ACCESS_FINE_LOCATION -> locationStatus()
            Manifest.permission.READ_EXTERNAL_STORAGE -> storageStatus()
            Manifest.permission.SCHEDULE_EXACT_ALARM -> if (canScheduleExactAlarms()) "GRANTED" else "DENIED"
            Manifest.permission.POST_NOTIFICATIONS -> if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
                "GRANTED"
            } else {
                runtimePermissionStatus(permission)
            }
            Manifest.permission.BLUETOOTH -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                groupStatus(PermissionVersionManager.getBluetoothPermissions())
            } else {
                runtimePermissionStatus(permission)
            }
            "android.permission.HEALTH_CONNECT" -> {
                val intent = healthSettingsIntent()
                if (intent != null && intent.resolveActivity(currentActivity.packageManager) != null) {
                    "OPEN_SETTINGS"
                } else {
                    healthSettingsUnavailable()
                }
            }
            else -> runtimePermissionStatus(permission)
        }
    }

    private fun runtimePermissionStatus(permission: String): String = when {
        !PermissionVersionManager.isPermissionSupported(permission).first -> "NOT_SUPPORTED"
        !permissionHelper.isPermissionDeclared(permission) -> "NOT_SUPPORTED"
        else -> permissionHelper.getPermissionStatus(permission).name
    }

    private fun locationStatus(): String {
        val fine = runtimePermissionStatus(Manifest.permission.ACCESS_FINE_LOCATION)
        if (fine == "GRANTED") return fine
        if (permissionHelper.isPermissionGranted(Manifest.permission.ACCESS_COARSE_LOCATION)) return "LIMITED"
        return if (fine == "NOT_SUPPORTED") runtimePermissionStatus(Manifest.permission.ACCESS_COARSE_LOCATION) else fine
    }

    private fun storageStatus(): String {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            return runtimePermissionStatus(Manifest.permission.READ_EXTERNAL_STORAGE)
        }
        val status = groupStatus(PermissionVersionManager.getStoragePermissions())
        if (status != "GRANTED" && Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE &&
            permissionHelper.isPermissionGranted(Manifest.permission.READ_MEDIA_VISUAL_USER_SELECTED)) return "LIMITED"
        return status
    }

    private fun groupStatus(permissions: Array<String>): String {
        val statuses = permissions.map { runtimePermissionStatus(it) }.filter { it != "NOT_SUPPORTED" }
        if (statuses.isEmpty()) return "NOT_SUPPORTED"
        if (statuses.all { it == "GRANTED" }) return "GRANTED"
        if (statuses.any { it == "GRANTED" }) return "LIMITED"
        return if (statuses.all { it == "PERMANENTLY_DENIED" }) "PERMANENTLY_DENIED" else "DENIED"
    }

    override suspend fun checkMultiplePermissions(permissions: List<String>): Map<String, String> {
        return permissions.associateWith { checkPermissionStatus(it) }
    }

    // ========== Settings Methods ==========

    override suspend fun openAppSettings(): Boolean {
        return try {
            Log.d("PermissionMaster", "Opening app settings requested")
            val success = permissionHelper.openAppSettings()
            if (success) {
                Log.d("PermissionMaster", "App settings opened successfully")
            } else {
                Log.e("PermissionMaster", "Failed to open app settings")
            }
            success
        } catch (e: Exception) {
            Log.e("PermissionMaster", "Error opening app settings: ${e.message}", e)
            false
        }
    }

    override suspend fun openCameraSettings() { openAppSettings() }
    override suspend fun openMicrophoneSettings() { openAppSettings() }
    override suspend fun openLocationSettings() { openAppSettings() }
    override suspend fun openNotificationSettings() {
        val currentActivity = activity ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            try {
                currentActivity.startActivity(Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                    putExtra(Settings.EXTRA_APP_PACKAGE, currentActivity.packageName)
                })
                return
            } catch (e: android.content.ActivityNotFoundException) {
                Log.w("PermissionMaster", "Notification settings unavailable", e)
            }
        }
        openAppSettings()
    }

    override suspend fun openAlarmSettings() {
        requestAlarmPermission()
    }

    // ========== Windows Methods (Not implemented on Android) ==========

    override fun requestCameraPermissionWindows(): String = "NOT_SUPPORTED"
    override fun requestMicrophonePermissionWindows(): String = "NOT_SUPPORTED"
    override fun checkCameraPermissionWindows(): String = "NOT_SUPPORTED"
    override fun checkMicrophonePermissionWindows(): String = "NOT_SUPPORTED"
    override fun checkPermissionStatusWindows(permission: String): String = "NOT_SUPPORTED"
    override suspend fun openAppSettingsWindows() {}
    override suspend fun openCameraSettingsWindows() {}
    override suspend fun openMicrophoneSettingsWindows() {}
    override fun requestLocationPermissionWindows(): String = "NOT_SUPPORTED"
    override fun checkLocationPermissionWindows(): String = "NOT_SUPPORTED"
    override fun requestNotificationPermissionWindows(): String = "NOT_SUPPORTED"
    override fun checkNotificationPermissionWindows(): String = "NOT_SUPPORTED"
    override fun requestRadiosPermissionWindows(): String = "NOT_SUPPORTED"
    override fun checkRadiosPermissionWindows(): String = "NOT_SUPPORTED"
    override fun requestVoiceActivationPermissionWindows(): String = "NOT_SUPPORTED"
    override fun checkVoiceActivationPermissionWindows(): String = "NOT_SUPPORTED"
    override fun requestEmailPermissionWindows(): String = "NOT_SUPPORTED"
    override fun checkEmailPermissionWindows(): String = "NOT_SUPPORTED"
    override suspend fun openLocationSettingsWindows() {}
    override suspend fun openNotificationSettingsWindows() {}
    override suspend fun openRadiosSettingsWindows() {}
    override suspend fun openSpeechSettingsWindows() {}

    // ========== macOS Methods (Not implemented on Android) ==========

    override suspend fun requestCameraPermissionMac(): String = "NOT_SUPPORTED"
    override suspend fun requestMicrophonePermissionMac(): String = "NOT_SUPPORTED"
    override suspend fun requestLocationPermissionMac(): String = "NOT_SUPPORTED"
    override suspend fun requestPhotoLibraryPermissionMac(): String = "NOT_SUPPORTED"
    override suspend fun requestContactsPermissionMac(): String = "NOT_SUPPORTED"
    override suspend fun requestNotificationPermissionMac(): String = "NOT_SUPPORTED"
    override suspend fun requestBluetoothPermissionMac(): String = "NOT_SUPPORTED"
    override suspend fun requestCalendarPermissionMac(): String = "NOT_SUPPORTED"
    override suspend fun requestRemindersPermissionMac(): String = "NOT_SUPPORTED"
    override suspend fun requestSpeechRecognitionPermissionMac(): String = "NOT_SUPPORTED"
    override suspend fun checkCameraPermissionMac(): String = "NOT_SUPPORTED"
    override suspend fun checkMicrophonePermissionMac(): String = "NOT_SUPPORTED"
    override suspend fun checkLocationPermissionMac(): String = "NOT_SUPPORTED"
    override suspend fun checkPhotoLibraryPermissionMac(): String = "NOT_SUPPORTED"
    override suspend fun checkContactsPermissionMac(): String = "NOT_SUPPORTED"
    override suspend fun checkNotificationPermissionMac(): String = "NOT_SUPPORTED"
    override suspend fun checkBluetoothPermissionMac(): String = "NOT_SUPPORTED"
    override suspend fun checkCalendarPermissionMac(): String = "NOT_SUPPORTED"
    override suspend fun checkRemindersPermissionMac(): String = "NOT_SUPPORTED"
    override suspend fun checkSpeechRecognitionPermissionMac(): String = "NOT_SUPPORTED"
    override suspend fun openAppSettingsMac() {}

    // ========== Linux Methods (Not implemented on Android) ==========

    override suspend fun requestCameraPermissionLinux(): String = "NOT_SUPPORTED"
    override suspend fun requestMicrophonePermissionLinux(): String = "NOT_SUPPORTED"
    override suspend fun requestLocationPermissionLinux(): String = "NOT_SUPPORTED"
    override suspend fun requestStoragePermissionLinux(): String = "NOT_SUPPORTED"
    override suspend fun requestContactsPermissionLinux(): String = "NOT_SUPPORTED"
    override suspend fun requestCalendarPermissionLinux(): String = "NOT_SUPPORTED"
    override suspend fun requestNotificationPermissionLinux(): String = "NOT_SUPPORTED"
    override suspend fun requestBluetoothPermissionLinux(): String = "NOT_SUPPORTED"
    override suspend fun requestNetworkPermissionLinux(): String = "NOT_SUPPORTED"
    override suspend fun requestUsbPermissionLinux(): String = "NOT_SUPPORTED"
    override suspend fun openAppSettingsLinux() {}

    // ========== Storage Methods ==========

    override fun storageWrite(key: String, value: Any?): Boolean {
        return try {
            storage.writeValue(key, value)
            true
        } catch (e: Exception) {
            Log.e("PermissionMaster", "Error writing data: ${e.message}", e)
            false
        }
    }

    override fun storageRead(key: String, defaultValue: Any?): Any? {
        return try {
            storage.readValue(key, defaultValue)
        } catch (e: Exception) {
            Log.e("PermissionMaster", "Error reading data: ${e.message}", e)
            defaultValue
        }
    }

    override fun storageContains(key: String): Boolean = storage.contains(key)

    override fun storageRemove(key: String): Boolean {
        storage.remove(key)
        return true
    }

    override fun storageClear(): Boolean {
        storage.clear()
        return true
    }

    // ========== Android Specific Methods ==========

    override fun openHealthConnectPlayStore(): Boolean {
        val currentActivity = activity ?: return false
        return try {
            val playStoreIntent = Intent(Intent.ACTION_VIEW).apply {
                data = Uri.parse("market://details?id=com.google.android.apps.healthdata")
                setPackage("com.android.vending")
            }
            try {
                currentActivity.startActivity(playStoreIntent)
            } catch (e: ActivityNotFoundException) {
                val browserIntent = Intent(Intent.ACTION_VIEW).apply {
                    data = Uri.parse("https://play.google.com/store/apps/details?id=com.google.android.apps.healthdata")
                }
                currentActivity.startActivity(browserIntent)
            }
            true
        } catch (e: Exception) {
            Log.e("PermissionMaster", "Failed to open Play Store: ${e.message}", e)
            false
        }
    }

    override fun canScheduleExactAlarms(): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val alarmManager = activity?.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
            return alarmManager?.canScheduleExactAlarms() ?: false
        }
        return true
    }

    override fun checkAlarmPermissionAfterSettings(): Boolean {
        Log.d("PermissionMaster", "Check alarm permission after settings called")
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val hasPermission = canScheduleExactAlarms()
            Log.d("PermissionMaster", "Alarm permission status after settings: $hasPermission")
            savePermissionStatus(Manifest.permission.SCHEDULE_EXACT_ALARM, hasPermission)
            return hasPermission
        }
        Log.d("PermissionMaster", "Alarm permission always granted for this Android version")
        savePermissionStatus(Manifest.permission.SCHEDULE_EXACT_ALARM, true)
        return true
    }

    override fun getAndroidVersion(): Long = Build.VERSION.SDK_INT.toLong()

    override fun hasModernStorageAccess(): Boolean {
        if (activity == null) return false
        val status = storageStatus()
        return status == "GRANTED" || status == "LIMITED"
    }

    override fun clearPermissionCounts(): Boolean {
        val permissions = arrayOf(
            Manifest.permission.ACCESS_FINE_LOCATION,
            Manifest.permission.ACCESS_COARSE_LOCATION,
            Manifest.permission.READ_EXTERNAL_STORAGE,
            Manifest.permission.WRITE_EXTERNAL_STORAGE,
            Manifest.permission.READ_MEDIA_IMAGES,
            Manifest.permission.READ_MEDIA_VIDEO,
            Manifest.permission.READ_MEDIA_AUDIO,
            Manifest.permission.RECORD_AUDIO,
            Manifest.permission.READ_CONTACTS,
            Manifest.permission.READ_CALENDAR,
            Manifest.permission.READ_PHONE_STATE,
            Manifest.permission.SEND_SMS,
            Manifest.permission.POST_NOTIFICATIONS,
            Manifest.permission.BLUETOOTH_SCAN,
            Manifest.permission.BLUETOOTH_CONNECT,
            Manifest.permission.BLUETOOTH_ADVERTISE,
            Manifest.permission.NEARBY_WIFI_DEVICES,
            Manifest.permission.ACTIVITY_RECOGNITION,
            Manifest.permission.BODY_SENSORS,
        )

        permissions.forEach { permission ->
            permissionHelper.resetRequestCount(permission)
        }

        return true
    }

    // ========== Private Helper Methods ==========

    private suspend fun requestSinglePermission(permission: String): String =
        requestPermissionGroup(arrayOf(permission))

    /**
     * Keeps grouped permissions together and suspends until Android responds.
     * The caller can recheck the individual grants for partial access.
     */
    private suspend fun requestPermissionGroup(permissions: Array<String>): String {
        val currentActivity = activity ?: return "ERROR"
        val declared = permissions.filter {
            permissionHelper.isPermissionDeclared(it) && PermissionVersionManager.isPermissionSupported(it).first
        }.toTypedArray()
        if (declared.isEmpty()) return "NOT_SUPPORTED"
        val pending = declared.filterNot(permissionHelper::isPermissionGranted)
        if (pending.isEmpty()) return "GRANTED"
        if (pending.all(permissionHelper::isPermanentlyDenied)) return "PERMANENTLY_DENIED"
        if (requestCallbacks.isNotEmpty()) return "ERROR"

        return suspendCancellableCoroutine { continuation ->
            val requestCode = 0x70AD
            requestCallbacks[requestCode] = { completed ->
                if (continuation.isActive) {
                    continuation.resume(if (completed) groupStatus(declared) else "DENIED")
                }
            }
            continuation.invokeOnCancellation { requestCallbacks.remove(requestCode) }
            try {
                Log.d("PermissionMaster", "Requesting " + declared.joinToString())
                pending.filter { it != Manifest.permission.BODY_SENSORS }
                    .forEach(permissionHelper::incrementRequestCount)
                ActivityCompat.requestPermissions(currentActivity, declared, requestCode)
            } catch (e: Exception) {
                Log.e("PermissionMaster", "Error requesting permissions", e)
                requestCallbacks.remove(requestCode)
                if (continuation.isActive) continuation.resume("ERROR")
            }
        }
    }

    private fun handlePermissionResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        val callback = requestCallbacks.remove(requestCode) ?: return
        permissions.zip(grantResults.toList()).forEach { (name, result) ->
            val granted = result == PackageManager.PERMISSION_GRANTED
            Log.d("PermissionMaster", "Result for $name: " + if (granted) "GRANTED" else "DENIED")
            if (name == Manifest.permission.BODY_SENSORS && !granted) permissionHelper.incrementRequestCount(name)
            savePermissionStatus(name, granted)
        }
        callback(grantResults.isNotEmpty())
    }

    private fun savePermissionStatus(permission: String, granted: Boolean) {
        try {
            val status = if (granted) "GRANTED" else "DENIED"
            Log.d("PermissionMaster", "Saving permission status for $permission: $status")

            storage.write("permission_${permission}_status", status)
            storage.write("permission_${permission}_time", System.currentTimeMillis())

            if (permission.contains("STORAGE") || permission.contains("MEDIA")) {
                storage.write("permission_android.permission.READ_EXTERNAL_STORAGE_status", status)
                storage.write("permission_android.permission.WRITE_EXTERNAL_STORAGE_status", status)
            }
        } catch (e: Exception) {
            Log.e("PermissionMaster", "Error saving permission status: ${e.message}", e)
        }
    }
}
