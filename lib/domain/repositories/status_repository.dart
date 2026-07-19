import '../entities/status_item.dart';

/// Abstraction over "wherever statuses live and however we're allowed to
/// read them". Presentation code never needs to know if we're on Android 9
/// reading a plain File, or Android 13 reading through SAF.
abstract class StatusRepository {
  /// Returns all currently available statuses (already filtered to
  /// supported image/video types), newest first.
  Future<List<StatusItem>> getStatuses();

  /// Copies [item] into the public Downloads/WhatStatus folder.
  /// Returns the saved file's path.
  Future<String> saveStatus(StatusItem item);

  /// Whether this repository currently has the access it needs to read
  /// statuses (permission granted / SAF folder chosen).
  Future<bool> hasAccess();

  /// File names currently present in Downloads/WhatStatus. Used to derive
  /// which statuses are already saved directly from disk, rather than from
  /// in-memory state that resets on every app restart.
  Future<Set<String>> getSavedFileNames();
}
