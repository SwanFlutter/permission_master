import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_master/permission_master.dart';
import 'package:permission_master/permission_master_pigeon.dart';
import 'package:permission_master/permission_master_platform_interface.dart';
import 'package:permission_master/src/messages.g.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PigeonPermissionMaster', () {
    test('is registered as the default platform implementation', () {
      expect(PermissionMasterPlatform.instance, isA<PigeonPermissionMaster>());
    });

    test('setContext stores the context so dialogs can display', () {
      final context = _FakeBuildContext();
      PermissionMasterPlatform.setGlobalContext(context);
      expect(PermissionMasterPlatform.context, same(context));
    });

    test('getPlatformVersion returns the host api response', () async {
      final api = FakePermissionMasterPluginApi();
      api.respond('getPlatformVersion', 'Android 14');
      final plugin = PigeonPermissionMaster(api: api);

      expect(await plugin.getPlatformVersion(), 'Android 14');
      expect(api.calls, ['getPlatformVersion']);
    });

    // ===== Generic permission requests =====

    final genericPermissionRequests =
        <String, Future<String> Function(PigeonPermissionMaster)>{
          'requestCameraPermission': (p) => p.requestCameraPermission(),
          'requestLocationPermission': (p) => p.requestLocationPermission(),
          'requestStoragePermission': (p) => p.requestStoragePermission(),
          'requestBluetoothPermission': (p) => p.requestBluetoothPermission(),
          'requestSensorsPermission': (p) => p.requestSensorsPermission(),
          'requestWifiPermission': (p) => p.requestWifiPermission(),
          'requestContactsPermission': (p) => p.requestContactsPermission(),
          'requestSmsPermission': (p) => p.requestSmsPermission(),
          'requestNotificationPermission': (p) =>
              p.requestNotificationPermission(),
          'requestAlarmPermission': (p) => p.requestAlarmPermission(),
          'requestMicrophonePermission': (p) => p.requestMicrophonePermission(),
          'requestCalendarPermission': (p) => p.requestCalendarPermission(),
          'requestPhonePermission': (p) => p.requestPhonePermission(),
          'requestActivityRecognitionPermission': (p) =>
              p.requestActivityRecognitionPermission(),
          'requestNearbyDevicesPermission': (p) =>
              p.requestNearbyDevicesPermission(),
          'requestHealthPermission': (p) => p.requestHealthPermission(),
          'requestRemindersPermission': (p) => p.requestRemindersPermission(),
          'requestSpeechRecognitionPermission': (p) =>
              p.requestSpeechRecognitionPermission(),
          'requestMusicLibraryPermission': (p) =>
              p.requestMusicLibraryPermission(),
          'requestManageExternalStorage': (p) =>
              p.requestManageExternalStorage(),
        };

    genericPermissionRequests.forEach(_testStringDelegation);

    genericPermissionRequests.forEach((name, _) {
      test('$name is routed by the generic dispatcher', () async {
        final api = FakePermissionMasterPluginApi()..respond(name, 'GRANTED');
        final plugin = PigeonPermissionMaster(api: api);
        expect(await plugin.requestPermission(name), 'GRANTED');
        expect(api.calls, [name]);
      });
    });

    test('public requests reach Pigeon and map permission statuses', () async {
      final previous = PermissionMasterPlatform.instance;
      addTearDown(() => PermissionMasterPlatform.instance = previous);
      final api = FakePermissionMasterPluginApi()
        ..respond('requestCameraPermission', 'DENIED_WITH_RATIONALE')
        ..respond('requestLocationPermission', 'LIMITED')
        ..respond('requestAlarmPermission', 'OPEN_SETTINGS')
        ..respond('requestHealthPermission', 'OPEN_SETTINGS');
      PermissionMasterPlatform.instance = PigeonPermissionMaster(api: api);
      final plugin = PermissionMaster();

      expect(await plugin.requestCameraPermission(), PermissionStatus.denied);
      expect(
        await plugin.requestLocationPermission(),
        PermissionStatus.limited,
      );
      expect(
        await plugin.requestAlarmPermission(),
        PermissionStatus.openSettings,
      );
      expect(
        await plugin.requestHealthPermission(),
        PermissionStatus.openSettings,
      );
      expect(api.calls, [
        'requestCameraPermission',
        'requestLocationPermission',
        'requestAlarmPermission',
        'requestHealthPermission',
      ]);
    });

    test(
      'requestDynamicPermissions passes the list and returns the map',
      () async {
        final api = FakePermissionMasterPluginApi();
        api.respond('requestDynamicPermissions', <String, String>{
          'android.permission.CAMERA': 'GRANTED',
          'android.permission.RECORD_AUDIO': 'DENIED',
        });
        final plugin = PigeonPermissionMaster(api: api);

        final result = await plugin.requestDynamicPermissions([
          'android.permission.CAMERA',
          'android.permission.RECORD_AUDIO',
        ]);

        expect(result, {
          'android.permission.CAMERA': 'GRANTED',
          'android.permission.RECORD_AUDIO': 'DENIED',
        });
        expect(api.calls, ['requestDynamicPermissions']);
        expect(api.argsOf('requestDynamicPermissions'), [
          ['android.permission.CAMERA', 'android.permission.RECORD_AUDIO'],
        ]);
      },
    );

    // ===== Status checks =====

    test('checkPermissionStatus passes the permission name', () async {
      final api = FakePermissionMasterPluginApi();
      api.respond('checkPermissionStatus', 'DENIED');
      final plugin = PigeonPermissionMaster(api: api);

      expect(await plugin.checkPermissionStatus('camera'), 'DENIED');
      expect(api.calls, ['checkPermissionStatus']);
      expect(api.argsOf('checkPermissionStatus'), ['camera']);
    });

    test(
      'checkMultiplePermissions passes the list and returns the map',
      () async {
        final api = FakePermissionMasterPluginApi();
        api.respond('checkMultiplePermissions', <String, String>{
          'camera': 'GRANTED',
          'location': 'DENIED',
        });
        final plugin = PigeonPermissionMaster(api: api);

        final result = await plugin.checkMultiplePermissions([
          'camera',
          'location',
        ]);

        expect(result, {'camera': 'GRANTED', 'location': 'DENIED'});
        expect(api.calls, ['checkMultiplePermissions']);
        expect(api.argsOf('checkMultiplePermissions'), [
          ['camera', 'location'],
        ]);
      },
    );

    // ===== Settings screens =====

    test('openAppSettings returns the host api result', () async {
      final api = FakePermissionMasterPluginApi();
      api.respond('openAppSettings', true);
      final plugin = PigeonPermissionMaster(api: api);

      expect(await plugin.openAppSettings(), isTrue);
      expect(api.calls, ['openAppSettings']);
    });

    final settingsScreens =
        <String, Future<void> Function(PigeonPermissionMaster)>{
          'openCameraSettings': (p) => p.openCameraSettings(),
          'openMicrophoneSettings': (p) => p.openMicrophoneSettings(),
          'openLocationSettings': (p) => p.openLocationSettings(),
          'openNotificationSettings': (p) => p.openNotificationSettings(),
          'openAlarmSettings': (p) => p.openAlarmSettings(),
        };

    settingsScreens.forEach(_testVoidDelegation);

    // ===== Windows methods =====

    final windowsStringMethods =
        <String, Future<String> Function(PigeonPermissionMaster)>{
          'requestCameraPermissionWindows': (p) =>
              p.requestCameraPermissionWindows(),
          'requestMicrophonePermissionWindows': (p) =>
              p.requestMicrophonePermissionWindows(),
          'checkCameraPermissionWindows': (p) =>
              p.checkCameraPermissionWindows(),
          'checkMicrophonePermissionWindows': (p) =>
              p.checkMicrophonePermissionWindows(),
          'requestLocationPermissionWindows': (p) =>
              p.requestLocationPermissionWindows(),
          'checkLocationPermissionWindows': (p) =>
              p.checkLocationPermissionWindows(),
          'requestNotificationPermissionWindows': (p) =>
              p.requestNotificationPermissionWindows(),
          'checkNotificationPermissionWindows': (p) =>
              p.checkNotificationPermissionWindows(),
          'requestRadiosPermissionWindows': (p) =>
              p.requestRadiosPermissionWindows(),
          'checkRadiosPermissionWindows': (p) =>
              p.checkRadiosPermissionWindows(),
          'requestVoiceActivationPermissionWindows': (p) =>
              p.requestVoiceActivationPermissionWindows(),
          'checkVoiceActivationPermissionWindows': (p) =>
              p.checkVoiceActivationPermissionWindows(),
          'requestEmailPermissionWindows': (p) =>
              p.requestEmailPermissionWindows(),
          'checkEmailPermissionWindows': (p) => p.checkEmailPermissionWindows(),
        };

    windowsStringMethods.forEach(_testStringDelegation);

    test('checkPermissionStatusWindows passes the permission name', () async {
      final api = FakePermissionMasterPluginApi();
      api.respond('checkPermissionStatusWindows', 'GRANTED');
      final plugin = PigeonPermissionMaster(api: api);

      expect(await plugin.checkPermissionStatusWindows('camera'), 'GRANTED');
      expect(api.calls, ['checkPermissionStatusWindows']);
      expect(api.argsOf('checkPermissionStatusWindows'), ['camera']);
    });

    final windowsSettingsMethods =
        <String, Future<void> Function(PigeonPermissionMaster)>{
          'openAppSettingsWindows': (p) => p.openAppSettingsWindows(),
          'openCameraSettingsWindows': (p) => p.openCameraSettingsWindows(),
          'openMicrophoneSettingsWindows': (p) =>
              p.openMicrophoneSettingsWindows(),
          'openLocationSettingsWindows': (p) => p.openLocationSettingsWindows(),
          'openNotificationSettingsWindows': (p) =>
              p.openNotificationSettingsWindows(),
          'openRadiosSettingsWindows': (p) => p.openRadiosSettingsWindows(),
          'openSpeechSettingsWindows': (p) => p.openSpeechSettingsWindows(),
        };

    windowsSettingsMethods.forEach(_testVoidDelegation);

    // ===== macOS methods =====

    final macStringMethods =
        <String, Future<String> Function(PigeonPermissionMaster)>{
          'requestCameraPermissionMac': (p) => p.requestCameraPermissionMac(),
          'requestMicrophonePermissionMac': (p) =>
              p.requestMicrophonePermissionMac(),
          'requestLocationPermissionMac': (p) =>
              p.requestLocationPermissionMac(),
          'requestPhotoLibraryPermissionMac': (p) =>
              p.requestPhotoLibraryPermissionMac(),
          'requestContactsPermissionMac': (p) =>
              p.requestContactsPermissionMac(),
          'requestNotificationPermissionMac': (p) =>
              p.requestNotificationPermissionMac(),
          'requestBluetoothPermissionMac': (p) =>
              p.requestBluetoothPermissionMac(),
          'requestCalendarPermissionMac': (p) =>
              p.requestCalendarPermissionMac(),
          'requestRemindersPermissionMac': (p) =>
              p.requestRemindersPermissionMac(),
          'requestSpeechRecognitionPermissionMac': (p) =>
              p.requestSpeechRecognitionPermissionMac(),
          'checkCameraPermissionMac': (p) => p.checkCameraPermissionMac(),
          'checkMicrophonePermissionMac': (p) =>
              p.checkMicrophonePermissionMac(),
          'checkLocationPermissionMac': (p) => p.checkLocationPermissionMac(),
          'checkPhotoLibraryPermissionMac': (p) =>
              p.checkPhotoLibraryPermissionMac(),
          'checkContactsPermissionMac': (p) => p.checkContactsPermissionMac(),
          'checkNotificationPermissionMac': (p) =>
              p.checkNotificationPermissionMac(),
          'checkBluetoothPermissionMac': (p) => p.checkBluetoothPermissionMac(),
          'checkCalendarPermissionMac': (p) => p.checkCalendarPermissionMac(),
          'checkRemindersPermissionMac': (p) => p.checkRemindersPermissionMac(),
          'checkSpeechRecognitionPermissionMac': (p) =>
              p.checkSpeechRecognitionPermissionMac(),
        };

    macStringMethods.forEach(_testStringDelegation);

    final macSettingsMethods =
        <String, Future<void> Function(PigeonPermissionMaster)>{
          'openAppSettingsMac': (p) => p.openAppSettingsMac(),
        };

    macSettingsMethods.forEach(_testVoidDelegation);

    // ===== Linux methods =====

    final linuxStringMethods =
        <String, Future<String> Function(PigeonPermissionMaster)>{
          'requestCameraPermissionLinux': (p) =>
              p.requestCameraPermissionLinux(),
          'requestMicrophonePermissionLinux': (p) =>
              p.requestMicrophonePermissionLinux(),
          'requestLocationPermissionLinux': (p) =>
              p.requestLocationPermissionLinux(),
          'requestStoragePermissionLinux': (p) =>
              p.requestStoragePermissionLinux(),
          'requestContactsPermissionLinux': (p) =>
              p.requestContactsPermissionLinux(),
          'requestCalendarPermissionLinux': (p) =>
              p.requestCalendarPermissionLinux(),
          'requestNotificationPermissionLinux': (p) =>
              p.requestNotificationPermissionLinux(),
          'requestBluetoothPermissionLinux': (p) =>
              p.requestBluetoothPermissionLinux(),
          'requestNetworkPermissionLinux': (p) =>
              p.requestNetworkPermissionLinux(),
          'requestUsbPermissionLinux': (p) => p.requestUsbPermissionLinux(),
        };

    linuxStringMethods.forEach(_testStringDelegation);

    final linuxSettingsMethods =
        <String, Future<void> Function(PigeonPermissionMaster)>{
          'openAppSettingsLinux': (p) => p.openAppSettingsLinux(),
        };

    linuxSettingsMethods.forEach(_testVoidDelegation);

    // ===== Storage bridge =====

    test('storageWrite passes key and value', () async {
      final api = FakePermissionMasterPluginApi();
      api.respond('storageWrite', true);
      final plugin = PigeonPermissionMaster(api: api);

      expect(await plugin.storageWrite('theme', 'dark'), isTrue);
      expect(api.calls, ['storageWrite']);
      expect(api.argsOf('storageWrite'), ['theme', 'dark']);
    });

    test('storageRead returns the host api value', () async {
      final api = FakePermissionMasterPluginApi();
      api.respond('storageRead', 'stored-value');
      final plugin = PigeonPermissionMaster(api: api);

      expect(await plugin.storageRead('theme', 'fallback'), 'stored-value');
      expect(api.calls, ['storageRead']);
      expect(api.argsOf('storageRead'), ['theme', 'fallback']);
    });

    test('storageContains passes the key', () async {
      final api = FakePermissionMasterPluginApi();
      api.respond('storageContains', true);
      final plugin = PigeonPermissionMaster(api: api);

      expect(await plugin.storageContains('theme'), isTrue);
      expect(api.calls, ['storageContains']);
      expect(api.argsOf('storageContains'), ['theme']);
    });

    test('storageRemove passes the key', () async {
      final api = FakePermissionMasterPluginApi();
      api.respond('storageRemove', true);
      final plugin = PigeonPermissionMaster(api: api);

      expect(await plugin.storageRemove('theme'), isTrue);
      expect(api.calls, ['storageRemove']);
      expect(api.argsOf('storageRemove'), ['theme']);
    });

    test('storageClear delegates to the host api', () async {
      final api = FakePermissionMasterPluginApi();
      api.respond('storageClear', true);
      final plugin = PigeonPermissionMaster(api: api);

      expect(await plugin.storageClear(), isTrue);
      expect(api.calls, ['storageClear']);
    });

    // ===== Android specific =====

    final androidBoolMethods =
        <String, Future<bool> Function(PigeonPermissionMaster)>{
          'openHealthConnectPlayStore': (p) => p.openHealthConnectPlayStore(),
          'canScheduleExactAlarms': (p) => p.canScheduleExactAlarms(),
          'checkAlarmPermissionAfterSettings': (p) =>
              p.checkAlarmPermissionAfterSettings(),
          'hasModernStorageAccess': (p) => p.hasModernStorageAccess(),
          'clearPermissionCounts': (p) => p.clearPermissionCounts(),
        };

    androidBoolMethods.forEach(_testBoolDelegation);

    test('getAndroidVersion returns the host api response', () async {
      final api = FakePermissionMasterPluginApi();
      api.respond('getAndroidVersion', 34);
      final plugin = PigeonPermissionMaster(api: api);

      expect(await plugin.getAndroidVersion(), 34);
      expect(api.calls, ['getAndroidVersion']);
    });
  });
}

