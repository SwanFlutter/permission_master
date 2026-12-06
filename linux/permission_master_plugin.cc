#include "include/permission_master/permission_master_plugin.h"

#include <flutter_linux/flutter_linux.h>
#include <gtk/gtk.h>
#include <sys/utsname.h>
#include <gio/gio.h>

#include <cstring>
#include <string>
#include <map>

#include "messages.g.h"
#include "permission_master_plugin_private.h"

#define PERMISSION_MASTER_PLUGIN(obj) \
  (G_TYPE_CHECK_INSTANCE_CAST((obj), permission_master_plugin_get_type(), \
                              PermissionMasterPlugin))

struct _PermissionMasterPlugin {
  GObject parent_instance;
};

G_DEFINE_TYPE(PermissionMasterPlugin, permission_master_plugin, g_object_get_type())

gchar* permission_master_plugin_get_platform_version() {
  struct utsname uname_data = {};
  uname(&uname_data);
  return g_strdup_printf("Linux %s", uname_data.version);
}

// ========== Helper Functions ==========

// Spawns without waiting: a synchronous spawn would block the UI thread until
// the user closes the settings window.
static gboolean launch_linux_settings() {
  const gchar* commands[] = {
      "gnome-control-center privacy",
      "xfce4-settings-manager",
      "xdg-open settings://",
  };
  for (const gchar* command : commands) {
    if (g_spawn_command_line_async(command, nullptr)) {
      return TRUE;
    }
  }
  return FALSE;
}

static gchar* storage_path() {
  gchar* directory = g_build_filename(g_get_user_config_dir(), "permission_master", nullptr);
  g_mkdir_with_parents(directory, 0700);
  gchar* path = g_build_filename(directory, "storage.ini", nullptr);
  g_free(directory);
  return path;
}

static const char kStorageGroup[] = "permission_master";

// GKeyFile only accepts a restricted set of key names, so escape everything
// outside [A-Za-z0-9._~-] to keep arbitrary Dart keys addressable.
static gchar* storage_encode_key(const gchar* key) {
  GString* encoded = g_string_new("");
  for (const guchar* p = reinterpret_cast<const guchar*>(key); *p != '\0'; p++) {
    if (g_ascii_isalnum(*p) || *p == '.' || *p == '_' || *p == '~' || *p == '-') {
      g_string_append_c(encoded, *p);
    } else {
      g_string_append_printf(encoded, "%%%02X", static_cast<guint>(*p));
    }
  }
  return g_string_free(encoded, FALSE);
}

static const gchar* map_permission_status(const gchar* permission) {
  if (g_strstr_len(permission, -1, "camera") || g_strstr_len(permission, -1, "CAMERA")) {
    GFile* file = g_file_new_for_path("/dev/video0");
    gboolean exists = g_file_query_exists(file, nullptr);
    g_object_unref(file);
    return exists ? "GRANTED" : "DENIED";
  }
  if (g_strstr_len(permission, -1, "microphone") || g_strstr_len(permission, -1, "RECORD_AUDIO")) {
    GFile* file = g_file_new_for_path("/dev/snd/controlC0");
    gboolean exists = g_file_query_exists(file, nullptr);
    g_object_unref(file);
    return exists ? "GRANTED" : "DENIED";
  }
  if (g_strstr_len(permission, -1, "location") || g_strstr_len(permission, -1, "ACCESS_FINE_LOCATION")) {
    return "NOT_SUPPORTED";
  }
  if (g_strstr_len(permission, -1, "storage")) {
    const gchar* home = g_get_home_dir();
    gboolean exists = home && g_file_test(home, G_FILE_TEST_EXISTS | G_FILE_TEST_IS_DIR);
    return exists ? "GRANTED" : "DENIED";
  }
  if (g_strstr_len(permission, -1, "notification")) {
    return "NOT_SUPPORTED";
  }
  if (g_strstr_len(permission, -1, "bluetooth") || g_strstr_len(permission, -1, "radios")) {
    return "NOT_SUPPORTED";
  }
  if (g_strstr_len(permission, -1, "voice") || g_strstr_len(permission, -1, "speech")) {
    return "NOT_SUPPORTED";
  }
  if (g_strstr_len(permission, -1, "email")) {
    return "NOT_APPLICABLE";
  }
  return "DENIED";
}

// ========== Permission Request Methods ==========

