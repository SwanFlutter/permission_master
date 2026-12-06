import 'package:material_ui/material_ui.dart';
import 'package:permission_master/permission_master_platform_interface.dart';

/// A bridge class to interact with the native storage methods using Pigeon.
/// Example usage:
///
/// ```dart
/// void main() async {
///   final storage = GetStorageBridge();
///
///   // Write a value
///   await storage.write('myKey', 'myValue');
///
///   // Read a value
///   final value = await storage.read('myKey', 'defaultValue');
///   print('Read value: \$value');
///
///   // Check if a key exists
///   final exists = await storage.contains('myKey');
///   print('Key exists: \$exists');
///
///   // Remove a key
///   await storage.remove('myKey');
///
///   // Clear all keys
///   await storage.clear();
/// }
/// ```
class GetStorageBridge {
  /// Writes a value to storage.
  ///
  /// [key] The key under which to store the value.
  /// [value] The value to store. Can be of various types including Map.
  Future<void> write<T>(String key, T value) async {
    try {
      await PermissionMasterPlatform.instance.storageWrite(key, value);
    } catch (e) {
      debugPrint("Error writing to storage: \$e");
    }
  }

  /// Reads a value from storage.
  ///
  /// [key] The key for the value to read.
  /// [defaultValue] The default value to return if the key is not found.
  Future<T> read<T>(String key, T defaultValue) async {
    try {
      final result = await PermissionMasterPlatform.instance.storageRead(
        key,
        defaultValue,
      );
      return (result ?? defaultValue) as T;
    } catch (e) {
      debugPrint("Error reading from storage: \$e");
      return defaultValue;
    }
  }

  /// Checks if a key exists in storage.
  ///
  /// [key] The key to check.
  Future<bool> contains(String key) async {
    try {
      return await PermissionMasterPlatform.instance.storageContains(key);
    } catch (e) {
      debugPrint("Error checking key presence: \$e");
      return false;
    }
  }

  /// Removes a key from storage.
  ///
  /// [key] The key to remove.
  Future<void> remove(String key) async {
    try {
      await PermissionMasterPlatform.instance.storageRemove(key);
    } catch (e) {
      debugPrint("Error removing key: \$e");
    }
  }

  /// Clears all keys from storage.
  Future<void> clear() async {
    try {
      await PermissionMasterPlatform.instance.storageClear();
    } catch (e) {
      debugPrint("Error clearing storage: \$e");
    }
  }
}
