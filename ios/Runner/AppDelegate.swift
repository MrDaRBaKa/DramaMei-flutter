import Flutter
import UIKit
import Security

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    let launched = super.application(application, didFinishLaunchingWithOptions: launchOptions)
    if let controller = window?.rootViewController as? FlutterViewController {
      let channel = FlutterMethodChannel(name: "dramamei/secure-session", binaryMessenger: controller.binaryMessenger)
      channel.setMethodCallHandler { call, result in
        guard let args = call.arguments as? [String: Any], let namespace = args["namespace"] as? String else {
          result(FlutterError(code: "SECURE_STORAGE", message: "Invalid namespace", details: nil)); return
        }
        let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
          kSecAttrService as String: "dramamei.api.session", kSecAttrAccount as String: namespace]
        var status: OSStatus = errSecSuccess
        var answer: String? = nil
        switch call.method {
        case "read":
          var search = query
          search[kSecReturnData as String] = true
          search[kSecMatchLimit as String] = kSecMatchLimitOne
          var item: CFTypeRef?
          status = SecItemCopyMatching(search as CFDictionary, &item)
          if status == errSecSuccess, let data = item as? Data { answer = String(data: data, encoding: .utf8) }
        case "write":
          guard let value = args["value"] as? String else { result(FlutterError(code: "SECURE_STORAGE", message: "Invalid value", details: nil)); return }
          let attributes: [String: Any] = [kSecValueData as String: Data(value.utf8), kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly]
          status = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
          if status == errSecItemNotFound { status = SecItemAdd(query.merging(attributes) { _, new in new } as CFDictionary, nil) }
        case "clear": status = SecItemDelete(query as CFDictionary)
        default: result(FlutterMethodNotImplemented); return
        }
        if status == errSecSuccess || (status == errSecItemNotFound && call.method != "write") { result(answer) }
        else { result(FlutterError(code: "SECURE_STORAGE", message: "Secure session storage unavailable", details: nil)) }
      }
    }
    return launched
  }
}
