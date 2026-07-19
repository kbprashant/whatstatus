import 'dart:typed_data';
import 'package:flutter/services.dart';

class SafFileInfo {
  final String uri;
  final String name;
  final DateTime lastModified;
  const SafFileInfo({required this.uri, required this.name, required this.lastModified});
}

/// Wrapper around a small native Android platform channel (see
/// android/app/.../MainActivity.kt) that implements exactly the four SAF
/// operations this app needs: open the folder picker, check a persisted
/// grant, list files in a granted tree, and read a file's bytes.
///
/// Written in-house instead of depending on a third-party SAF wrapper
/// package after `shared_storage` turned out to be discontinued and broke
/// repeatedly on current AGP/Gradle versions (namespace, manifest package,
/// JVM target). This is intentionally the full surface area - nothing
/// speculative added on top.
class SafChannel {
  static const _channel = MethodChannel('com.whatstatus/saf');

  /// Opens the system folder picker. Returns the granted tree's uri as a
  /// string, or null if the user backed out without picking anything.
  Future<String?> openDocumentTree() {
    return _channel.invokeMethod<String>('openDocumentTree');
  }

  Future<bool> hasPersistedPermission(String uri) async {
    final result = await _channel.invokeMethod<bool>(
      'hasPersistedPermission',
      {'uri': uri},
    );
    return result ?? false;
  }

  Future<List<SafFileInfo>> listFiles(String treeUri) async {
    final result = await _channel.invokeMethod<List<Object?>>(
      'listFiles',
      {'treeUri': treeUri},
    );
    if (result == null) return [];
    return result.map((raw) {
      final map = raw as Map<Object?, Object?>;
      return SafFileInfo(
        uri: map['uri'] as String,
        name: map['name'] as String,
        lastModified: DateTime.fromMillisecondsSinceEpoch(map['lastModified'] as int),
      );
    }).toList();
  }

  Future<Uint8List> readFileBytes(String uri) async {
    final result = await _channel.invokeMethod<Uint8List>(
      'readFileBytes',
      {'uri': uri},
    );
    if (result == null) {
      throw StateError('Unable to read content for $uri');
    }
    return result;
  }
}
