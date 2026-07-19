import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_constants.dart';
import '../platform/saf_channel.dart';
import 'android_version_helper.dart';

/// Result of an access request, used to drive the onboarding UI.
enum AccessResult { granted, denied, permanentlyDenied }

/// Single entry point the rest of the app uses to ask "can we read
/// statuses right now?" and "please get us access". Internally it picks
/// the correct strategy per Android version:
///
/// - Android <= 10 (API <= 29): classic runtime storage permission.
/// - Android == 13+ (API >= 33): granular media permissions (photos/videos).
/// - Android >= 11 (API >= 30): scoped storage blocks direct file access to
///   other apps' folders entirely, so we use the Storage Access Framework
///   (SAF) - the user picks WhatsApp's Media/.Statuses folder once via the
///   system folder picker, and we persist that grant permanently.
///
/// This class deliberately owns *both* permission strategies behind one
/// interface (Dependency Inversion) so nothing else in the app needs an
/// `if (sdkInt >= 30)` check.
class StatusAccessService {
  final AndroidVersionHelper _versionHelper;
  final SafChannel _safChannel;

  StatusAccessService({AndroidVersionHelper? versionHelper, SafChannel? safChannel})
      : _versionHelper = versionHelper ?? AndroidVersionHelper(),
        _safChannel = safChannel ?? SafChannel();

  Future<bool> hasAccess() async {
    if (await _versionHelper.isScopedStorageEnforced()) {
      return _hasSafGrant();
    }
    return _hasLegacyPermission();
  }

  /// Kicks off whichever access flow is appropriate. For legacy Android
  /// this is a normal permission dialog. For Android 11+, this opens the
  /// system's "Use this folder" picker pointed at WhatsApp's status
  /// directory, since that's the only way scoped storage allows access to
  /// another app's private-ish media folder.
  Future<AccessResult> requestAccess() async {
    if (await _versionHelper.isScopedStorageEnforced()) {
      return _requestSafGrant();
    }
    return _requestLegacyPermission();
  }

  // ---- Legacy path (Android <= 10, or granular media on 13+) ----

  Future<bool> _hasLegacyPermission() async {
    if (await _versionHelper.usesGranularMediaPermissions()) {
      final images = await Permission.photos.status;
      final videos = await Permission.videos.status;
      return images.isGranted && videos.isGranted;
    }
    return Permission.storage.status.isGranted;
  }

  Future<AccessResult> _requestLegacyPermission() async {
    Map<Permission, PermissionStatus> statuses;
    if (await _versionHelper.usesGranularMediaPermissions()) {
      statuses = await [Permission.photos, Permission.videos].request();
    } else {
      statuses = await [Permission.storage].request();
    }

    if (statuses.values.any((s) => s.isPermanentlyDenied)) {
      return AccessResult.permanentlyDenied;
    }
    if (statuses.values.every((s) => s.isGranted)) {
      return AccessResult.granted;
    }
    return AccessResult.denied;
  }

  // ---- SAF path (Android 11+) ----

  Future<bool> _hasSafGrant() async {
    final prefs = await SharedPreferences.getInstance();
    final uri = prefs.getString(AppConstants.prefKeySafTreeUriWhatsApp);
    if (uri == null) return false;
    // Confirm the grant is still valid (user could have revoked it from
    // Settings, or cleared app storage on the WhatsApp side).
    return _safChannel.hasPersistedPermission(uri);
  }

  Future<AccessResult> _requestSafGrant() async {
    // Opens the native "Select the WhatsApp folder" tree picker.
    // We ask specifically for the Media/.Statuses subfolder so the picker
    // is unambiguous for the user, matching the guided tutorial copy.
    final grantedUri = await _safChannel.openDocumentTree();
    if (grantedUri == null) return AccessResult.denied;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      AppConstants.prefKeySafTreeUriWhatsApp,
      grantedUri,
    );
    return AccessResult.granted;
  }

  Future<String?> getSavedTreeUri() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(AppConstants.prefKeySafTreeUriWhatsApp);
  }
}