static PermissionMasterPermissionMasterPluginApiGetPlatformVersionResponse *handle_get_platform_version(gpointer user_data) {
  g_autofree gchar *version = permission_master_plugin_get_platform_version();
  return permission_master_permission_master_plugin_api_get_platform_version_response_new(version);
}

static void handle_request_camera_permission(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  GFile* file = g_file_new_for_path("/dev/video0");
  gboolean exists = g_file_query_exists(file, nullptr);
  g_object_unref(file);
  permission_master_permission_master_plugin_api_respond_request_camera_permission(response_handle, exists ? "GRANTED" : "DENIED");
}

static void handle_request_location_permission(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  permission_master_permission_master_plugin_api_respond_request_location_permission(response_handle, "NOT_SUPPORTED");
}

static void handle_request_storage_permission(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  const gchar* home = g_get_home_dir();
  gboolean exists = home && g_file_test(home, G_FILE_TEST_EXISTS | G_FILE_TEST_IS_DIR);
  permission_master_permission_master_plugin_api_respond_request_storage_permission(response_handle, exists ? "GRANTED" : "DENIED");
}

static void handle_request_bluetooth_permission(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  permission_master_permission_master_plugin_api_respond_request_bluetooth_permission(response_handle, "NOT_SUPPORTED");
}

static void handle_request_sensors_permission(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  permission_master_permission_master_plugin_api_respond_request_sensors_permission(response_handle, "NOT_SUPPORTED");
}

static void handle_request_wifi_permission(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  permission_master_permission_master_plugin_api_respond_request_wifi_permission(response_handle, "NOT_SUPPORTED");
}

static void handle_request_contacts_permission(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  permission_master_permission_master_plugin_api_respond_request_contacts_permission(response_handle, "NOT_SUPPORTED");
}

static void handle_request_sms_permission(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  permission_master_permission_master_plugin_api_respond_request_sms_permission(response_handle, "NOT_SUPPORTED");
}

static void handle_request_notification_permission(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  permission_master_permission_master_plugin_api_respond_request_notification_permission(response_handle, "NOT_SUPPORTED");
}

static PermissionMasterPermissionMasterPluginApiRequestAlarmPermissionResponse *handle_request_alarm_permission(gpointer user_data) {
  return permission_master_permission_master_plugin_api_request_alarm_permission_response_new("NOT_SUPPORTED");
}

static void handle_request_microphone_permission(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  GFile* file = g_file_new_for_path("/dev/snd/controlC0");
  gboolean exists = g_file_query_exists(file, nullptr);
  g_object_unref(file);
  permission_master_permission_master_plugin_api_respond_request_microphone_permission(response_handle, exists ? "GRANTED" : "DENIED");
}

static void handle_request_calendar_permission(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  permission_master_permission_master_plugin_api_respond_request_calendar_permission(response_handle, "NOT_SUPPORTED");
}

static void handle_request_phone_permission(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  permission_master_permission_master_plugin_api_respond_request_phone_permission(response_handle, "NOT_SUPPORTED");
}

static void handle_request_activity_recognition_permission(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  permission_master_permission_master_plugin_api_respond_request_activity_recognition_permission(response_handle, "NOT_SUPPORTED");
}

static void handle_request_nearby_devices_permission(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  permission_master_permission_master_plugin_api_respond_request_nearby_devices_permission(response_handle, "NOT_SUPPORTED");
}

static void handle_request_health_permission(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  permission_master_permission_master_plugin_api_respond_request_health_permission(response_handle, "NOT_SUPPORTED");
}

static void handle_request_reminders_permission(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  permission_master_permission_master_plugin_api_respond_request_reminders_permission(response_handle, "NOT_SUPPORTED");
}

static void handle_request_speech_recognition_permission(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  permission_master_permission_master_plugin_api_respond_request_speech_recognition_permission(response_handle, "NOT_SUPPORTED");
}

static void handle_request_music_library_permission(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  permission_master_permission_master_plugin_api_respond_request_music_library_permission(response_handle, "NOT_SUPPORTED");
}

static PermissionMasterPermissionMasterPluginApiRequestManageExternalStorageResponse *handle_request_manage_external_storage(gpointer user_data) {
  return permission_master_permission_master_plugin_api_request_manage_external_storage_response_new("NOT_SUPPORTED");
}

