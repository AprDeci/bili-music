import Cocoa
import FlutterMacOS
import Sparkle

final class SparkleManager: NSObject, SPUUpdaterDelegate {
  private lazy var controller = SPUStandardUpdaterController(
    startingUpdater: false, updaterDelegate: self, userDriverDelegate: nil)
  private var started = false
  private var feed: URL?
  private var download: URL?
  private var pending: FlutterResult?

  private var configured: Bool {
    guard let key = Bundle.main.object(forInfoDictionaryKey: "SUPublicEDKey") as? String else {
      return false
    }
    return Data(base64Encoded: key)?.count == 32
  }

  func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "bilimusic/sparkle", binaryMessenger: messenger)
    channel.setMethodCallHandler { [self] call, result in
      if call.method == "isConfigured" {
        result(configured)
        return
      }
      guard call.method == "checkForUpdates" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard pending == nil else {
        result(FlutterError(code: "busy", message: "更新正在进行中", details: nil))
        return
      }
      guard configured,
            let args = call.arguments as? [String: String],
            let feedURL = URL(string: args["feed"] ?? ""), feedURL.scheme == "https",
            let downloadURL = URL(string: args["download"] ?? ""), downloadURL.scheme == "https" else {
        result(FlutterError(code: "unavailable", message: "未配置自动更新", details: nil))
        return
      }
      feed = feedURL
      download = downloadURL
      let updater = controller.updater
      do {
        if !started {
          try updater.start()
          started = true
        }
        guard updater.canCheckForUpdates else {
          result(FlutterError(code: "busy", message: "更新正在进行中", details: nil))
          return
        }
        pending = result
        updater.checkForUpdates()
      } catch {
        result(FlutterError(code: "startup", message: error.localizedDescription, details: nil))
      }
    }
  }

  func feedURLString(for updater: SPUUpdater) -> String? {
    feed?.absoluteString
  }

  func updater(_ updater: SPUUpdater, willDownloadUpdate item: SUAppcastItem,
               with request: NSMutableURLRequest) {
    if let download, download.lastPathComponent == request.url?.lastPathComponent {
      request.url = download
    }
  }

  func updater(_ updater: SPUUpdater, didFinishUpdateCycleFor updateCheck: SPUUpdateCheck,
               error: Error?) {
    let completion = pending
    pending = nil
    if let error = error as NSError?,
       !(error.domain == SUSparkleErrorDomain && error.code == SUError.installationCanceledError.rawValue) {
      completion?(FlutterError(code: "update", message: error.localizedDescription, details: nil))
    } else {
      completion?(nil)
    }
  }
}
