# Permission Master example

The example opens the Windows, web, or Android permission screen for the current target. The Android example declares its own permissions so that it can exercise the system dialogs. Apps using the plugin must declare the permissions they need in their own manifest.

Run these commands from `example`:

```sh
flutter pub get
flutter build windows --debug
flutter build apk --debug
flutter build web --release --no-web-resources-cdn
```

Serve `build/web` on localhost for local testing, or use HTTPS when hosting it. The browser handles permission prompts and can block attempts to open Windows Settings.

## Testing

From the plugin root, run `flutter test` for the Dart and Pigeon tests, and `flutter test --platform chrome test/permission_master_web_test.dart` for the browser tests. From `example`, run:

```sh
flutter test test/widget_test.dart
flutter test -d windows integration_test/plugin_integration_test.dart
flutter test -d <android-device-id> integration_test/plugin_integration_test.dart
```

On Windows, the C++ tests run via `build/windows/x64/plugins/permission_master/Debug/permission_master_test.exe` after building the example. These tests use a temporary Registry key for storage cleanup.

If the Flutter browser test iframe cannot start, build the standalone storage test from `example` and serve it on a fresh localhost port. It displays the result in the browser.

```sh
flutter build web --release --no-web-resources-cdn --target integration_test/web_storage_smoke.dart --output build/web_storage_smoke
```

To exercise system prompts, launch the normal example and try both Allow and Deny on an Android emulator or spare device. Use Android 13 or newer for notification and nearby Wi-Fi prompts, and Android 14 or newer for the built-in Health Connect settings. On Windows, Settings buttons hand off to the OS, where the user can change privacy settings.
