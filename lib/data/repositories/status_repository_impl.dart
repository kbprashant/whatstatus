import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../../core/constants/app_constants.dart';
import '../../core/permissions/android_version_helper.dart';
import '../../core/permissions/status_access_service.dart';
import '../../core/platform/saf_channel.dart';
import '../../domain/entities/status_item.dart';
import '../../domain/repositories/status_repository.dart';
import '../datasources/legacy_status_datasource.dart';
import '../datasources/saf_status_datasource.dart';

/// Composes the two datasources behind the single [StatusRepository]
/// contract the rest of the app depends on (Dependency Inversion). Neither
/// use cases nor UI code know that two different read strategies exist.
class StatusRepositoryImpl implements StatusRepository {
  final LegacyStatusDataSource _legacyDataSource;
  final SafStatusDataSource _safDataSource;
  final StatusAccessService _accessService;
  final AndroidVersionHelper _versionHelper;
  final SafChannel _safChannel;

  StatusRepositoryImpl({
    required LegacyStatusDataSource legacyDataSource,
    required SafStatusDataSource safDataSource,
    required StatusAccessService accessService,
    required AndroidVersionHelper versionHelper,
    SafChannel? safChannel,
  })  : _legacyDataSource = legacyDataSource,
        _safDataSource = safDataSource,
        _accessService = accessService,
        _versionHelper = versionHelper,
        _safChannel = safChannel ?? SafChannel();

  @override
  Future<bool> hasAccess() => _accessService.hasAccess();

  @override
  Future<List<StatusItem>> getStatuses() async {
    if (await _versionHelper.isScopedStorageEnforced()) {
      return _safDataSource.readStatuses();
    }
    return _legacyDataSource.readStatuses();
  }

  @override
  Future<String> saveStatus(StatusItem item) async {
    final bytes = await _readBytes(item);
    final targetDir = await _resolveWhatStatusDownloadDir();
    final targetPath = await _uniqueTargetPath(targetDir, item.displayName);

    final file = File(targetPath);
    await file.create(recursive: true);
    await file.writeAsBytes(bytes);

    // NOTE: files written directly to /storage/emulated/0/Download on
    // Android 10+ usually still show up in Files/Gallery apps because that
    // path is scanned periodically, but it isn't instant. If you need the
    // saved file to appear immediately, add a tiny platform channel that
    // calls `MediaScannerConnection.scanFile` (Android) or insert the file
    // via `MediaStore.Downloads` directly instead of raw File IO. Left out
    // here deliberately rather than depend on an unverified plugin API.

    return targetPath;
  }

  Future<Uint8List> _readBytes(StatusItem item) async {
    if (item.contentUri.startsWith('content://')) {
      return _safChannel.readFileBytes(item.contentUri);
    }
    return File(item.contentUri).readAsBytes();
  }

  @override
  Future<Set<String>> getSavedFileNames() async {
    final dir = await _resolveWhatStatusDownloadDir();
    if (!await dir.exists()) return {};
    final names = <String>{};
    await for (final entity in dir.list()) {
      if (entity is File) names.add(p.basename(entity.path));
    }
    return names;
  }

  Future<Directory> _resolveWhatStatusDownloadDir() async {
    // Public Downloads/WhatStatus - chosen over app-private storage because
    // the whole point of "saving" is for the user to find it from any
    // gallery/file manager app, matching how WhatsApp's own Downloads work.
    final downloadsRoot = Directory('/storage/emulated/0/Download');
    final target = Directory(p.join(downloadsRoot.path, AppConstants.downloadFolderName));
    if (!await target.exists()) {
      await target.create(recursive: true);
    }
    return target;
  }

  Future<String> _uniqueTargetPath(Directory dir, String originalName) async {
    var candidate = p.join(dir.path, originalName);
    if (!await File(candidate).exists()) return candidate;

    final ext = p.extension(originalName);
    final base = p.basenameWithoutExtension(originalName);
    var counter = 1;
    while (await File(candidate).exists()) {
      candidate = p.join(dir.path, '$base ($counter)$ext');
      counter++;
    }
    return candidate;
  }
}
