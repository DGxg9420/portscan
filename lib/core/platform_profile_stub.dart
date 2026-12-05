/// Runtime platform capabilities (fallback for unknown targets).
class PlatformProfile {
  const PlatformProfile._();

  static bool get isWeb => false;

  static bool get isMobile => false;

  static bool get isDesktop => true;

  static bool supportsMode(String modeName) => true;

  static String get platformLabel => 'Unknown';
}
