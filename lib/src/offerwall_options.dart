import 'dart:ui' show Color;

/// How the offerwall opens in this app. Pass it to [Rewardrail.init].
class OfferwallOptions {
  const OfferwallOptions({
    this.fullscreen = false,
    this.loaderBackgroundColor,
    this.loaderLogo,
    this.advertisingIdConsent = false,
    this.endpoint,
  });

  /// Hide the system bars while the offerwall is open (Android: status and
  /// navigation bars; iOS: the status bar).
  final bool fullscreen;

  /// The colour behind the loading spinner (your brand colour).
  final Color? loaderBackgroundColor;

  /// The name of an image in the app's native resources, shown above the
  /// loading spinner: an Android drawable or mipmap (`res/drawable/logo.png`
  /// is `'logo'`) and an iOS asset catalog image (`Assets.xcassets/logo`).
  /// Add an image with the same name on both platforms. Flutter assets are not
  /// used here, because the loader is drawn natively before Flutter is
  /// involved.
  final String? loaderLogo;

  /// Android only. Set to true only after the user agreed to personalised ads
  /// on your consent screen; without it the Advertising ID is never read. It
  /// can be changed later with [Rewardrail.setAdvertisingIdConsent]. On iOS,
  /// pass the IDFA with [Rewardrail.setAdvertisingId] instead.
  final bool advertisingIdConsent;

  /// Rewardrail's server. Leave it unset; set it only for a test server.
  final String? endpoint;

  Map<String, Object?> toMap() => <String, Object?>{
        'fullscreen': fullscreen,
        'loaderBackgroundColor': loaderBackgroundColor?.toARGB32(),
        'loaderLogo': loaderLogo,
        'advertisingIdConsent': advertisingIdConsent,
        'endpoint': endpoint,
      };
}
