# Rewardrail Offerwall — Flutter plugin

Opens the Rewardrail offerwall in your Flutter app on Android and iOS. A thin layer over the native Rewardrail SDKs
(Android `com.rewardrail:offerwall`, iOS `RewardrailOfferwall`), which do the work. Android 6.0 (API 23) or later,
iOS 14 or later, Flutter 3.32 / Dart 3.8 or later.

Full documentation: https://offer.trackopia.in/docs

## 1. Add it

The plugin is not on pub.dev; take it from its git repository:

```yaml
# pubspec.yaml
dependencies:
  rewardrail_offerwall:
    git:
      url: https://github.com/WlikiTech/offerwall-flutter.git
      ref: 0.2.0
```

**Android.** In `android/app/build.gradle(.kts)` set `minSdk = 23` (or higher). The plugin brings the native SDK from
Rewardrail's Maven repository (`https://offer.trackopia.in/maven`); nothing to add.

**iOS.** The native SDK is not on CocoaPods trunk, so tell CocoaPods where it is. In `ios/Podfile`:

```ruby
platform :ios, '14.0'

target 'Runner' do
  use_frameworks!
  pod 'RewardrailOfferwall', :git => 'https://github.com/WlikiTech/offerwall-ios.git', :tag => '0.2.0'
  flutter_install_all_ios_pods File.dirname(File.realpath(__FILE__))
  # ...
end
```

Then run `pod install` in `ios/`. In Xcode, set the Runner target's minimum deployment to iOS 14.0.

## 2. Start it once

```dart
import 'package:rewardrail_offerwall/rewardrail_offerwall.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Rewardrail.init(
    'pk_…',                                         // Apps & pages › your app › Keys
    options: const OfferwallOptions(
      fullscreen: false,
      loaderBackgroundColor: Color(0xFF101828),
      loaderLogo: 'logo',                           // Android res/drawable/logo.png, iOS Assets.xcassets "logo"
    ),
  );
  runApp(const MyApp());
}
```

If you registered the Android and iOS apps separately in the panel, pass each platform's own placement key
(`Platform.isIOS ? 'pk_ios…' : 'pk_android…'`). `init` throws a `RewardrailError` (`invalidConfig`) when the key is
empty or the loader logo is not in the app.

`loaderLogo` names a **native** image, not a Flutter asset, because the loader is drawn natively. Add an image with
the same name on both platforms.

## 3. Open the offerwall

Your server signs the user (the app secret must never be inside the app):

```
signature = HMAC-SHA256( placementKey + "|" + userId + "|" + timestamp , appSecret )   // lowercase hex
```

A signature is good for 15 minutes, so ask your server for a fresh one when the user taps "Earn coins":

```dart
Future<void> openOfferwall() async {
  final link = await myApi.rewardrailLink();        // { userId, timestamp, signature } from your server
  try {
    await Rewardrail.setUser(link.userId, link.timestamp, link.signature);
  } on RewardrailError catch (e) {
    debugPrint('Rewardrail: $e');                   // invalidUserLink: bad user id or signature format
    return;
  }
  await Rewardrail.showOfferwall(
    onShowed: () {},
    onOfferStarted: (offerId) {},
    onClosed: refreshCoinsFromServer,
    onFailed: (error) => debugPrint('Rewardrail: $error'),
  );
}
```

Every callback is optional. Problems while opening come back in `onFailed`, never as exceptions. Only one offerwall
is open at a time; a new `showOfferwall` replaces the previous callbacks. `error.code` is a `RewardrailErrorCode`:

| Code | Meaning |
| --- | --- |
| `notInitialized` | `Rewardrail.init` was not called. |
| `invalidConfig` | Empty placement key, endpoint not https, unknown loader logo, or an advertising id that is not a UUID. |
| `noUser` | `Rewardrail.setUser` was not called. |
| `invalidUserLink` | User id empty or over 120 characters, or the signature is not 64 hex characters. |
| `badSignature` | The link is not signed with this app's secret, or is older than 15 minutes. |
| `notLive` | The app is not live on Rewardrail yet (or was paused). |
| `network` | No internet, or Rewardrail could not be reached. |
| `rateLimited` | Too many opens in a short time. |
| `server` | Rewardrail answered with an error. |
| `webviewUnavailable` | Android only: the device has no working WebView. |
| `noPresenter` | No activity or view controller to open from (for example, the app is in the background). |
| `unknown` | A code this plugin version does not know. |

`error.message` says why, in words you can log.

### A placement's own wall, a language, your own values

Each placement can have a wall of its own (Apps & pages › your app › Wall builder). Say which one to open, and
optionally the language and up to five values of your own that come back in the reward callback as `{sub1}`…`{sub5}`.
A placement without a wall of its own shows your default wall.

