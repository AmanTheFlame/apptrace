import Flutter
import UIKit

public class AppTraceFlutterPlugin: NSObject, FlutterPlugin {
    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(name: "com.apptrace/flutter", binaryMessenger: registrar.messenger())
        let instance = AppTraceFlutterPlugin()
        registrar.addMethodCallDelegate(instance, channel: channel)
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        Task { @MainActor in
            switch call.method {
            case "start":
                AppTrace.start()
                result(nil)
            case "logEvent":
                if let args = call.arguments as? [String: Any],
                   let title = args["title"] as? String {
                    let subtitle = args["subtitle"] as? String ?? ""
                    let meta = args["meta"] as? String ?? "Analytics"
                    AppTrace.logEvent(title: title, subtitle: subtitle, meta: meta)
                }
                result(nil)
            case "openInspector":
                AppTrace.openInspector()
                result(nil)
            case "showFloatingBubble":
                AppTrace.showFloatingBubble()
                result(nil)
            default:
                result(FlutterMethodNotImplemented)
            }
        }
    }
}
