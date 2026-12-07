import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rewardrail_offerwall/rewardrail_offerwall.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const channel = Rewardrail.channel;
  const signature = 'aa11bb22cc33dd44ee55ff6600778899aa11bb22cc33dd44ee55ff6600778899';

  late List<MethodCall> calls;
  PlatformException? failWith;

  setUp(() {
    Rewardrail.resetForTesting();
    calls = <MethodCall>[];
    failWith = null;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (failWith != null) throw failWith!;
      if (call.method == 'isInitialized') return true;
      return null;
    });
  });

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  /// Sends an event as the native side would.
  Future<void> nativeEvent(Map<String, Object?> payload) async {
    final data = const StandardMethodCodec().encodeMethodCall(MethodCall('onEvent', payload));
    await messenger.handlePlatformMessage(channel.name, data, (_) {});
  }

  group('init', () {
    test('sends the placement key and default options', () async {
      await Rewardrail.init('pk_test');
      expect(calls.single.method, 'init');
      expect(calls.single.arguments, <String, Object?>{
        'placementKey': 'pk_test',
        'fullscreen': false,
        'loaderBackgroundColor': null,
        'loaderLogo': null,
        'advertisingIdConsent': false,
        'endpoint': null,
      });
    });

    test('sends every option, the colour as ARGB', () async {
      await Rewardrail.init(
        'pk_test',
        options: const OfferwallOptions(
          fullscreen: true,
          loaderBackgroundColor: Color(0xFF101828),
          loaderLogo: 'logo',
          advertisingIdConsent: true,
          endpoint: 'https://test.example.com',
        ),
      );
      final args = calls.single.arguments as Map;
      expect(args['fullscreen'], true);
      expect(args['loaderBackgroundColor'], 0xFF101828);
      expect(args['loaderLogo'], 'logo');
      expect(args['advertisingIdConsent'], true);
      expect(args['endpoint'], 'https://test.example.com');
    });

    test('a native config error becomes a RewardrailError', () async {
      failWith = PlatformException(code: 'INVALID_CONFIG', message: 'the placement key is empty.');
      await expectLater(
        Rewardrail.init(''),
        throwsA(const RewardrailError(RewardrailErrorCode.invalidConfig, 'the placement key is empty.')),
      );
    });
  });

  test('isInitialized returns the native answer', () async {
    expect(await Rewardrail.isInitialized(), isTrue);
  });

  group('setUser', () {
    test('sends user id, timestamp and signature', () async {
      await Rewardrail.setUser('user-1', 1764800000, signature);
      expect(calls.single.method, 'setUser');
      expect(calls.single.arguments, <String, Object?>{
        'userId': 'user-1',
        'timestamp': 1764800000,
        'signature': signature,
      });
    });

    test('an invalid link from iOS becomes invalidUserLink', () async {
      failWith = PlatformException(code: 'invalidUserLink', message: 'signature must be 64 hex characters (HMAC-SHA256).');
      await expectLater(
        Rewardrail.setUser('user-1', 1, 'nope'),
        throwsA(isA<RewardrailError>().having((e) => e.code, 'code', RewardrailErrorCode.invalidUserLink)),
      );
    });
  });

  test('advertising id calls reach the platform', () async {
    await Rewardrail.setAdvertisingIdConsent(true);
    await Rewardrail.setAdvertisingId('E621E1F8-C36C-495A-93FC-0C247A3E6E5F');
    await Rewardrail.setAdvertisingId(null);
    expect(calls.map((c) => c.method), ['setAdvertisingIdConsent', 'setAdvertisingId', 'setAdvertisingId']);
    expect(calls[0].arguments, {'granted': true});
    expect(calls[1].arguments, {'idfa': 'E621E1F8-C36C-495A-93FC-0C247A3E6E5F'});
    expect(calls[2].arguments, {'idfa': null});
  });

  group('showOfferwall', () {
    test('routes native events to the callbacks', () async {
      final events = <String>[];
      await Rewardrail.showOfferwall(
        onShowed: () => events.add('showed'),
        onOfferStarted: (id) => events.add('offer $id'),
        onClosed: () => events.add('closed'),
        onFailed: (e) => events.add('failed'),
      );
      final id = (calls.single.arguments as Map)['id'];
      expect(calls.single.method, 'showOfferwall');

      await nativeEvent({'id': id, 'event': 'showed'});
      await nativeEvent({'id': id, 'event': 'offerStarted', 'offerId': '42'});
      await nativeEvent({'id': id, 'event': 'closed'});
      await nativeEvent({'id': id, 'event': 'closed'}); // after close: ignored

      expect(events, ['showed', 'offer 42', 'closed']);
    });

    test('sends a placement, a language and subs only when given', () async {
      await Rewardrail.showOfferwall();
      expect((calls.last.arguments as Map).keys, ['id']);

      await Rewardrail.showOfferwall(placement: 'games', language: 'hi', subs: {1: 'home_banner', 3: 'x'});
      final args = calls.last.arguments as Map;
      expect(args['placement'], 'games');
      expect(args['language'], 'hi');
      expect(args['subs'], {'sub1': 'home_banner', 'sub3': 'x'});
    });

    test('maps Android and iOS failure codes', () async {
      final cases = <String, RewardrailErrorCode>{
        'NOT_INITIALIZED': RewardrailErrorCode.notInitialized,
        'BAD_SIGNATURE': RewardrailErrorCode.badSignature,
        'badSignature': RewardrailErrorCode.badSignature,
        'NOT_LIVE': RewardrailErrorCode.notLive,
        'rateLimited': RewardrailErrorCode.rateLimited,
        'WEBVIEW_UNAVAILABLE': RewardrailErrorCode.webviewUnavailable,
        'noPresenter': RewardrailErrorCode.noPresenter,
        'SOMETHING_NEW': RewardrailErrorCode.unknown,
      };
      for (final entry in cases.entries) {
        RewardrailError? got;
        await Rewardrail.showOfferwall(onFailed: (e) => got = e);
        final id = (calls.last.arguments as Map)['id'];
        await nativeEvent({'id': id, 'event': 'failed', 'code': entry.key, 'message': 'why'});
        expect(got, RewardrailError(entry.value, 'why'), reason: entry.key);
      }
    });

    test('events from an earlier offerwall are ignored', () async {
      var firstClosed = false;
      var secondClosed = false;
      await Rewardrail.showOfferwall(onClosed: () => firstClosed = true);
      final firstId = (calls.last.arguments as Map)['id'];
      await Rewardrail.showOfferwall(onClosed: () => secondClosed = true);
      final secondId = (calls.last.arguments as Map)['id'];
      expect(secondId, isNot(firstId));

      await nativeEvent({'id': firstId, 'event': 'closed'});
      expect(firstClosed, isFalse);
      expect(secondClosed, isFalse);

      await nativeEvent({'id': secondId, 'event': 'closed'});
      expect(secondClosed, isTrue);
    });

    test('an empty offer id is not reported', () async {
      final offers = <String>[];
      await Rewardrail.showOfferwall(onOfferStarted: offers.add);
      final id = (calls.last.arguments as Map)['id'];
      await nativeEvent({'id': id, 'event': 'offerStarted', 'offerId': ''});
      expect(offers, isEmpty);
    });

    test('a platform exception comes back in onFailed, not as a throw', () async {
      failWith = PlatformException(code: 'server', message: 'down');
      RewardrailError? got;
      await Rewardrail.showOfferwall(onFailed: (e) => got = e);
      expect(got, const RewardrailError(RewardrailErrorCode.server, 'down'));
    });

    test('a missing plugin comes back in onFailed', () async {
      messenger.setMockMethodCallHandler(channel, null);
      RewardrailError? got;
      await Rewardrail.showOfferwall(onFailed: (e) => got = e);
      expect(got?.code, RewardrailErrorCode.unknown);
    });
  });

  test('RewardrailError prints code and message', () {
    expect(
      const RewardrailError(RewardrailErrorCode.network, 'offline').toString(),
      'RewardrailError(network: offline)',
    );
  });
}