/// Registers a test asserting that [invoke] calls the host api method [name]
/// and forwards its `String` result unchanged.
void _testStringDelegation(
  String name,
  Future<String> Function(PigeonPermissionMaster) invoke,
) {
  test('$name delegates to the Pigeon host api', () async {
    final api = FakePermissionMasterPluginApi();
    api.respond(name, 'GRANTED');
    final plugin = PigeonPermissionMaster(api: api);

    expect(await invoke(plugin), 'GRANTED');
    expect(api.calls, [name]);
  });
}

/// Registers a test asserting that [invoke] calls the host api method [name]
/// and completes normally for `void` methods.
void _testVoidDelegation(
  String name,
  Future<void> Function(PigeonPermissionMaster) invoke,
) {
  test('$name delegates to the Pigeon host api', () async {
    final api = FakePermissionMasterPluginApi();
    final plugin = PigeonPermissionMaster(api: api);

    await invoke(plugin);
    expect(api.calls, [name]);
  });
}

/// Registers a test asserting that [invoke] calls the host api method [name]
/// and forwards its `bool` result unchanged.
void _testBoolDelegation(
  String name,
  Future<bool> Function(PigeonPermissionMaster) invoke,
) {
  test('$name delegates to the Pigeon host api', () async {
    final api = FakePermissionMasterPluginApi();
    api.respond(name, true);
    final plugin = PigeonPermissionMaster(api: api);

    expect(await invoke(plugin), isTrue);
    expect(api.calls, [name]);
  });
}

