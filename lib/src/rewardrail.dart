import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'offerwall_options.dart';
import 'rewardrail_error.dart';

/// Rewardrail Offerwall for Flutter, a thin layer over the native Android and
/// iOS SDKs.
///
/// ```dart
/// // once, at launch
/// await Rewardrail.init('pk_live_...');
///
/// // when the user taps "Earn coins": a user link signed by YOUR server, then open
/// await Rewardrail.setUser(link.userId, link.timestamp, link.signature);
/// await Rewardrail.showOfferwall(onClosed: refreshCoinsFromServer);
/// ```
///
/// Rewards reach your server through the app's reward callback (set in the
/// Rewardrail panel), never through the app.
class Rewardrail {
  Rewardrail._();

  /// The plugin's version.
  static const String version = '0.1.2';

  @visibleForTesting
  static const MethodChannel channel = MethodChannel('com.rewardrail/offerwall');

  static bool _listening = false;
  static int _lastWallId = 0;
  static _WallCallbacks? _wall;

  /// Starts the SDK. Call once at launch, before [showOfferwall]; calling it
  /// again replaces the configuration.
  ///
  /// [placementKey] is the app's key from the Rewardrail panel
  /// (Apps & pages > your app > Keys). Use the key of the Android app
  /// on Android and of the iOS app on iOS if you registered them separately.
  ///
  /// Throws [RewardrailError] with [RewardrailErrorCode.invalidConfig] when the
  /// placement key is empty, the endpoint is not https, or [OfferwallOptions.loaderLogo]
  /// names an image the app does not contain.
  static Future<void> init(
    String placementKey, {
    OfferwallOptions options = const OfferwallOptions(),
  }) {
    return _invoke('init', <String, Object?>{
      'placementKey': placementKey,
      ...options.toMap(),
    });
  }

  /// Whether [init] has succeeded.
  static Future<bool> isInitialized() async {
    try {
      return await channel.invokeMethod<bool>('isInitialized') ?? false;
    } on PlatformException catch (e) {
      throw RewardrailError.fromNative(e.code, e.message);
    }
  }

  /// The user, signed by your server:
  ///
  ///     signature = HMAC-SHA256( placementKey + "|" + userId + "|" + timestamp , appSecret )   // lowercase hex
  ///
  /// [userId] is your id for the user (it comes back in the reward callback as
  /// `{user_id}`), [timestamp] is Unix seconds when your server signed it, and
  /// [signature] is 64 hex characters. A signature is good for 15 minutes, so
  /// set a fresh one before each [showOfferwall].
  ///
  /// Throws [RewardrailError] with [RewardrailErrorCode.invalidUserLink] when
  /// the user id is empty or longer than 120 characters, or the signature is
  /// not 64 hex characters.
  static Future<void> setUser(String userId, int timestamp, String signature) {
    return _invoke('setUser', <String, Object?>{
      'userId': userId,
      'timestamp': timestamp,
      'signature': signature,
    });
  }

  /// Android only: the user changed their personalised-ads choice on your
  /// consent screen. Call after [init]. Does nothing on iOS.
  static Future<void> setAdvertisingIdConsent(bool granted) {
    return _invoke('setAdvertisingIdConsent', <String, Object?>{'granted': granted});
  }

  /// iOS only: the IDFA as a UUID string, only after the user tapped "Allow"
  /// on your App Tracking Transparency prompt. Pass null when they take it
  /// back. Does nothing on Android.
  ///
  /// Throws [RewardrailError] with [RewardrailErrorCode.invalidConfig] when
  /// [idfa] is not a UUID string.
  static Future<void> setAdvertisingId(String? idfa) {
    return _invoke('setAdvertisingId', <String, Object?>{'idfa': idfa});
  }

