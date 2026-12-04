# Changelog

## 0.1.0

First release.

- `Rewardrail.init(placementKey, options:)` with fullscreen, loader background colour, loader logo, test endpoint
  and (Android) Advertising ID consent.
- `Rewardrail.setUser(userId, timestamp, signature)` for a user link signed by your server.
- `Rewardrail.showOfferwall(onShowed:, onOfferStarted:, onClosed:, onFailed:)`.
- `Rewardrail.setAdvertisingIdConsent` (Android) and `Rewardrail.setAdvertisingId` (iOS).
- `RewardrailError` with a `RewardrailErrorCode` mapped from the Android and iOS SDK errors.
- Built on the Rewardrail Android SDK `com.rewardrail:offerwall:0.1.0` and iOS SDK `RewardrailOfferwall` 0.1.0.
