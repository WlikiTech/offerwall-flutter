/// Why the offerwall did not open, or why a setting was refused.
enum RewardrailErrorCode {
  /// [Rewardrail.init] was not called.
  notInitialized,

  /// The placement key is empty, the endpoint is not https, or a loader logo
  /// name does not match an image in the app.
  invalidConfig,

  /// [Rewardrail.setUser] was not called.
  noUser,

  /// The user link is malformed: an empty or too long user id (1-120
  /// characters), or a signature that is not 64 hex characters.
  invalidUserLink,

  /// The user link is not signed with this app's secret, or it is older than
  /// 15 minutes.
  badSignature,

  /// The app is not live on Rewardrail yet (or was paused).
  notLive,

  /// No internet, or Rewardrail could not be reached.
  network,

  /// Too many opens in a short time.
  rateLimited,

  /// Rewardrail answered with an error.
  server,

  /// Android only: the device has no working WebView.
  webviewUnavailable,

  /// There is no Android activity or iOS view controller to present the
  /// offerwall from (for example, the app is in the background).
  noPresenter,

  /// A code this version of the plugin does not know (a newer native SDK).
  unknown,
}

/// An error from the Rewardrail SDK: a [code] to branch on and a [message]
/// you can log.
class RewardrailError implements Exception {
  const RewardrailError(this.code, this.message);

  /// Builds an error from the code a native SDK sends: Android uses
  /// `BAD_SIGNATURE`, iOS uses `badSignature`; both map to
  /// [RewardrailErrorCode.badSignature].
  factory RewardrailError.fromNative(String? code, String? message) =>
      RewardrailError(parseCode(code), message ?? '');

  final RewardrailErrorCode code;
  final String message;

  /// Maps a native error code to [RewardrailErrorCode], or
  /// [RewardrailErrorCode.unknown].
  static RewardrailErrorCode parseCode(String? native) {
    if (native == null) return RewardrailErrorCode.unknown;
    final key = native.replaceAll('_', '').toLowerCase();
    for (final c in RewardrailErrorCode.values) {
      if (c.name.toLowerCase() == key) return c;
    }
    return RewardrailErrorCode.unknown;
  }

  @override
  bool operator ==(Object other) =>
      other is RewardrailError && other.code == code && other.message == message;

  @override
  int get hashCode => Object.hash(code, message);

  @override
  String toString() => 'RewardrailError(${code.name}: $message)';
}
