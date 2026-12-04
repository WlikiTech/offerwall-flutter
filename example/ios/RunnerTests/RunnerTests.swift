import Flutter
import UIKit
import XCTest

@testable import rewardrail_offerwall

/// Checks the Swift side of the plugin rejects bad input with the SDK's error codes.
class RunnerTests: XCTestCase {
  private let engine = FlutterEngine(name: "rewardrail-tests")

  private func call(_ method: String, _ args: [String: Any]) -> Any? {
    let channel = FlutterMethodChannel(name: "com.rewardrail/offerwall", binaryMessenger: engine.binaryMessenger)
    let plugin = RewardrailOfferwallPlugin(channel: channel)
    var answer: Any?
    let done = expectation(description: "result")
    plugin.handle(FlutterMethodCall(methodName: method, arguments: args)) { result in
      answer = result
      done.fulfill()
    }
    waitForExpectations(timeout: 1)
    return answer
  }

  func testEmptyPlacementKeyIsInvalidConfig() {
    XCTAssertEqual((call("init", ["placementKey": ""]) as? FlutterError)?.code, "invalidConfig")
  }

  func testBadSignatureIsInvalidUserLink() {
    let error = call("setUser", ["userId": "u1", "timestamp": 1, "signature": "nope"]) as? FlutterError
    XCTAssertEqual(error?.code, "invalidUserLink")
  }

  func testAdvertisingIdMustBeAUUID() {
    XCTAssertEqual((call("setAdvertisingId", ["idfa": "not-a-uuid"]) as? FlutterError)?.code, "invalidConfig")
    XCTAssertNil(call("setAdvertisingId", ["idfa": "E621E1F8-C36C-495A-93FC-0C247A3E6E5F"]))
  }
}