static void handle_request_dynamic_permissions(FlValue* permissions, PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  FlValue* result = fl_value_new_map();

  if (fl_value_get_type(permissions) == FL_VALUE_TYPE_LIST) {
    size_t length = fl_value_get_length(permissions);
    for (size_t i = 0; i < length; i++) {
      FlValue* item = fl_value_get_list_value(permissions, i);
      if (fl_value_get_type(item) == FL_VALUE_TYPE_STRING) {
        const gchar* perm = fl_value_get_string(item);
        const gchar* status = map_permission_status(perm);
        fl_value_set_string_take(result, g_strdup(perm), fl_value_new_string(status));
      }
    }
  }

  permission_master_permission_master_plugin_api_respond_request_dynamic_permissions(response_handle, result);
  fl_value_unref(result);
}

// ========== Permission Check Methods ==========

static void handle_check_permission_status(const gchar* permission, PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  const gchar* status = map_permission_status(permission);
  permission_master_permission_master_plugin_api_respond_check_permission_status(response_handle, status);
}

static void handle_check_multiple_permissions(FlValue* permissions, PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  FlValue* result = fl_value_new_map();

  if (fl_value_get_type(permissions) == FL_VALUE_TYPE_LIST) {
    size_t length = fl_value_get_length(permissions);
    for (size_t i = 0; i < length; i++) {
      FlValue* item = fl_value_get_list_value(permissions, i);
      if (fl_value_get_type(item) == FL_VALUE_TYPE_STRING) {
        const gchar* perm = fl_value_get_string(item);
        const gchar* status = map_permission_status(perm);
        fl_value_set_string_take(result, g_strdup(perm), fl_value_new_string(status));
      }
    }
  }

  permission_master_permission_master_plugin_api_respond_check_multiple_permissions(response_handle, result);
  fl_value_unref(result);
}

// ========== Settings Methods ==========

static void handle_open_app_settings(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  gboolean success = launch_linux_settings();
  permission_master_permission_master_plugin_api_respond_open_app_settings(response_handle, success);
}

static void handle_open_camera_settings(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  permission_master_permission_master_plugin_api_respond_open_camera_settings(response_handle);
}

static void handle_open_microphone_settings(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  permission_master_permission_master_plugin_api_respond_open_microphone_settings(response_handle);
}

static void handle_open_location_settings(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  permission_master_permission_master_plugin_api_respond_open_location_settings(response_handle);
}

static void handle_open_notification_settings(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  permission_master_permission_master_plugin_api_respond_open_notification_settings(response_handle);
}

static void handle_open_alarm_settings(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  permission_master_permission_master_plugin_api_respond_open_alarm_settings(response_handle);
}

// ========== Windows Methods (Not implemented on Linux) ==========

static PermissionMasterPermissionMasterPluginApiRequestCameraPermissionWindowsResponse *handle_request_camera_permission_windows(gpointer user_data) {
  return permission_master_permission_master_plugin_api_request_camera_permission_windows_response_new("NOT_SUPPORTED");
}

static PermissionMasterPermissionMasterPluginApiRequestMicrophonePermissionWindowsResponse *handle_request_microphone_permission_windows(gpointer user_data) {
  return permission_master_permission_master_plugin_api_request_microphone_permission_windows_response_new("NOT_SUPPORTED");
}

static PermissionMasterPermissionMasterPluginApiCheckCameraPermissionWindowsResponse *handle_check_camera_permission_windows(gpointer user_data) {
  return permission_master_permission_master_plugin_api_check_camera_permission_windows_response_new("NOT_SUPPORTED");
}

static PermissionMasterPermissionMasterPluginApiCheckMicrophonePermissionWindowsResponse *handle_check_microphone_permission_windows(gpointer user_data) {
  return permission_master_permission_master_plugin_api_check_microphone_permission_windows_response_new("NOT_SUPPORTED");
}

static PermissionMasterPermissionMasterPluginApiCheckPermissionStatusWindowsResponse *handle_check_permission_status_windows(const gchar* permission, gpointer user_data) {
  return permission_master_permission_master_plugin_api_check_permission_status_windows_response_new("NOT_SUPPORTED");
}

static void handle_open_app_settings_windows(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  permission_master_permission_master_plugin_api_respond_open_app_settings_windows(response_handle);
}

static void handle_open_camera_settings_windows(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  permission_master_permission_master_plugin_api_respond_open_camera_settings_windows(response_handle);
}

