// Standalone browser test for hosts where the Flutter test iframe cannot start.
import 'dart:js_interop';

import 'package:flutter/widgets.dart';
import 'package:permission_master/permission_master_platform_interface.dart';

@JS('document.title')
external set _pageTitle(JSString value);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final plugin = PermissionMasterPlatform.instance;
  var result = 'Web storage: passed';
  try {
    // Run on a fresh local origin; this verifies the clear operation too.
    final key = 'web_test_${DateTime.now().microsecondsSinceEpoch}';
    if (await plugin.storageContains(key) ||
        await plugin.storageRead(key, 'missing') != 'missing') {
      throw StateError('Missing key did not return its default');
    }
    for (final value in <Object?>['سلام', true, 2.5, null]) {
      if (!await plugin.storageWrite(key, value) ||
          !await plugin.storageContains(key) ||
          await plugin.storageRead(key, 'missing') != value) {
        throw StateError('Value did not round trip: $value');
      }
    }
    if (!await plugin.storageWrite(key, {
      'list': [7, null],
    })) {
      throw StateError('Map write failed');
    }
    final map = await plugin.storageRead(key, null);
    if (map is! Map || map['list'] is! List || map['list'][0] != 7) {
      throw StateError('Map did not round trip');
    }
    if (!await plugin.storageRemove(key) || await plugin.storageContains(key)) {
      throw StateError('Remove failed');
    }
    if (!await plugin.storageWrite(key, 1) ||
        !await plugin.storageClear() ||
        await plugin.storageContains(key)) {
      throw StateError('Clear failed');
    }
  } catch (error) {
    result = 'Web storage: failed ($error)';
  }
  _pageTitle = result.toJS;
  runApp(Directionality(textDirection: TextDirection.ltr, child: Text(result)));
}
