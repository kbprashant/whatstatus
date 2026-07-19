class AppConstants {
  AppConstants._();

  static const String appName = 'WhatStatus';

  /// Folder created inside the public Downloads directory to hold everything
  /// the user explicitly saves.
  static const String downloadFolderName = 'WhatStatus';

  static const String prefKeyOnboardingComplete = 'onboarding_complete';
  static const String prefKeySafTreeUriWhatsApp = 'saf_tree_uri_whatsapp';
  static const String prefKeySafTreeUriBusiness = 'saf_tree_uri_whatsapp_business';

  /// Relative path (from external storage root) where WhatsApp keeps
  /// statuses on Android 10 and below, and where it's still mirrored on
  /// some OEMs even post Android 11 for the classic WhatsApp client.
  static const String legacyStatusPathWhatsApp =
      'WhatsApp/Media/.Statuses';
  static const String legacyStatusPathBusiness =
      'WhatsApp Business/Media/.Statuses';

  /// Android 11+ (scoped storage) location, accessible only through SAF.
  static const String scopedStatusPathWhatsApp =
      'Android/media/com.whatsapp/WhatsApp/Media/.Statuses';
  static const String scopedStatusPathBusiness =
      'Android/media/com.whatsapp.w4b/WhatsApp Business/Media/.Statuses';

  static const List<String> imageExtensions = ['.jpg', '.jpeg', '.png', '.webp'];
  static const List<String> videoExtensions = ['.mp4', '.3gp', '.mkv'];
}
