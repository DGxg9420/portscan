/// Runtime platform capabilities (browser implementation).
class PlatformProfile {
  const PlatformProfile._();

  static bool get isWeb => true;

  static bool get isMobile => false;

  static bool get isDesktop => false;

  /// Browsers can only perform HTTP(S) requests.
  static bool supportsMode(String modeName) => modeName == 'url';

  static String get platformLabel => 'Web';
}