static void handle_open_microphone_settings_windows(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  permission_master_permission_master_plugin_api_respond_open_microphone_settings_windows(response_handle);
}

static PermissionMasterPermissionMasterPluginApiRequestLocationPermissionWindowsResponse *handle_request_location_permission_windows(gpointer user_data) {
  return permission_master_permission_master_plugin_api_request_location_permission_windows_response_new("NOT_SUPPORTED");
}

static PermissionMasterPermissionMasterPluginApiCheckLocationPermissionWindowsResponse *handle_check_location_permission_windows(gpointer user_data) {
  return permission_master_permission_master_plugin_api_check_location_permission_windows_response_new("NOT_SUPPORTED");
}

static PermissionMasterPermissionMasterPluginApiRequestNotificationPermissionWindowsResponse *handle_request_notification_permission_windows(gpointer user_data) {
  return permission_master_permission_master_plugin_api_request_notification_permission_windows_response_new("NOT_SUPPORTED");
}

static PermissionMasterPermissionMasterPluginApiCheckNotificationPermissionWindowsResponse *handle_check_notification_permission_windows(gpointer user_data) {
  return permission_master_permission_master_plugin_api_check_notification_permission_windows_response_new("NOT_SUPPORTED");
}

static PermissionMasterPermissionMasterPluginApiRequestRadiosPermissionWindowsResponse *handle_request_radios_permission_windows(gpointer user_data) {
  return permission_master_permission_master_plugin_api_request_radios_permission_windows_response_new("NOT_SUPPORTED");
}

static PermissionMasterPermissionMasterPluginApiCheckRadiosPermissionWindowsResponse *handle_check_radios_permission_windows(gpointer user_data) {
  return permission_master_permission_master_plugin_api_check_radios_permission_windows_response_new("NOT_SUPPORTED");
}

static PermissionMasterPermissionMasterPluginApiRequestVoiceActivationPermissionWindowsResponse *handle_request_voice_activation_permission_windows(gpointer user_data) {
  return permission_master_permission_master_plugin_api_request_voice_activation_permission_windows_response_new("NOT_SUPPORTED");
}

static PermissionMasterPermissionMasterPluginApiCheckVoiceActivationPermissionWindowsResponse *handle_check_voice_activation_permission_windows(gpointer user_data) {
  return permission_master_permission_master_plugin_api_check_voice_activation_permission_windows_response_new("NOT_SUPPORTED");
}

static PermissionMasterPermissionMasterPluginApiRequestEmailPermissionWindowsResponse *handle_request_email_permission_windows(gpointer user_data) {
  return permission_master_permission_master_plugin_api_request_email_permission_windows_response_new("NOT_SUPPORTED");
}

static PermissionMasterPermissionMasterPluginApiCheckEmailPermissionWindowsResponse *handle_check_email_permission_windows(gpointer user_data) {
  return permission_master_permission_master_plugin_api_check_email_permission_windows_response_new("NOT_APPLICABLE");
}

static void handle_open_location_settings_windows(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  permission_master_permission_master_plugin_api_respond_open_location_settings_windows(response_handle);
}

static void handle_open_notification_settings_windows(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  permission_master_permission_master_plugin_api_respond_open_notification_settings_windows(response_handle);
}

static void handle_open_radios_settings_windows(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  permission_master_permission_master_plugin_api_respond_open_radios_settings_windows(response_handle);
}

static void handle_open_speech_settings_windows(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  permission_master_permission_master_plugin_api_respond_open_speech_settings_windows(response_handle);
}

// ========== macOS Methods (Not implemented on Linux) ==========

// The macOS API is asynchronous on every host, so these stubs reply through
// their response handle.
#define NOT_SUPPORTED_MACOS(handler) \
  static void handle_##handler(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) { \
    permission_master_permission_master_plugin_api_respond_##handler(response_handle, "NOT_SUPPORTED"); \
  }

NOT_SUPPORTED_MACOS(request_camera_permission_mac)
NOT_SUPPORTED_MACOS(request_microphone_permission_mac)
NOT_SUPPORTED_MACOS(request_location_permission_mac)
NOT_SUPPORTED_MACOS(request_photo_library_permission_mac)
NOT_SUPPORTED_MACOS(request_contacts_permission_mac)
NOT_SUPPORTED_MACOS(request_notification_permission_mac)
NOT_SUPPORTED_MACOS(request_bluetooth_permission_mac)
NOT_SUPPORTED_MACOS(request_calendar_permission_mac)
NOT_SUPPORTED_MACOS(request_reminders_permission_mac)
NOT_SUPPORTED_MACOS(request_speech_recognition_permission_mac)

