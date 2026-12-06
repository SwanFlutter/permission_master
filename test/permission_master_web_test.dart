@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter_test/flutter_test.dart';
import 'package:permission_master/permission_master_web.dart';
import 'package:web/web.dart' as web;

void main() {
  final plugin = PermissionMasterWeb();

  test(
    'browser version, supported permission aliases and batch status',
    () async {
      expect(await plugin.getPlatformVersion(), web.window.navigator.userAgent);
      final statuses = await plugin.checkMultiplePermissions([
        'web.permission.CAMERA',
        'web.permission.MICROPHONE',
        'web.permission.LOCATION',
        'web.permission.NOTIFICATION',
        'web.permission.STORAGE',
      ]);
      expect(statuses.length, 5);
      expect(
        statuses['web.permission.CAMERA'],
        await plugin.checkCameraPermissionWeb(),
      );
      expect(
        statuses['web.permission.MICROPHONE'],
        await plugin.checkMicrophonePermissionWeb(),
      );
      expect(
        statuses['web.permission.LOCATION'],
        await plugin.checkLocationPermissionWeb(),
      );
      expect(
        statuses['web.permission.NOTIFICATION'],
        await plugin.checkNotificationPermissionWeb(),
      );
      expect(statuses['web.permission.STORAGE'], 'unsupported');
      expect(await plugin.requestStoragePermission(), 'unsupported');
      expect(await plugin.requestBluetoothPermission(), 'unsupported');
    },
  );

  test(
    'camera and microphone handle browser grants and rejected media promises',
    () async {
      final media = web.window.navigator.mediaDevices;
      final name = 'getUserMedia'.toJS;
      addTearDown(() => media.delete(name));
      final constraintsSeen = <String>[];
      String? error;
      media.setProperty(
        name,
        (JSObject constraints) {
          final kind = constraints.getProperty<JSBoolean>('video'.toJS).toDart
              ? 'camera'
              : 'microphone';
          constraintsSeen.add(kind);
          final errorName = error;
          if (errorName == null) {
            return JSPromise.resolve(web.MediaStream());
          }
          return JSPromise.reject(web.DOMException('test', errorName));
        }.toJS,
      );

      expect(await plugin.requestCameraPermission(), 'granted');
      expect(await plugin.requestMicrophonePermission(), 'granted');
      error = 'NotAllowedError';
      expect(await plugin.requestCameraPermission(), 'denied');
      expect(await plugin.requestMicrophonePermission(), 'denied');
      error = 'NotFoundError';
      expect(await plugin.requestCameraPermission(), 'unsupported');
      expect(await plugin.requestMicrophonePermission(), 'unsupported');
      expect(constraintsSeen, [
        'camera',
        'microphone',
        'camera',
        'microphone',
        'camera',
        'microphone',
      ]);
    },
  );

  test('location converts success, refusal and timeout to statuses', () async {
    final geo = web.window.navigator.geolocation;
    final name = 'getCurrentPosition'.toJS;
    addTearDown(() => geo.delete(name));
    var error = 0;
    geo.setProperty(
      name,
      (JSFunction success, JSFunction failure, JSAny? _) {
        if (error == 0) {
          success.callAsFunction(null, JSObject());
        } else {
          failure.callAsFunction(
            null,
            {'code': error, 'message': 'test'}.jsify(),
          );
        }
      }.toJS,
    );
    expect(await plugin.requestLocationPermission(), 'granted');
    error = 1;
    expect(await plugin.requestLocationPermission(), 'denied');
    error = 3;
    expect(await plugin.requestLocationPermission(), 'error');
  });

  test('local storage preserves types and clear leaves sibling data', () async {
    final browserStorage = web.window.localStorage;
    const sibling = 'unrelated_web_test_key';
    browserStorage.setItem(sibling, 'keep');
    addTearDown(() => browserStorage.removeItem(sibling));
    addTearDown(plugin.storageClear);
    expect(await plugin.storageRead('missing', 7), 7);
    for (final value in <Object?>[
      'سلام',
      true,
      2.5,
      {
        'list': [7, null],
      },
      null,
    ]) {
      expect(await plugin.storageWrite('first', value), isTrue);
      expect(
        await PermissionMasterWeb().storageRead('first', 'fallback'),
        value,
      );
    }
    expect(await plugin.storageContains('first'), isTrue);
    expect(await plugin.storageWrite('second', false), isTrue);
    expect(await plugin.storageRemove('second'), isTrue);
    expect(await plugin.storageContains('second'), isFalse);
    expect(await plugin.storageClear(), isTrue);
    expect(await plugin.storageContains('first'), isFalse);
    expect(browserStorage.getItem(sibling), 'keep');
  });
}
