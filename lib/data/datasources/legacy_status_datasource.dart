import 'dart:io';
import 'package:path/path.dart' as p;

import '../../core/constants/app_constants.dart';
import '../../domain/entities/status_item.dart';

/// Reads statuses directly off external storage. Only usable on Android
/// versions where scoped storage isn't enforced (<= API 29), since Android
/// 11+ blocks direct path access to other apps' folders entirely.
class LegacyStatusDataSource {
  Future<List<StatusItem>> readStatuses() async {
    final results = <StatusItem>[];
    results.addAll(await _readFolder(
      AppConstants.legacyStatusPathWhatsApp,
      StatusOwner.whatsApp,
    ));
    results.addAll(await _readFolder(
      AppConstants.legacyStatusPathBusiness,
      StatusOwner.whatsAppBusiness,
    ));
    results.sort((a, b) => b.lastModified.compareTo(a.lastModified));
    return results;
  }

  Future<List<StatusItem>> _readFolder(
    String relativePath,
    StatusOwner owner,
  ) async {
    final dir = Directory('/storage/emulated/0/$relativePath');
    if (!await dir.exists()) return [];

    final items = <StatusItem>[];
    await for (final entity in dir.list()) {
      if (entity is! File) continue;
      final ext = p.extension(entity.path).toLowerCase();
      final type = _classify(ext);
      if (type == null) continue; // skip .nomedia and unrelated files

      final stat = await entity.stat();
      items.add(StatusItem(
        id: entity.path,
        displayName: p.basename(entity.path),
        contentUri: entity.path,
        type: type,
        sourceOwner: owner,
        lastModified: stat.modified,
      ));
    }
    return items;
  }

  StatusMediaType? _classify(String ext) {
    if (AppConstants.imageExtensions.contains(ext)) return StatusMediaType.image;
    if (AppConstants.videoExtensions.contains(ext)) return StatusMediaType.video;
    return null;
  }
}
