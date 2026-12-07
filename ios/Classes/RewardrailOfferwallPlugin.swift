import Flutter
import RewardrailOfferwall
import UIKit

/// Bridges the Dart API (package:rewardrail_offerwall) to the Rewardrail iOS SDK.
/// Errors use the SDK's RewardrailError.Code raw values (e.g. "badSignature"); the Dart side maps them.
public class RewardrailOfferwallPlugin: NSObject, FlutterPlugin {
  private let channel: FlutterMethodChannel
  /// The SDK holds its delegate weakly, so the plugin keeps the current one alive.
  private var wallDelegate: WallDelegate?

  init(channel: FlutterMethodChannel) {
    self.channel = channel
  }

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "com.rewardrail/offerwall", binaryMessenger: registrar.messenger())
    let instance = RewardrailOfferwallPlugin(channel: channel)
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "init":
      initialize(args, result: result)
    case "isInitialized":
      result(Rewardrail.isInitialized)
    case "setUser":
      setUser(args, result: result)
    case "setAdvertisingIdConsent":
      result(nil)  // Android only: on iOS the app passes the IDFA itself
    case "setAdvertisingId":
      setAdvertisingId(args, result: result)
    case "showOfferwall":
      showOfferwall(args, result: result)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func initialize(_ args: [String: Any], result: @escaping FlutterResult) {
    let key = args["placementKey"] as? String ?? ""
    let endpoint = (args["endpoint"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? Rewardrail.defaultEndpoint
    var config = OfferwallConfig(placementKey: key, endpoint: endpoint)
    config.fullscreen = args["fullscreen"] as? Bool ?? false
    if let argb = (args["loaderBackgroundColor"] as? NSNumber)?.uint32Value {
      config.loaderBackgroundColor = UIColor(
        red: CGFloat((argb >> 16) & 0xFF) / 255,
        green: CGFloat((argb >> 8) & 0xFF) / 255,
        blue: CGFloat(argb & 0xFF) / 255,
        alpha: CGFloat((argb >> 24) & 0xFF) / 255
      )
    }
    if let name = args["loaderLogo"] as? String, !name.isEmpty {
      guard let logo = UIImage(named: name) else {
        result(FlutterError(code: "invalidConfig", message: "No image named \"\(name)\" in the app's asset catalog (loaderLogo).", details: nil))
        return
      }
      config.loaderLogo = logo
    }
    do {
      try Rewardrail.initialize(config)
      result(nil)
    } catch {
      result(Self.flutterError(error, fallback: "invalidConfig"))
    }
  }

  private func setUser(_ args: [String: Any], result: @escaping FlutterResult) {
    guard let timestamp = (args["timestamp"] as? NSNumber)?.int64Value else {
      result(FlutterError(code: "invalidUserLink", message: "timestamp is missing.", details: nil))
      return
    }
    do {
      let link = try UserLink(
        userId: args["userId"] as? String ?? "",
        timestamp: timestamp,
        signature: args["signature"] as? String ?? ""
      )
      Rewardrail.setUser(link)
      result(nil)
    } catch {
      result(Self.flutterError(error, fallback: "invalidUserLink"))
    }
  }

  private func setAdvertisingId(_ args: [String: Any], result: @escaping FlutterResult) {
    guard let text = args["idfa"] as? String, !text.isEmpty else {
      Rewardrail.setAdvertisingId(nil)
      result(nil)
      return
    }
    guard let idfa = UUID(uuidString: text) else {
      result(FlutterError(code: "invalidConfig", message: "The advertising id must be a UUID string.", details: nil))
      return
    }
    Rewardrail.setAdvertisingId(idfa)
    result(nil)
  }

  private func showOfferwall(_ args: [String: Any], result: @escaping FlutterResult) {
    let id = (args["id"] as? NSNumber)?.intValue ?? 0
    result(nil)
    let delegate = WallDelegate(id: id, channel: channel)
    guard let presenter = Self.topViewController() else {
      delegate.send("failed", ["code": "noPresenter", "message": "There is no view controller to open the offerwall from."])
      return
    }
    let options: OfferwallOptions
    do {
      var subs: [Int: String] = [:]
      for (k, v) in (args["subs"] as? [String: String]) ?? [:] { subs[Int(k.dropFirst(3)) ?? 0] = v }
      options = try OfferwallOptions(placement: args["placement"] as? String, language: args["language"] as? String, subs: subs)
    } catch let e as RewardrailError {
      delegate.send("failed", ["code": e.code.rawValue, "message": e.message])
      return
    } catch {
      delegate.send("failed", ["code": "invalidConfig", "message": error.localizedDescription])
      return
    }
    wallDelegate = delegate
    Rewardrail.showOfferwall(from: presenter, options: options, delegate: delegate)
  }

  private static func flutterError(_ error: Error, fallback: String) -> FlutterError {
    if let e = error as? RewardrailError {
      return FlutterError(code: e.code.rawValue, message: e.message, details: nil)
    }
    return FlutterError(code: fallback, message: error.localizedDescription, details: nil)
  }

  /// The view controller on top of the app's key window (Flutter's own, or whatever it presented).
  private static func topViewController() -> UIViewController? {
    let windows = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .filter { $0.activationState == .foregroundActive || $0.activationState == .foregroundInactive }
      .flatMap { $0.windows }
    let window = windows.first { $0.isKeyWindow } ?? windows.first
    var top = window?.rootViewController
    while let presented = top?.presentedViewController, !presented.isBeingDismissed {
      top = presented
    }
    return top
  }
}

/// Forwards the SDK's delegate calls to Dart, tagged with the offerwall's id.
private final class WallDelegate: OfferwallDelegate {
  private let id: Int
  private let channel: FlutterMethodChannel

  init(id: Int, channel: FlutterMethodChannel) {
    self.id = id
    self.channel = channel
  }

  func offerwallDidShow() { send("showed") }
  func offerwallDidStartOffer(_ offerId: String) { send("offerStarted", ["offerId": offerId]) }
  func offerwallDidClose() { send("closed") }
  func offerwallDidFail(_ error: RewardrailError) {
    send("failed", ["code": error.code.rawValue, "message": error.message])
  }

  /// The SDK calls its delegate on the main thread, which is where the channel must be used.
  func send(_ event: String, _ extra: [String: Any] = [:]) {
    var payload: [String: Any] = ["id": id, "event": event]
    payload.merge(extra) { _, new in new }
    channel.invokeMethod("onEvent", arguments: payload)
  }
}