  /// Opens the offerwall over the app. Every callback is optional and runs on
  /// the UI isolate:
  ///
  /// * [onShowed]: the offers are on screen.
  /// * [onOfferStarted]: the user started an offer; the store or the
  ///   advertiser's page opens next.
  /// * [onClosed]: the user closed the offerwall. Refresh the user's balance
  ///   from your server here.
  /// * [onFailed]: the offerwall could not open; [RewardrailError.message]
  ///   says why.
  ///
  /// Which wall, optionally:
  ///
  /// * [placement]: the wall you designed for this placement in the Wall
  ///   builder (letters, numbers, - and _, up to 40), e.g. `'games'`. A
  ///   placement without a wall of its own shows the app's default wall.
  /// * [language]: a wall language code such as `'hi'` or `'pt_BR'`; else the
  ///   language set for the app, else the phone's.
  /// * [subs]: your own values by number (1–5, up to 100 characters each),
  ///   back in the reward callback as `{sub1}`…`{sub5}`.
  ///
  /// A value the server would refuse comes back in [onFailed] with
  /// [RewardrailErrorCode.invalidConfig].
  ///
  /// Problems come back in [onFailed], never as exceptions. Rewards are not
  /// reported here: they go to your server. Only one offerwall is open at a
  /// time; a new call replaces the callbacks of the previous one.
  static Future<void> showOfferwall({
    String? placement,
    String? language,
    Map<int, String>? subs,
    VoidCallback? onShowed,
    void Function(String offerId)? onOfferStarted,
    VoidCallback? onClosed,
    void Function(RewardrailError error)? onFailed,
  }) async {
    _listen();
    final id = ++_lastWallId;
    _wall = _WallCallbacks(id, onShowed, onOfferStarted, onClosed, onFailed);
    try {
      await channel.invokeMethod<void>('showOfferwall', <String, Object?>{
        'id': id,
        if (placement != null) 'placement': placement,
        if (language != null) 'language': language,
        if (subs != null && subs.isNotEmpty) 'subs': subs.map((n, v) => MapEntry('sub$n', v)),
      });
    } on PlatformException catch (e) {
      _finish(id, (w) => w.onFailed?.call(RewardrailError.fromNative(e.code, e.message)));
    } on MissingPluginException {
      _finish(
        id,
        (w) => w.onFailed?.call(const RewardrailError(
          RewardrailErrorCode.unknown,
          'The Rewardrail plugin is not available on this platform (Android and iOS only).',
        )),
      );
    }
  }

  static Future<void> _invoke(String method, Map<String, Object?> arguments) async {
    try {
      await channel.invokeMethod<void>(method, arguments);
    } on PlatformException catch (e) {
      throw RewardrailError.fromNative(e.code, e.message);
    }
  }

  static void _listen() {
    if (_listening) return;
    _listening = true;
    channel.setMethodCallHandler(_onNativeCall);
  }

  static Future<void> _onNativeCall(MethodCall call) async {
    if (call.method != 'onEvent') return;
    final args = Map<Object?, Object?>.from(call.arguments as Map);
    final id = args['id'] as int?;
    final wall = _wall;
    if (wall == null || id != wall.id) return; // an event from an earlier offerwall
    switch (args['event']) {
      case 'showed':
        wall.onShowed?.call();
      case 'offerStarted':
        final offerId = args['offerId'] as String?;
        if (offerId != null && offerId.isNotEmpty) wall.onOfferStarted?.call(offerId);
      case 'closed':
        _finish(id!, (w) => w.onClosed?.call());
      case 'failed':
        _finish(
          id!,
          (w) => w.onFailed?.call(
            RewardrailError.fromNative(args['code'] as String?, args['message'] as String?),
          ),
        );
    }
  }

  static void _finish(int id, void Function(_WallCallbacks wall) call) {
    final wall = _wall;
    if (wall == null || wall.id != id) return;
    _wall = null;
    call(wall);
  }

  /// Clears the callback state between tests.
  @visibleForTesting
  static void resetForTesting() {
    _listening = false;
    _lastWallId = 0;
    _wall = null;
  }
}

class _WallCallbacks {
  _WallCallbacks(this.id, this.onShowed, this.onOfferStarted, this.onClosed, this.onFailed);

  final int id;
  final VoidCallback? onShowed;
  final void Function(String offerId)? onOfferStarted;
  final VoidCallback? onClosed;
  final void Function(RewardrailError error)? onFailed;
}
