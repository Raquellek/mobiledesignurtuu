import Flutter
import UIKit
import UniformTypeIdentifiers

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, UIDocumentPickerDelegate {
  private var pendingFile: FlutterResult?

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "OrtooDevice") else { return }
    let channel = FlutterMethodChannel(name: "ortoo.community/device", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else {
        result(FlutterError(code: "unavailable", message: nil, details: nil))
        return
      }
      switch call.method {
      case "loadTheme":
        result(UserDefaults.standard.string(forKey: "ortooTheme"))
      case "saveTheme":
        UserDefaults.standard.set(call.arguments as? String, forKey: "ortooTheme")
        result(nil)
      case "pickFile":
        guard pendingFile == nil, let controller = registrar.viewController else {
          result(FlutterError(code: "picker", message: nil, details: nil))
          return
        }
        pendingFile = result
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.data], asCopy: true)
        picker.delegate = self
        controller.present(picker, animated: true)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    pendingFile?(nil)
    pendingFile = nil
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    guard let result = pendingFile else { return }
    pendingFile = nil
    guard let url = urls.first else { result(nil); return }
    DispatchQueue.global(qos: .userInitiated).async {
      let output: Any
      do {
        let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
        if size > 20 * 1024 * 1024 {
          output = FlutterError(code: "tooLarge", message: nil, details: nil)
        } else {
          let contents = try Data(contentsOf: url)
          output = ["name": url.lastPathComponent, "bytes": FlutterStandardTypedData(bytes: contents)]
        }
      } catch {
        output = FlutterError(code: "read", message: error.localizedDescription, details: nil)
      }
      DispatchQueue.main.async { result(output) }
    }
  }
}
