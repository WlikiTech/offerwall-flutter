# Changelog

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
