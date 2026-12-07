# Changelog

## 0.2.0

- `showOfferwall(placement:, language:, subs:)`: open a placement's own wall (designed in the Wall builder), in a
  chosen language, with up to five values of your own for the reward callback (`{sub1}`…`{sub5}`). All optional; a
  value the server would refuse comes back in `onFailed` with `invalidConfig`.
- Native SDKs: Android `com.rewardrail:offerwall:0.2.0`, iOS `RewardrailOfferwall` 0.2.0.
- The loading screen follows the wall: after a placement's wall has opened once on a phone, the next loading screen
  shows that wall's background and a spinner in its brand colour. A loader colour set in your code still wins.

## 0.1.2

- Android: native SDK `com.rewardrail:offerwall:0.1.1`, which checks the device with Google Play Integrity under
  Rewardrail's Google Cloud project. No change to the API.

## 0.1.1

- Install from git (`url: https://github.com/WlikiTech/offerwall-flutter.git`, `ref: 0.1.1`).
- Android: the native SDK `com.rewardrail:offerwall:0.1.0` comes from Rewardrail's Maven repository
  (`https://offer.trackopia.in/maven`), added by the plugin. No change to the API.

## 0.1.0

First release.

- `Rewardrail.init(placementKey, options:)` with fullscreen, loader background colour, loader logo, test endpoint
  and (Android) Advertising ID consent.
- `Rewardrail.setUser(userId, timestamp, signature)` for a user link signed by your server.
- `Rewardrail.showOfferwall(onShowed:, onOfferStarted:, onClosed:, onFailed:)`.
- `Rewardrail.setAdvertisingIdConsent` (Android) and `Rewardrail.setAdvertisingId` (iOS).
- `RewardrailError` with a `RewardrailErrorCode` mapped from the Android and iOS SDK errors.
- Built on the Rewardrail Android SDK `com.rewardrail:offerwall:0.1.0` and iOS SDK `RewardrailOfferwall` 0.1.0.
