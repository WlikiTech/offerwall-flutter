/// Test values for the example, from rewardrail.local.json (never committed):
///
///     flutter run --dart-define-from-file=rewardrail.local.json
///
/// See rewardrail.local.example.json. The app secret is here ONLY because this
/// is a demo that signs the user itself. A real app gets the signature from its
/// own server and never contains the secret.
abstract final class DemoConfig {
  /// Empty: Rewardrail's production server. For a local server:
  /// Android emulator http://10.0.2.2:8200, iOS simulator http://127.0.0.1:8200.
  static const endpoint = String.fromEnvironment('RR_ENDPOINT');
  static const placementKey = String.fromEnvironment('RR_PLACEMENT_KEY');
  static const secret = String.fromEnvironment('RR_SECRET');
}