NOT_SUPPORTED_MACOS(check_camera_permission_mac)
NOT_SUPPORTED_MACOS(check_microphone_permission_mac)
NOT_SUPPORTED_MACOS(check_location_permission_mac)
NOT_SUPPORTED_MACOS(check_photo_library_permission_mac)
NOT_SUPPORTED_MACOS(check_contacts_permission_mac)
NOT_SUPPORTED_MACOS(check_notification_permission_mac)
NOT_SUPPORTED_MACOS(check_bluetooth_permission_mac)
NOT_SUPPORTED_MACOS(check_calendar_permission_mac)
NOT_SUPPORTED_MACOS(check_reminders_permission_mac)
NOT_SUPPORTED_MACOS(check_speech_recognition_permission_mac)

static void handle_open_app_settings_mac(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  launch_linux_settings();
  permission_master_permission_master_plugin_api_respond_open_app_settings_mac(response_handle);
}

// ========== Linux Methods ==========

static void handle_request_camera_permission_linux(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  GFile* file = g_file_new_for_path("/dev/video0");
  gboolean exists = g_file_query_exists(file, nullptr);
  g_object_unref(file);
  permission_master_permission_master_plugin_api_respond_request_camera_permission_linux(response_handle, exists ? "GRANTED" : "DENIED");
}

static void handle_request_microphone_permission_linux(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  GFile* file = g_file_new_for_path("/dev/snd/controlC0");
  gboolean exists = g_file_query_exists(file, nullptr);
  g_object_unref(file);
  permission_master_permission_master_plugin_api_respond_request_microphone_permission_linux(response_handle, exists ? "GRANTED" : "DENIED");
}

static void handle_request_location_permission_linux(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  permission_master_permission_master_plugin_api_respond_request_location_permission_linux(response_handle, "NOT_SUPPORTED");
}

static void handle_request_storage_permission_linux(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  const gchar* home = g_get_home_dir();
  gboolean exists = home && g_file_test(home, G_FILE_TEST_EXISTS | G_FILE_TEST_IS_DIR);
  permission_master_permission_master_plugin_api_respond_request_storage_permission_linux(response_handle, exists ? "GRANTED" : "DENIED");
}

static void handle_request_contacts_permission_linux(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  permission_master_permission_master_plugin_api_respond_request_contacts_permission_linux(response_handle, "NOT_SUPPORTED");
}

static void handle_request_calendar_permission_linux(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  permission_master_permission_master_plugin_api_respond_request_calendar_permission_linux(response_handle, "NOT_SUPPORTED");
}

static void handle_request_notification_permission_linux(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  permission_master_permission_master_plugin_api_respond_request_notification_permission_linux(response_handle, "NOT_SUPPORTED");
}

static void handle_request_bluetooth_permission_linux(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  permission_master_permission_master_plugin_api_respond_request_bluetooth_permission_linux(response_handle, "NOT_SUPPORTED");
}

static void handle_request_network_permission_linux(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  permission_master_permission_master_plugin_api_respond_request_network_permission_linux(response_handle, "NOT_SUPPORTED");
}

static void handle_request_usb_permission_linux(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  permission_master_permission_master_plugin_api_respond_request_usb_permission_linux(response_handle, "NOT_SUPPORTED");
}

static void handle_open_app_settings_linux(PermissionMasterPermissionMasterPluginApiResponseHandle* response_handle, gpointer user_data) {
  launch_linux_settings();
  permission_master_permission_master_plugin_api_respond_open_app_settings_linux(response_handle);
}

// ========== Storage Methods ==========

