import 'package:share_plus/share_plus.dart';
import '../entities/status_item.dart';

/// Sharing doesn't need the repository - it just hands the already-resolved
/// content off to the OS share sheet. Kept as its own use case so the UI
/// layer never talks to `share_plus` directly (keeps the plugin swappable).
class ShareStatus {
  const ShareStatus();

  Future<void> call(StatusItem item) async {
    await Share.shareXFiles([XFile(item.contentUri)]);
  }
}