/// Minimal [BuildContext] stand-in; only its identity is used by the plugin.
class _FakeBuildContext implements BuildContext {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

/// Fake [PermissionMasterPluginApi] that records every method call and returns
/// pre-configured responses. Unconfigured methods fall back to sensible
/// defaults based on the method name, so every delegation test can stay short.
class FakePermissionMasterPluginApi implements PermissionMasterPluginApi {
  FakePermissionMasterPluginApi();

  /// Method names in the order they were called on this api.
  final List<String> calls = [];

  /// Positional arguments of the last call, keyed by method name.
  final Map<String, List<Object?>> _args = {};

  /// Configured responses, keyed by method name.
  final Map<String, Object?> _responses = {};

  /// Configures the value returned when [method] is called.
  void respond(String method, Object? value) => _responses[method] = value;

  /// The positional arguments of the last call to [method].
  List<Object?> argsOf(String method) => _args[method] ?? const [];

  @override
  dynamic noSuchMethod(Invocation invocation) {
    final name = _symbolName(invocation.memberName);

    if (invocation.isGetter) {
      switch (name) {
        case 'pigeonVar_binaryMessenger':
          return null;
        case 'pigeonVar_messageChannelSuffix':
          return '';
      }
    }

    if (invocation.isMethod) {
      calls.add(name);
      final args = invocation.positionalArguments
          .map((a) => a as Object?)
          .toList();
      _args[name] = args;

      final response = _responses.containsKey(name)
          ? _responses[name]
          : _defaultResponse(name, args);

      // The noSuchMethod forwarder casts the returned future to the exact
      // static type of the interface method, so wrap per return type.
      if (_voidMethods.contains(name)) {
        return Future<void>.value();
      }
      if (_boolMethods.contains(name)) {
        return Future<bool>.value(response == true);
      }
      if (name == 'getAndroidVersion') {
        return Future<int>.value(response as int?);
      }
      if (name == 'getPlatformVersion') {
        return Future<String>.value(response as String?);
      }
      if (name == 'requestDynamicPermissions' ||
          name == 'checkMultiplePermissions') {
        return Future<Map<String, String>>.value(
          (response as Map).cast<String, String>(),
        );
      }
      if (name == 'storageRead') {
        return Future<Object?>.value(response);
      }
      return Future<String>.value(response as String?);
    }

    return super.noSuchMethod(invocation);
  }