// Values use Flutter's standard message codec (the same payload the Android,
// web and Windows hosts persist) stored as base64 text, which GKeyFile keeps
// verbatim.
static PermissionMasterPermissionMasterPluginApiStorageWriteResponse *handle_storage_write(const gchar* key, FlValue* value, gpointer user_data) {
  gboolean success = FALSE;
  if (key != nullptr && key[0] != '\0' && value != nullptr) {
    g_autoptr(FlStandardMessageCodec) codec = fl_standard_message_codec_new();
    g_autoptr(GError) error = nullptr;
    g_autoptr(GBytes) encoded = fl_message_codec_encode_message(FL_MESSAGE_CODEC(codec), value, &error);
    if (encoded != nullptr) {
      gsize size = 0;
      const guchar* data = static_cast<const guchar*>(g_bytes_get_data(encoded, &size));
      g_autofree gchar* text = g_base64_encode(data, size);
      g_autofree gchar* path = storage_path();
      g_autofree gchar* entry = storage_encode_key(key);
      g_autoptr(GKeyFile) file = g_key_file_new();
      g_key_file_load_from_file(file, path, G_KEY_FILE_NONE, nullptr);
      g_key_file_set_string(file, kStorageGroup, entry, text);
      success = g_key_file_save_to_file(file, path, &error);
    }
  }
  return permission_master_permission_master_plugin_api_storage_write_response_new(success);
}

static PermissionMasterPermissionMasterPluginApiStorageReadResponse *handle_storage_read(const gchar* key, FlValue* default_value, gpointer user_data) {
  g_autoptr(FlValue) result = nullptr;
  if (key != nullptr && key[0] != '\0') {
    g_autofree gchar* path = storage_path();
    g_autoptr(GKeyFile) file = g_key_file_new();
    if (g_key_file_load_from_file(file, path, G_KEY_FILE_NONE, nullptr)) {
      g_autofree gchar* entry = storage_encode_key(key);
      g_autofree gchar* text = g_key_file_get_string(file, kStorageGroup, entry, nullptr);
      if (text != nullptr) {
        gsize length = 0;
        guchar* data = g_base64_decode(text, &length);
        g_autoptr(GBytes) encoded = g_bytes_new_take(data, length);
        g_autoptr(FlStandardMessageCodec) codec = fl_standard_message_codec_new();
        result = fl_message_codec_decode_message(FL_MESSAGE_CODEC(codec), encoded, nullptr);
      }
    }
  }
  FlValue* fallback;
  if (result != nullptr) {
    fallback = fl_value_ref(result);
  } else if (default_value != nullptr) {
    fallback = fl_value_ref(default_value);
  } else {
    fallback = fl_value_new_null();
  }
  PermissionMasterPermissionMasterPluginApiStorageReadResponse* response =
      permission_master_permission_master_plugin_api_storage_read_response_new(fallback);
  fl_value_unref(fallback);
  return response;
}

static PermissionMasterPermissionMasterPluginApiStorageContainsResponse *handle_storage_contains(const gchar* key, gpointer user_data) {
  gboolean contains = FALSE;
  if (key != nullptr && key[0] != '\0') {
    g_autofree gchar* path = storage_path();
    g_autoptr(GKeyFile) file = g_key_file_new();
    if (g_key_file_load_from_file(file, path, G_KEY_FILE_NONE, nullptr)) {
      g_autofree gchar* entry = storage_encode_key(key);
      contains = g_key_file_has_key(file, kStorageGroup, entry, nullptr);
    }
  }
  return permission_master_permission_master_plugin_api_storage_contains_response_new(contains);
}

static PermissionMasterPermissionMasterPluginApiStorageRemoveResponse *handle_storage_remove(const gchar* key, gpointer user_data) {
  gboolean success = FALSE;
  if (key != nullptr && key[0] != '\0') {
    g_autofree gchar* path = storage_path();
    g_autoptr(GKeyFile) file = g_key_file_new();
    if (g_key_file_load_from_file(file, path, G_KEY_FILE_NONE, nullptr)) {
      g_autofree gchar* entry = storage_encode_key(key);
      if (g_key_file_remove_key(file, kStorageGroup, entry, nullptr)) {
        success = g_key_file_save_to_file(file, path, nullptr);
      }
    }
  }
  return permission_master_permission_master_plugin_api_storage_remove_response_new(success);
}

static PermissionMasterPermissionMasterPluginApiStorageClearResponse *handle_storage_clear(gpointer user_data) {
  g_autofree gchar* path = storage_path();
  gboolean success = !g_file_test(path, G_FILE_TEST_EXISTS) || g_remove(path) == 0;
  return permission_master_permission_master_plugin_api_storage_clear_response_new(success);
}

// ========== Android Specific Methods (Not implemented on Linux) ==========

static PermissionMasterPermissionMasterPluginApiOpenHealthConnectPlayStoreResponse *handle_open_health_connect_play_store(gpointer user_data) {
  return permission_master_permission_master_plugin_api_open_health_connect_play_store_response_new(FALSE);
}

