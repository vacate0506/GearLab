import Cocoa
import FlutterMacOS
import ImageIO

class MainFlutterWindow: NSWindow, NSDraggingDestination {
  private var desktopChannel: FlutterMethodChannel?

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    self.contentViewController = flutterViewController
    self.title = "GearLab"
    self.minSize = NSSize(width: 760, height: 540)

    let desiredSize = NSSize(width: 1360, height: 860)
    if let visibleFrame = self.screen?.visibleFrame ?? NSScreen.main?.visibleFrame {
      let width = min(desiredSize.width, visibleFrame.width)
      let height = min(desiredSize.height, visibleFrame.height)
      let origin = NSPoint(
        x: visibleFrame.origin.x + (visibleFrame.width - width) / 2.0,
        y: visibleFrame.origin.y + (visibleFrame.height - height) / 2.0
      )
      self.setFrame(NSRect(origin: origin, size: NSSize(width: width, height: height)), display: true)
    } else {
      self.setFrame(NSRect(origin: self.frame.origin, size: desiredSize), display: true)
    }

    RegisterGeneratedPlugins(registry: flutterViewController)
    installDesktopChannel(messenger: flutterViewController.engine.binaryMessenger)
    registerForDraggedTypes([.fileURL])

    super.awakeFromNib()
  }

  private func installDesktopChannel(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "gearlab/drag_drop",
      binaryMessenger: messenger
    )
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else {
        result(false)
        return
      }
      switch call.method {
      case "setDarkMode":
        let dark = (call.arguments as? Bool) ?? false
        DispatchQueue.main.async {
          self.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        }
        result(nil)
      case "encodeJpgFromRawFile":
        guard
          let args = call.arguments as? [String: Any],
          let rawPath = args["rawPath"] as? String,
          let outPath = args["path"] as? String,
          let width = args["width"] as? Int,
          let height = args["height"] as? Int,
          let quality = args["quality"] as? Int,
          width > 0,
          height > 0
        else {
          result(false)
          return
        }
        DispatchQueue.global(qos: .userInitiated).async {
          let ok = MainFlutterWindow.encodeRgbaRawFileToJpg(
            rawPath: rawPath,
            outPath: outPath,
            width: width,
            height: height,
            quality: quality
          )
          DispatchQueue.main.async {
            result(ok)
          }
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    self.desktopChannel = channel
  }

  private static func encodeRgbaRawFileToJpg(
    rawPath: String,
    outPath: String,
    width: Int,
    height: Int,
    quality: Int
  ) -> Bool {
    guard let data = try? Data(contentsOf: URL(fileURLWithPath: rawPath)) else {
      return false
    }
    let bytesPerRow = width * 4
    let expectedBytes = bytesPerRow * height
    guard data.count >= expectedBytes else { return false }

    guard
      let provider = CGDataProvider(data: data as CFData),
      let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
      let cgImage = CGImage(
        width: width,
        height: height,
        bitsPerComponent: 8,
        bitsPerPixel: 32,
        bytesPerRow: bytesPerRow,
        space: colorSpace,
        bitmapInfo: CGBitmapInfo(
          rawValue: CGImageAlphaInfo.noneSkipLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
        ),
        provider: provider,
        decode: nil,
        shouldInterpolate: false,
        intent: .defaultIntent
      )
    else {
      return false
    }

    let outUrl = URL(fileURLWithPath: outPath)
    guard let destination = CGImageDestinationCreateWithURL(
      outUrl as CFURL,
      "public.jpeg" as CFString,
      1,
      nil
    ) else {
      return false
    }
    let clampedQuality = max(0.01, min(1.0, Double(quality) / 100.0))
    let options: [CFString: Any] = [
      kCGImageDestinationLossyCompressionQuality: clampedQuality,
    ]
    CGImageDestinationAddImage(destination, cgImage, options as CFDictionary)
    return CGImageDestinationFinalize(destination)
  }

  func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
    let pasteboard = sender.draggingPasteboard
    if pasteboard.canReadObject(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) {
      return .copy
    }
    return []
  }

  func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
    let pasteboard = sender.draggingPasteboard
    guard
      let urls = pasteboard.readObjects(
        forClasses: [NSURL.self],
        options: [.urlReadingFileURLsOnly: true]
      ) as? [URL],
      !urls.isEmpty
    else {
      return false
    }
    let paths = urls.map { $0.path }.filter { !$0.isEmpty }
    guard !paths.isEmpty else { return false }
    desktopChannel?.invokeMethod("drop", arguments: paths)
    return true
  }
}