  /// Host api methods whose interface signature returns `Future<void>`.
  static const _voidMethods = {
    'openCameraSettings',
    'openMicrophoneSettings',
    'openLocationSettings',
    'openNotificationSettings',
    'openAlarmSettings',
    'openAppSettingsWindows',
    'openCameraSettingsWindows',
    'openMicrophoneSettingsWindows',
    'openLocationSettingsWindows',
    'openNotificationSettingsWindows',
    'openRadiosSettingsWindows',
    'openSpeechSettingsWindows',
    'openAppSettingsMac',
    'openAppSettingsLinux',
  };

  /// Host api methods whose interface signature returns `Future<bool>`.
  static const _boolMethods = {
    'openAppSettings',
    'openHealthConnectPlayStore',
    'canScheduleExactAlarms',
    'checkAlarmPermissionAfterSettings',
    'hasModernStorageAccess',
    'clearPermissionCounts',
    'storageWrite',
    'storageContains',
    'storageRemove',
    'storageClear',
  };

  /// Extracts the plain member name from a [Symbol], whose `toString()` form
  /// is `Symbol("methodName")`.
  static String _symbolName(Symbol symbol) {
    final text = symbol.toString();
    return text.substring(8, text.length - 2);
  }

  Object? _defaultResponse(String method, List<Object?> args) {
    switch (method) {
      case 'getPlatformVersion':
        return 'Android 14';
      case 'getAndroidVersion':
        return 14;
      case 'requestDynamicPermissions':
      case 'checkMultiplePermissions':
        return <String, String>{};
      case 'storageRead':
        return args.isNotEmpty ? args.last : null;
      case 'openAppSettings':
      case 'openHealthConnectPlayStore':
      case 'canScheduleExactAlarms':
      case 'checkAlarmPermissionAfterSettings':
      case 'hasModernStorageAccess':
      case 'clearPermissionCounts':
      case 'storageWrite':
      case 'storageContains':
      case 'storageRemove':
      case 'storageClear':
        return true;
      default:
        return 'GRANTED';
    }
  }
}
