import 'package:flutter/foundation.dart';

import '../../domain/entities/status_item.dart';
import '../../domain/usecases/get_saved_file_names.dart';
import '../../domain/usecases/get_statuses.dart';
import '../../domain/usecases/save_status.dart';

enum StatusListState { idle, loading, loaded, empty, error }

class StatusListProvider extends ChangeNotifier {
  final GetStatuses _getStatuses;
  final SaveStatus _saveStatus;
  final GetSavedFileNames _getSavedFileNames;

  StatusListProvider(this._getStatuses, this._saveStatus, this._getSavedFileNames);

  StatusListState state = StatusListState.idle;
  List<StatusItem> items = const [];
  String? errorMessage;

  /// item.id -> saved, rebuilt from disk on every load() so the "Saved"
  /// badge survives app restarts instead of resetting to empty every time
  /// (it previously only tracked saves made during the current session).
  final Set<String> savedIds = {};

  Future<void> load() async {
    state = StatusListState.loading;
    notifyListeners();
    try {
      final result = await _getStatuses();
      items = result;

      final savedNames = await _getSavedFileNames();
      savedIds.clear();
      for (final item in items) {
        if (savedNames.contains(item.displayName)) {
          savedIds.add(item.id);
        }
      }

      state = result.isEmpty ? StatusListState.empty : StatusListState.loaded;
    } catch (e) {
      errorMessage = e.toString();
      state = StatusListState.error;
    }
    notifyListeners();
  }

  Future<String> save(StatusItem item) async {
    final path = await _saveStatus(item);
    savedIds.add(item.id);
    notifyListeners();
    return path;
  }

  bool isSaved(StatusItem item) => savedIds.contains(item.id);
}
