

## 1.0.0 - 2026-12-05

* First stable release.
* Add code-specific permission enums for Windows, macOS, Linux, and Web.
* Add new `PermissionStatus` values: `restricted`, `limited`, `notDetermined`, and `requiresApp`.
* Add `PermissionType.health` (Health Connect) support for Android and iOS.
* Add built-in storage bridge (`GetStorageBridge`) to persist permission states across sessions.
* Add `requestPermissionWithDialog()` for custom permission dialogs with title and message.
* Add `requestMultiplePermissionsWithDialogs()` to request permissions sequentially with dialogs.
* Add `checkMultiplePermissions()` to check the status of several permissions without prompting.
* Add `openAppSettingsDirectly()` to open app settings without a dialog.
* Add `material_ui` dependency for improved UI components.
* Regenerate platform bindings with Pigeon.
* Update Dart SDK requirement to `^3.14.0`.

---

## 0.2.0 - 2026-10-14

* Add GitHub Actions builds and tests for iOS, macOS, Linux, and Dart analysis.
* Build the iOS example successfully with the required Foundation imports.
* Build the Linux example and run the native Linux plugin tests in CI.
* Fix Windows microphone checks when Flutter has already initialized COM with a different apartment model.
* Respect Windows camera and microphone privacy-denied registry state.
* Improve Web permission status checks for camera, microphone, location, and notifications.
* Open the matching Windows privacy settings from Web settings actions when supported.
* Document the separate Windows system and browser site permission steps.

---

## 0.1.0

* Add Health permission support for Android (API 36+) and iOS
* Integrate iOS plugin with improved permission handling
* Add comprehensive iOS documentation (README_IOS_GUIDE.md)
* Add Android documentation (doc_android.md)
* Add Supported Permissions table with emoji indicators
* Fix macOS authorizationStatus availability issue
* Reorganize example screens by platform (iOS, Android, Windows, Linux, Web)
* Clean up test files and improve project structure
* Update README with iOS configuration warning and link to detailed guide
* Add 13 iOS-specific permission methods
* Add PermissionStatus values: restricted, limited, notDetermined
* Improve error handling and permission status mapping

---

## 0.0.17

* Fix bug ui alert dialog method requestPermissionWithDialog()

---

## 0.0.16

* Fix Issues macOS line 324 has an extra parenthesis "}" #4

---

## 0.0.15

* Fix bug checkMultiplePermissions
* Add new method requestPermissionWithDialog()

---

## 0.0.14

* Edit README.md

---

## 0.0.13

* Fix gradle android

---

## 0.0.12

* Fix pub point

---

## 0.0.11

* Edit README.md
* Fix bug

---

## 0.0.10

* Fix name permission web

---

## 0.0.9

* Add Support all permission platform

---

## 0.0.8

* Fix bug gradle

---

## 0.0.7

* Fix pub point

---

## 0.0.6

* Update SDK
* Update Package
* Changing permissions from default to manual mode

---

## 0.0.5

* Fix Storage permission.
* Edit README.md

---

## 0.0.4

* Fix Alarm permission.

---

## 0.0.3

* Fix platform.

---

## 0.0.2+1

* Fix pub point.

---

## 0.0.2

* Fix pub point.

---

## 0.0.1

* Initial release.

---

