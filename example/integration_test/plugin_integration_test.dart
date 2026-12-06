import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:permission_master/permission_master.dart';
import 'package:permission_master/permission_master_platform_interface.dart';
import 'package:permission_master_example/main.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('native registration and example screen', (tester) async {
    final version = await PermissionMaster().getPlatformVersion();
    expect(version, isNotNull);
    expect(version, isNotEmpty);
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    if (defaultTargetPlatform == TargetPlatform.windows && !kIsWeb) {
      expect(find.text('Windows Permission Example'), findsOneWidget);
    } else if (kIsWeb) {
      expect(find.text('Web Permission Example'), findsOneWidget);
    } else {
      expect(find.textContaining('Platform: '), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('storage round trips and removes its test key', (_) async {
    final storage = PermissionMasterPlatform.instance;
    final key = 'integration_${DateTime.now().microsecondsSinceEpoch}';
    addTearDown(() async => storage.storageRemove(key));

    expect(await storage.storageContains(key), isFalse);
    expect(await storage.storageRead(key, null), isNull);
    expect(await storage.storageRead(key, 'fallback'), 'fallback');
    for (final value in <Object?>[
      'سلام;=\\\n',
      true,
      1 << 40,
      2.5,
      <String, Object?>{
        'list': <Object?>[true, 7, null],
      },
      null,
    ]) {
      expect(await storage.storageWrite(key, value), isTrue);
      expect(await storage.storageContains(key), isTrue);
      expect(await storage.storageRead(key, 'fallback'), equals(value));
    }
    expect(await storage.storageRemove(key), isTrue);
    expect(await storage.storageContains(key), isFalse);
  });

  testWidgets('batch and individual checks agree', (_) async {
    final plugin = PermissionMaster();
    final permissions = PermissionType.values.map((p) => p.value).toList();
    final statuses = await plugin.checkMultiplePermissions(
      PermissionType.values,
    );
    expect(statuses.keys, unorderedEquals(permissions));
    for (final permission in permissions) {
      expect(
        statuses[permission],
        await plugin.checkPermissionStatus(permission),
        reason: permission,
      );
    }
  });

  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
    testWidgets('Windows methods and checks by Windows permission name', (
      _,
    ) async {
      final plugin = PermissionMaster();
      final checks = <PermissionTypeWindows, Future<String> Function()>{
        PermissionTypeWindows.camera: plugin.checkCameraPermissionWindows,
        PermissionTypeWindows.microphone:
            plugin.checkMicrophonePermissionWindows,
        PermissionTypeWindows.location: plugin.checkLocationPermissionWindows,
        PermissionTypeWindows.notifications:
            plugin.checkNotificationPermissionWindows,
        PermissionTypeWindows.radios: plugin.checkRadiosPermissionWindows,
        PermissionTypeWindows.voiceActivation:
            plugin.checkVoiceActivationPermissionWindows,
        PermissionTypeWindows.email: plugin.checkEmailPermissionWindows,
      };
      for (final entry in checks.entries) {
        final status = await entry.value();
        expect(status, isNotEmpty);
        expect(
          await plugin.checkPermissionStatusWindows(entry.key.value),
          status,
        );
      }
      expect(await plugin.requestEmailPermissionWindows(), 'NOT_SUPPORTED');
      expect(
        await plugin.checkPermissionStatusWindows('unknown'),
        'NOT_SUPPORTED',
      );
    });
  }

  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    testWidgets('Android version, feature checks and dynamic requests', (
      _,
    ) async {
      final api = PermissionMasterPlatform.instance;
      final sdk = await api.getAndroidVersion();
      expect(sdk, greaterThanOrEqualTo(24));
      expect(
        await api.checkAlarmPermissionAfterSettings(),
        await api.canScheduleExactAlarms(),
      );
      expect(await api.hasModernStorageAccess(), isA<bool>());
      expect(await api.requestWifiPermission(), 'GRANTED');
      expect(
        await api.requestDynamicPermissions([PermissionType.accessWifi.value]),
        {PermissionType.accessWifi.value: 'GRANTED'},
      );
      expect(await api.requestRemindersPermission(), 'NOT_SUPPORTED');
      expect(await api.requestSpeechRecognitionPermission(), 'NOT_SUPPORTED');
      expect(await api.requestMusicLibraryPermission(), 'NOT_SUPPORTED');
      if (sdk < 29) {
        expect(await api.requestActivityRecognitionPermission(), 'GRANTED');
      }
      if (sdk < 28) {
        expect(await api.requestHealthPermission(), 'NOT_SUPPORTED');
      }
      if (sdk >= 28 && sdk < 34) {
        final health = await api.checkPermissionStatus(
          PermissionType.health.value,
        );
        expect(health, anyOf('OPEN_SETTINGS', 'REQUIRES_HEALTH_CONNECT_APP'));
        if (health == 'REQUIRES_HEALTH_CONNECT_APP') {
          expect(await api.requestHealthPermission(), health);
        }
      }
      if (sdk < 31) {
        expect(await api.requestAlarmPermission(), 'GRANTED');
        expect(
          await PermissionMaster().requestAlarmPermission(),
          PermissionStatus.granted,
        );
        expect(
          await api.checkPermissionStatus(PermissionType.alarm.value),
          'GRANTED',
        );
        expect(await api.requestManageExternalStorage(), 'GRANTED');
      }
      if (sdk < 33) {
        expect(await api.requestNotificationPermission(), 'GRANTED');
        expect(await api.requestNearbyDevicesPermission(), 'GRANTED');
      }
    });

    testWidgets('Android requests already granted permissions', (_) async {
      final api = PermissionMasterPlatform.instance;
      final plugin = PermissionMaster();
      for (final permission in [
        PermissionType.camera,
        PermissionType.fineLocation,
        PermissionType.microphone,
        PermissionType.contacts,
        PermissionType.calendar,
        PermissionType.phone,
        PermissionType.sms,
      ]) {
        if (await api.checkPermissionStatus(permission.value) == 'GRANTED') {
          expect(
            await plugin.requestPermission(permission: permission),
            PermissionStatus.granted,
            reason: permission.name,
          );
        }
      }
    });
  }
}