```dart
await Rewardrail.showOfferwall(
  placement: 'games',              // letters, numbers, - and _ (up to 40)
  language: 'hi',                  // en, hi, mr, bn, ta, te, es, pt_BR, fr, de, id, tr; else your app's setting, else the phone's
  subs: {1: 'home_banner'},        // sub1…sub5, up to 100 characters each
  onClosed: refreshCoinsFromServer,
);
```

A value the server would refuse comes back in `onFailed` with `RewardrailErrorCode.invalidConfig`.

## 4. Rewards

Rewards go **to your server**, by the reward callback you set in the panel (Apps & pages › your app › Callback).
Add coins there, never in the app. Refresh the user's balance in `onClosed`.

## Advertising ID (optional)

Sending the advertising ID gives better fraud checks and higher payouts on some offers. Rewardrail's server keeps
only a hash of it.

**Android.** The SDK never adds the `AD_ID` permission. Add `com.google.android.gms:play-services-ads-identifier` to
`android/app/build.gradle(.kts)`, and after the user agrees on your consent screen pass
`OfferwallOptions(advertisingIdConsent: true)` to `init`, or call `Rewardrail.setAdvertisingIdConsent(true)` later
(after `init`).

**iOS.** The SDK never reads the IDFA and does not link AdSupport. Show your App Tracking Transparency prompt (with
a plugin of your choice), and when the user taps Allow pass the IDFA:

```dart
await Rewardrail.setAdvertisingId(idfa);   // a UUID string; null when the user takes it back
```

Each of these calls does nothing on the other platform, so no platform check is needed.

## App Attest (iOS, recommended)

In Xcode: Runner › Signing & Capabilities › **+ Capability › App Attest**. Each install then proves to Rewardrail,
through Apple, that it is your real app on a real iPhone. Without it the offerwall still works and the check shows
"not checked" (no penalty). Your panel's bundle id must match the app.

## What the SDK sends

The plugin itself collects nothing: it passes calls to the native SDKs. Their full lists, with the answers for the
Play Store Data safety form and the App Store privacy details, are in the Android and iOS SDK documentation at
https://offer.trackopia.in/docs. In short:

- **Android:** model, manufacturer, Android version, language, time zone, screen size, yes/no device checks, SIM and
  network country, the installing store, and a Play Integrity verdict. Never IMEI, serial number, MAC address, phone
  number, Android ID, accounts, location or the list of installed apps.
- **iOS:** model, iOS version, language, time zone, screen size, your app's bundle id, version and Team ID, how the
  app was installed, yes/no device checks, and the App Attest proof. Never IDFV, IDFA (unless you pass it), serial
  number, phone number, location, contacts or the list of apps. The iOS SDK ships its own privacy manifest.

Checks never block a user: they only mark clicks for review.

## Working on the plugin

```
cd sdk/flutter
flutter analyze
flutter test                                    # Dart API and channel tests (mocked platform)
```

The example uses the native SDKs from this repository instead of Rewardrail's Maven repository and the public iOS
repository:

- **Android:** `example/android/gradle.properties` sets
  `rewardrail.localMavenRepo=../../../android/offerwall/build/repo`. Publish the Android SDK there first:
  ```
  cd sdk/android && ./gradlew :offerwall:publishReleasePublicationToLocalRepository
  cd ../flutter/example && flutter build apk --debug
  ```
  Any app can do the same while the SDK is unreleased: set `rewardrail.localMavenRepo` (absolute, or relative to the
  app's `android/` folder) in its `android/gradle.properties`. That repository is then the only one asked for
  `com.rewardrail` artifacts.
- **iOS:** `example/ios/Podfile` has `pod 'RewardrailOfferwall', :path => '../../../ios'`.
  ```
  cd sdk/flutter/example && flutter build ios --simulator --no-codesign
  ```

The example reads the endpoint, placement key and app secret from `example/rewardrail.local.json` (never committed;
copy `rewardrail.local.example.json`) and signs in the app **only because it is a demo**:

```
cd sdk/flutter/example
flutter run --dart-define-from-file=rewardrail.local.json
```

A local server is `http://10.0.2.2:8200` from the Android emulator and `http://127.0.0.1:8200` from the iOS
simulator. For a local server set `TRACKING_LOCAL_COUNTRY=IN` in the Laravel `.env` (local only), otherwise
India-only offers are hidden.

Before a release: bump the version in `pubspec.yaml`, `Rewardrail.version` (`lib/src/rewardrail.dart`), the podspec
and `android/build.gradle`; keep the native dependency versions in step with the native SDKs; update `CHANGELOG.md`;
and remove `publish_to: none` from `pubspec.yaml` only when publishing.
