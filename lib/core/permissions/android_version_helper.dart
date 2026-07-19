import 'package:device_info_plus/device_info_plus.dart';

/// Thin wrapper so the rest of the app never calls device_info_plus
/// directly - makes it trivial to fake in tests.
class AndroidVersionHelper {
  int? _cachedSdkInt;

  Future<int> getSdkInt() async {
    if (_cachedSdkInt != null) return _cachedSdkInt!;
    final info = await DeviceInfoPlugin().androidInfo;
    _cachedSdkInt = info.version.sdkInt;
    return _cachedSdkInt!;
  }

  Future<bool> isScopedStorageEnforced() async => (await getSdkInt()) >= 30; // Android 11+
  Future<bool> usesGranularMediaPermissions() async => (await getSdkInt()) >= 33; // Android 13+
}
