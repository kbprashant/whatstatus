import 'package:path/path.dart' as p;

import '../../core/constants/app_constants.dart';
import '../../core/permissions/status_access_service.dart';
import '../../core/platform/saf_channel.dart';
import '../../domain/entities/status_item.dart';

/// Reads statuses through a SAF tree the user granted once during
/// onboarding. Required on Android 11+ (API 30+) because scoped storage
/// forbids direct filesystem access to WhatsApp's media folder.
class SafStatusDataSource {
  final StatusAccessService _accessService;
  final SafChannel _safChannel;

  SafStatusDataSource(this._accessService, {SafChannel? safChannel})
      : _safChannel = safChannel ?? SafChannel();

  Future<List<StatusItem>> readStatuses() async {
    final treeUriString = await _accessService.getSavedTreeUri();
    if (treeUriString == null) return [];

    final files = await _safChannel.listFiles(treeUriString);

    final items = <StatusItem>[];
    for (final file in files) {
      final ext = p.extension(file.name).toLowerCase();
      final type = _classify(ext);
      if (type == null) continue;

      items.add(StatusItem(
        id: file.uri,
        displayName: file.name,
        contentUri: file.uri,
        type: type,
        sourceOwner: StatusOwner.whatsApp,
        lastModified: file.lastModified,
      ));
    }
    items.sort((a, b) => b.lastModified.compareTo(a.lastModified));
    return items;
  }

  StatusMediaType? _classify(String ext) {
    if (AppConstants.imageExtensions.contains(ext)) return StatusMediaType.image;
    if (AppConstants.videoExtensions.contains(ext)) return StatusMediaType.video;
    return null;
  }
}
