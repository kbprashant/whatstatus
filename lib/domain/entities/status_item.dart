enum StatusMediaType { image, video }

/// A single WhatsApp status file, abstracted away from *how* it was read
/// (plain File on old Android vs SAF DocumentFile on Android 11+).
///
/// [contentUri] is used for reading/rendering (works for both a plain
/// file:// path and a SAF content:// uri). [sourceOwner] tracks which app
/// produced it, purely for display purposes (WhatsApp vs WhatsApp Business).
class StatusItem {
  final String id;
  final String displayName;
  final String contentUri;
  final StatusMediaType type;
  final StatusOwner sourceOwner;
  final DateTime lastModified;

  const StatusItem({
    required this.id,
    required this.displayName,
    required this.contentUri,
    required this.type,
    required this.sourceOwner,
    required this.lastModified,
  });
}

enum StatusOwner { whatsApp, whatsAppBusiness }
