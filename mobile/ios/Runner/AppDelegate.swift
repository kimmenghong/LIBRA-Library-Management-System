import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, UIDocumentPickerDelegate {
  private var photoResult: FlutterResult?
  private let maxPhotoBytes = 12 * 1024 * 1024

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    let launched = super.application(application, didFinishLaunchingWithOptions: launchOptions)
    if let controller = window?.rootViewController as? FlutterViewController {
      let channel = FlutterMethodChannel(name: "org.libra.libra/profile_photo",
                                         binaryMessenger: controller.binaryMessenger)
      channel.setMethodCallHandler { [weak self, weak controller] call, result in
        guard call.method == "chooseImage" else { result(FlutterMethodNotImplemented); return }
        guard let owner = self, let controller = controller else {
          result(FlutterError(code: "picker_unavailable", message: "Could not open the photo picker.", details: nil))
          return
        }
        guard owner.photoResult == nil else {
          result(FlutterError(code: "busy", message: "A photo dialog is already open.", details: nil))
          return
        }
        let picker = UIDocumentPickerViewController(documentTypes: ["public.jpeg", "public.png"], in: .import)
        picker.delegate = owner
        picker.allowsMultipleSelection = false
        owner.photoResult = result
        controller.present(picker, animated: true)
      }
    }
    return launched
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    let callback = photoResult
    photoResult = nil
    callback?(nil)
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    let callback = photoResult
    photoResult = nil
    guard let result = callback, let url = urls.first else { callback?(nil); return }
    let limit = maxPhotoBytes
    DispatchQueue.global(qos: .userInitiated).async {
      let scoped = url.startAccessingSecurityScopedResource()
      defer { if scoped { url.stopAccessingSecurityScopedResource() } }
      do {
        let file = try FileHandle(forReadingFrom: url)
        defer { file.closeFile() }
        let body = file.readData(ofLength: limit + 1)
        if body.count > limit {
          DispatchQueue.main.async {
            result(FlutterError(code: "too_large", message: "Choose an image under 12 MB.", details: nil))
          }
        } else {
          DispatchQueue.main.async { result(FlutterStandardTypedData(bytes: body)) }
        }
      } catch {
        DispatchQueue.main.async {
          result(FlutterError(code: "read_failed", message: "Could not read this image.", details: nil))
        }
      }
    }
  }
}
