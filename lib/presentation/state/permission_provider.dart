import 'package:flutter/foundation.dart';

import '../../core/permissions/status_access_service.dart';

enum PermissionUiState { unknown, checking, granted, denied, permanentlyDenied }

/// Drives the permission/onboarding screen. Kept separate from
/// [StatusListProvider] so permission concerns don't leak into the grid UI.
class PermissionProvider extends ChangeNotifier {
  final StatusAccessService _accessService;

  PermissionUiState state = PermissionUiState.unknown;

  PermissionProvider(this._accessService);

  Future<void> checkAccess() async {
    state = PermissionUiState.checking;
    notifyListeners();
    final granted = await _accessService.hasAccess();
    state = granted ? PermissionUiState.granted : PermissionUiState.denied;
    notifyListeners();
  }

  /// Same check as [checkAccess], but also hands back the boolean directly -
  /// used by the startup router to decide which screen to show without
  /// needing a second listener round-trip.
  Future<bool> checkAccessAndReturn() async {
    final granted = await _accessService.hasAccess();
    state = granted ? PermissionUiState.granted : PermissionUiState.denied;
    notifyListeners();
    return granted;
  }

  Future<void> requestAccess() async {
    state = PermissionUiState.checking;
    notifyListeners();
    final result = await _accessService.requestAccess();
    switch (result) {
      case AccessResult.granted:
        state = PermissionUiState.granted;
        break;
      case AccessResult.denied:
        state = PermissionUiState.denied;
        break;
      case AccessResult.permanentlyDenied:
        state = PermissionUiState.permanentlyDenied;
        break;
    }
    notifyListeners();
  }
}