static PermissionMasterPermissionMasterPluginApiCanScheduleExactAlarmsResponse *handle_can_schedule_exact_alarms(gpointer user_data) {
  return permission_master_permission_master_plugin_api_can_schedule_exact_alarms_response_new(TRUE);
}

static PermissionMasterPermissionMasterPluginApiCheckAlarmPermissionAfterSettingsResponse *handle_check_alarm_permission_after_settings(gpointer user_data) {
  return permission_master_permission_master_plugin_api_check_alarm_permission_after_settings_response_new(TRUE);
}

static PermissionMasterPermissionMasterPluginApiGetAndroidVersionResponse *handle_get_android_version(gpointer user_data) {
  return permission_master_permission_master_plugin_api_get_android_version_response_new(0);
}

static PermissionMasterPermissionMasterPluginApiHasModernStorageAccessResponse *handle_has_modern_storage_access(gpointer user_data) {
  return permission_master_permission_master_plugin_api_has_modern_storage_access_response_new(TRUE);
}

static PermissionMasterPermissionMasterPluginApiClearPermissionCountsResponse *handle_clear_permission_counts(gpointer user_data) {
  return permission_master_permission_master_plugin_api_clear_permission_counts_response_new(TRUE);
}

// ========== Class Initialization ==========

static void permission_master_plugin_dispose(GObject* object) {
  G_OBJECT_CLASS(permission_master_plugin_parent_class)->dispose(object);
}

static void permission_master_plugin_class_init(PermissionMasterPluginClass* klass) {
  G_OBJECT_CLASS(klass)->dispose = permission_master_plugin_dispose;
}

static void permission_master_plugin_init(PermissionMasterPlugin* self) {}

void permission_master_plugin_register_with_registrar(FlPluginRegistrar* registrar) {
  PermissionMasterPlugin* plugin = PERMISSION_MASTER_PLUGIN(
      g_object_new(permission_master_plugin_get_type(), nullptr));

  static PermissionMasterPermissionMasterPluginApiVTable api_vtable = {
    .get_platform_version = handle_get_platform_version,
    .request_camera_permission = handle_request_camera_permission,
    .request_location_permission = handle_request_location_permission,
    .request_storage_permission = handle_request_storage_permission,
    .request_bluetooth_permission = handle_request_bluetooth_permission,
    .request_sensors_permission = handle_request_sensors_permission,
    .request_wifi_permission = handle_request_wifi_permission,
    .request_contacts_permission = handle_request_contacts_permission,
    .request_sms_permission = handle_request_sms_permission,
    .request_notification_permission = handle_request_notification_permission,
    .request_alarm_permission = handle_request_alarm_permission,
    .request_microphone_permission = handle_request_microphone_permission,
    .request_calendar_permission = handle_request_calendar_permission,
    .request_phone_permission = handle_request_phone_permission,
    .request_activity_recognition_permission = handle_request_activity_recognition_permission,
    .request_nearby_devices_permission = handle_request_nearby_devices_permission,
    .request_health_permission = handle_request_health_permission,
    .request_reminders_permission = handle_request_reminders_permission,
    .request_speech_recognition_permission = handle_request_speech_recognition_permission,
    .request_music_library_permission = handle_request_music_library_permission,
    .request_manage_external_storage = handle_request_manage_external_storage,
    .request_dynamic_permissions = handle_request_dynamic_permissions,
    .check_permission_status = handle_check_permission_status,
    .check_multiple_permissions = handle_check_multiple_permissions,
    .open_app_settings = handle_open_app_settings,
    .open_camera_settings = handle_open_camera_settings,
    .open_microphone_settings = handle_open_microphone_settings,
    .open_location_settings = handle_open_location_settings,
    .open_notification_settings = handle_open_notification_settings,
    .open_alarm_settings = handle_open_alarm_settings,
    .request_camera_permission_windows = handle_request_camera_permission_windows,
    .request_microphone_permission_windows = handle_request_microphone_permission_windows,
    .check_camera_permission_windows = handle_check_camera_permission_windows,
    .check_microphone_permission_windows = handle_check_microphone_permission_windows,
    .check_permission_status_windows = handle_check_permission_status_windows,
    .open_app_settings_windows = handle_open_app_settings_windows,
    .open_camera_settings_windows = handle_open_camera_settings_windows,
    .open_microphone_settings_windows = handle_open_microphone_settings_windows,
    .request_location_permission_windows = handle_request_location_permission_windows,
    .check_location_permission_windows = handle_check_location_permission_windows,
    .request_notification_permission_windows = handle_request_notification_permission_windows,
    .check_notification_permission_windows = handle_check_notification_permission_windows,
    .request_radios_permission_windows = handle_request_radios_permission_windows,
    .check_radios_permission_windows = handle_check_radios_permission_windows,
    .request_voice_activation_permission_windows = handle_request_voice_activation_permission_windows,
    .check_voice_activation_permission_windows = handle_check_voice_activation_permission_windows,
    .request_email_permission_windows = handle_request_email_permission_windows,
    .check_email_permission_windows = handle_check_email_permission_windows,
    .open_location_settings_windows = handle_open_location_settings_windows,
    .open_notification_settings_windows = handle_open_notification_settings_windows,
    .open_radios_settings_windows = handle_open_radios_settings_windows,
    .open_speech_settings_windows = handle_open_speech_settings_windows,
    .request_camera_permission_mac = handle_request_camera_permission_mac,
    .request_microphone_permission_mac = handle_request_microphone_permission_mac,
    .request_location_permission_mac = handle_request_location_permission_mac,
    .request_photo_library_permission_mac = handle_request_photo_library_permission_mac,
    .request_contacts_permission_mac = handle_request_contacts_permission_mac,
    .request_notification_permission_mac = handle_request_notification_permission_mac,
    .request_bluetooth_permission_mac = handle_request_bluetooth_permission_mac,
    .request_calendar_permission_mac = handle_request_calendar_permission_mac,
    .request_reminders_permission_mac = handle_request_reminders_permission_mac,
    .request_speech_recognition_permission_mac = handle_request_speech_recognition_permission_mac,
    .check_camera_permission_mac = handle_check_camera_permission_mac,
    .check_microphone_permission_mac = handle_check_microphone_permission_mac,
    .check_location_permission_mac = handle_check_location_permission_mac,
    .check_photo_library_permission_mac = handle_check_photo_library_permission_mac,
    .check_contacts_permission_mac = handle_check_contacts_permission_mac,
    .check_notification_permission_mac = handle_check_notification_permission_mac,
    .check_bluetooth_permission_mac = handle_check_bluetooth_permission_mac,
    .check_calendar_permission_mac = handle_check_calendar_permission_mac,
    .check_reminders_permission_mac = handle_check_reminders_permission_mac,
    .check_speech_recognition_permission_mac = handle_check_speech_recognition_permission_mac,
    .open_app_settings_mac = handle_open_app_settings_mac,
    .request_camera_permission_linux = handle_request_camera_permission_linux,
    .request_microphone_permission_linux = handle_request_microphone_permission_linux,
    .request_location_permission_linux = handle_request_location_permission_linux,
    .request_storage_permission_linux = handle_request_storage_permission_linux,
    .request_contacts_permission_linux = handle_request_contacts_permission_linux,
    .request_calendar_permission_linux = handle_request_calendar_permission_linux,
    .request_notification_permission_linux = handle_request_notification_permission_linux,
    .request_bluetooth_permission_linux = handle_request_bluetooth_permission_linux,
    .request_network_permission_linux = handle_request_network_permission_linux,
    .request_usb_permission_linux = handle_request_usb_permission_linux,
    .open_app_settings_linux = handle_open_app_settings_linux,
    .storage_write = handle_storage_write,
    .storage_read = handle_storage_read,
    .storage_contains = handle_storage_contains,
    .storage_remove = handle_storage_remove,
    .storage_clear = handle_storage_clear,
    .open_health_connect_play_store = handle_open_health_connect_play_store,
    .can_schedule_exact_alarms = handle_can_schedule_exact_alarms,
    .check_alarm_permission_after_settings = handle_check_alarm_permission_after_settings,
    .get_android_version = handle_get_android_version,
    .has_modern_storage_access = handle_has_modern_storage_access,
    .clear_permission_counts = handle_clear_permission_counts,
  };
  permission_master_permission_master_plugin_api_set_method_handlers(
    fl_plugin_registrar_get_messenger(registrar), nullptr,
    &api_vtable, g_object_ref(plugin), g_object_unref);

  g_object_unref(plugin);
}