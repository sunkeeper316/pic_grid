import AVFoundation
import CoreGraphics
import CoreVideo
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var videoExporter: PhotoVideoExporter?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    videoExporter = PhotoVideoExporter(messenger: engineBridge.applicationRegistrar.messenger())
  }
}

private final class PhotoVideoExporter: NSObject, FlutterStreamHandler {
  private struct ClipSpec {
    let path: String
    let animation: String
    let durationMs: Int
    let transitionMs: Int
  }

  private struct FrameTransform {
    let dxFraction: CGFloat
    let dyFraction: CGFloat
    let scale: CGFloat
    let alpha: CGFloat

    static let resting = FrameTransform(dxFraction: 0, dyFraction: 0, scale: 1, alpha: 1)

    static func evaluate(animation: String, rawProgress: CGFloat) -> FrameTransform {
      let t = min(max(rawProgress, 0), 1)
      if t >= 1 { return .resting }

      let inv = 1 - t
      let eased = 1 - inv * inv * inv
      let remaining = 1 - eased

      switch animation {
      case "flyInLeftToRight":
        return FrameTransform(dxFraction: -remaining, dyFraction: 0, scale: 1, alpha: 1)
      case "flyInRightToLeft":
        return FrameTransform(dxFraction: remaining, dyFraction: 0, scale: 1, alpha: 1)
      case "flyInTopToBottom":
        return FrameTransform(dxFraction: 0, dyFraction: -remaining, scale: 1, alpha: 1)
      case "flyInBottomToTop":
        return FrameTransform(dxFraction: 0, dyFraction: remaining, scale: 1, alpha: 1)
      case "zoomIn":
        return FrameTransform(dxFraction: 0, dyFraction: 0, scale: 0.72 + 0.28 * eased, alpha: eased)
      case "zoomOut":
        return FrameTransform(dxFraction: 0, dyFraction: 0, scale: 1.28 - 0.28 * eased, alpha: eased)
      case "none":
        return .resting
      default:
        return FrameTransform(dxFraction: -remaining, dyFraction: 0, scale: 1, alpha: 1)
      }
    }
  }

  private let methodChannel: FlutterMethodChannel
  private let progressChannel: FlutterEventChannel
  private var progressSink: FlutterEventSink?

  init(messenger: FlutterBinaryMessenger) {
    methodChannel = FlutterMethodChannel(
      name: "com.sun.pic_grid/video_exporter",
      binaryMessenger: messenger
    )
    progressChannel = FlutterEventChannel(
      name: "com.sun.pic_grid/video_exporter_progress",
      binaryMessenger: messenger
    )
    super.init()

    progressChannel.setStreamHandler(self)
    methodChannel.setMethodCallHandler { [weak self] call, result in
      guard let self else { return }
      if call.method == "exportSlideshow" {
        self.handleExport(arguments: call.arguments, result: result)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    progressSink = events
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    progressSink = nil
    return nil
  }

  private func emitProgress(_ progress: Double) {
    DispatchQueue.main.async { [weak self] in
      self?.progressSink?(progress)
    }
  }

  private func handleExport(arguments: Any?, result: @escaping FlutterResult) {
    guard
      let args = arguments as? [String: Any],
      let width = args["width"] as? Int,
      let height = args["height"] as? Int,
      let fps = args["fps"] as? Int,
      let rawClips = args["clips"] as? [[String: Any]],
      width > 0, height > 0, fps > 0, !rawClips.isEmpty
    else {
      result(FlutterError(code: "INVALID_ARGS", message: "Invalid export parameters.", details: nil))
      return
    }

    let clips: [ClipSpec] = rawClips.compactMap { item in
      guard
        let path = item["path"] as? String,
        let animation = item["animation"] as? String,
        let durationMs = item["durationMs"] as? Int,
        let transitionMs = item["transitionMs"] as? Int,
        durationMs > 0
      else { return nil }
      return ClipSpec(
        path: path,
        animation: animation,
        durationMs: durationMs,
        transitionMs: max(0, min(transitionMs, durationMs))
      )
    }

    guard !clips.isEmpty else {
      result(FlutterError(code: "EMPTY_CLIPS", message: "No valid clips provided.", details: nil))
      return
    }

    DispatchQueue.global(qos: .userInitiated).async { [weak self] in
      guard let self else { return }
      self.exportVideo(
        clips: clips,
        width: width,
        height: height,
        fps: fps,
        completion: { exportResult in
          DispatchQueue.main.async {
            switch exportResult {
            case .success(let outputPath):
              result(outputPath)
            case .failure(let error):
              result(
                FlutterError(
                  code: "EXPORT_FAILED",
                  message: error.localizedDescription,
                  details: nil
                )
              )
            }
          }
        }
      )
    }
  }

  private func exportVideo(
    clips: [ClipSpec],
    width: Int,
    height: Int,
    fps: Int,
    completion: @escaping (Result<String, Error>) -> Void
  ) {
    let targetSize = CGSize(width: width, height: height)

    // Pre-render each photo once into an aspect-fill, EXIF-normalized CGImage.
    var preparedImages: [CGImage] = []
    preparedImages.reserveCapacity(clips.count)
    for clip in clips {
      guard let prepared = loadAspectFillImage(atPath: clip.path, targetSize: targetSize) else {
        completion(
          .failure(
            NSError(
              domain: "PhotoVideoExporter",
              code: 1,
              userInfo: [NSLocalizedDescriptionKey: "Failed to load image: \(clip.path)"]
            )
          )
        )
        return
      }
      preparedImages.append(prepared)
    }

    let totalDurationMs = clips.reduce(0) { $0 + $1.durationMs }
    let totalFrames = max(1, Int((Double(totalDurationMs) * Double(fps) / 1000.0).rounded()))

    let fileName = "pic_grid_video_\(Int(Date().timeIntervalSince1970 * 1000)).mp4"
    let outputURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
    try? FileManager.default.removeItem(at: outputURL)

    let writer: AVAssetWriter
    do {
      writer = try AVAssetWriter(outputURL: outputURL, fileType: .mp4)
    } catch {
      completion(.failure(error))
      return
    }

    let bitRate = max(2_500_000, width * height * 6)
    let videoSettings: [String: Any] = [
      AVVideoCodecKey: AVVideoCodecType.h264,
      AVVideoWidthKey: width,
      AVVideoHeightKey: height,
      AVVideoCompressionPropertiesKey: [
        AVVideoAverageBitRateKey: bitRate,
        AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
      ],
    ]

    let writerInput = AVAssetWriterInput(mediaType: .video, outputSettings: videoSettings)
    writerInput.expectsMediaDataInRealTime = false

    let bufferAttributes: [String: Any] = [
      kCVPixelBufferPixelFormatTypeKey as String: Int(kCVPixelFormatType_32BGRA),
      kCVPixelBufferWidthKey as String: width,
      kCVPixelBufferHeightKey as String: height,
      kCVPixelBufferCGImageCompatibilityKey as String: true,
      kCVPixelBufferCGBitmapContextCompatibilityKey as String: true,
    ]
    let adaptor = AVAssetWriterInputPixelBufferAdaptor(
      assetWriterInput: writerInput,
      sourcePixelBufferAttributes: bufferAttributes
    )

    guard writer.canAdd(writerInput) else {
      completion(
        .failure(
          NSError(
            domain: "PhotoVideoExporter",
            code: 2,
            userInfo: [NSLocalizedDescriptionKey: "Unable to add video input to AVAssetWriter."]
          )
        )
      )
      return
    }
    writer.add(writerInput)

    guard writer.startWriting() else {
      completion(
        .failure(
          writer.error ?? NSError(
            domain: "PhotoVideoExporter",
            code: 3,
            userInfo: [NSLocalizedDescriptionKey: "AVAssetWriter failed to start."]
          )
        )
      )
      return
    }
    writer.startSession(atSourceTime: .zero)

    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let bitmapInfo = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue
    let encodingQueue = DispatchQueue(label: "com.sun.pic_grid.video_export.ios")

    var frameIndex = 0
    var lastReportedPercent = -1
    var finished = false

    writerInput.requestMediaDataWhenReady(on: encodingQueue) { [weak self] in
      guard let self, !finished else { return }

      while writerInput.isReadyForMoreMediaData && frameIndex < totalFrames {
        if writer.status == .failed || writer.status == .cancelled {
          finished = true
          writerInput.markAsFinished()
          completion(
            .failure(
              writer.error ?? NSError(
                domain: "PhotoVideoExporter",
                code: 4,
                userInfo: [NSLocalizedDescriptionKey: "Video writer encountered an error."]
              )
            )
          )
          return
        }

        let currentFrame = frameIndex
        let success = autoreleasepool { () -> Bool in
          guard let pool = adaptor.pixelBufferPool else { return false }
          var pixelBufferOut: CVPixelBuffer?
          let status = CVPixelBufferPoolCreatePixelBuffer(nil, pool, &pixelBufferOut)
          guard status == kCVReturnSuccess, let pixelBuffer = pixelBufferOut else {
            return false
          }

          CVPixelBufferLockBaseAddress(pixelBuffer, [])
          defer { CVPixelBufferUnlockBaseAddress(pixelBuffer, []) }

          guard let baseAddress = CVPixelBufferGetBaseAddress(pixelBuffer) else {
            return false
          }

          guard
            let context = CGContext(
              data: baseAddress,
              width: width,
              height: height,
              bitsPerComponent: 8,
              bytesPerRow: CVPixelBufferGetBytesPerRow(pixelBuffer),
              space: colorSpace,
              bitmapInfo: bitmapInfo
            )
          else {
            return false
          }

          let timeMs = Int((Double(currentFrame) * 1000.0 / Double(fps)).rounded())
          self.renderFrame(
            in: context,
            width: CGFloat(width),
            height: CGFloat(height),
            timeMs: timeMs,
            clips: clips,
            images: preparedImages
          )

          let presentationTime = CMTime(value: CMTimeValue(currentFrame), timescale: CMTimeScale(fps))
          return adaptor.append(pixelBuffer, withPresentationTime: presentationTime)
        }

        if !success {
          finished = true
          writerInput.markAsFinished()
          writer.cancelWriting()
          completion(
            .failure(
              writer.error ?? NSError(
                domain: "PhotoVideoExporter",
                code: 5,
                userInfo: [NSLocalizedDescriptionKey: "Failed to append video frame."]
              )
            )
          )
          return
        }

        frameIndex += 1
        let percent = Int((Double(frameIndex) / Double(totalFrames)) * 100.0)
        if percent != lastReportedPercent {
          lastReportedPercent = percent
          self.emitProgress(Double(frameIndex) / Double(totalFrames))
        }
      }

      if frameIndex >= totalFrames && !finished {
        finished = true
        writerInput.markAsFinished()
        writer.finishWriting {
          if writer.status == .completed {
            completion(.success(outputURL.path))
          } else {
            completion(
              .failure(
                writer.error ?? NSError(
                  domain: "PhotoVideoExporter",
                  code: 6,
                  userInfo: [NSLocalizedDescriptionKey: "Failed to finalize video file."]
                )
              )
            )
          }
        }
      }
    }
  }

  private func renderFrame(
    in context: CGContext,
    width: CGFloat,
    height: CGFloat,
    timeMs: Int,
    clips: [ClipSpec],
    images: [CGImage]
  ) {
    let fullRect = CGRect(x: 0, y: 0, width: width, height: height)
    context.setFillColor(UIColor.black.cgColor)
    context.fill(fullRect)

    var elapsed = 0
    var activeIndex = clips.count - 1
    var localMs = clips[activeIndex].durationMs

    for (index, clip) in clips.enumerated() {
      if timeMs < elapsed + clip.durationMs {
        activeIndex = index
        localMs = max(0, timeMs - elapsed)
        break
      }
      elapsed += clip.durationMs
    }

    let activeClip = clips[activeIndex]
    let progress: CGFloat = activeClip.transitionMs > 0
      ? min(1, max(0, CGFloat(localMs) / CGFloat(activeClip.transitionMs)))
      : 1
    let transform = FrameTransform.evaluate(animation: activeClip.animation, rawProgress: progress)

    // Keep the previous photo visible underneath during the entrance transition.
    if activeIndex > 0 && progress < 1 {
      context.saveGState()
      context.draw(images[activeIndex - 1], in: fullRect)
      context.restoreGState()
    }

    // CoreGraphics has +Y upward, so negate dyFraction to match top-left Flutter coordinates.
    let dx = transform.dxFraction * width
    let dy = -transform.dyFraction * height

    context.saveGState()
    context.setAlpha(transform.alpha)
    context.translateBy(x: width * 0.5 + dx, y: height * 0.5 + dy)
    context.scaleBy(x: transform.scale, y: transform.scale)
    context.draw(
      images[activeIndex],
      in: CGRect(x: -width * 0.5, y: -height * 0.5, width: width, height: height)
    )
    context.restoreGState()
  }

  private func loadAspectFillImage(atPath path: String, targetSize: CGSize) -> CGImage? {
    guard let sourceImage = UIImage(contentsOfFile: path) else { return nil }
    let sourceSize = sourceImage.size
    guard sourceSize.width > 0, sourceSize.height > 0 else { return nil }

    let scale = max(targetSize.width / sourceSize.width, targetSize.height / sourceSize.height)
    let drawWidth = sourceSize.width * scale
    let drawHeight = sourceSize.height * scale
    let drawRect = CGRect(
      x: (targetSize.width - drawWidth) * 0.5,
      y: (targetSize.height - drawHeight) * 0.5,
      width: drawWidth,
      height: drawHeight
    )

    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    format.opaque = true
    let renderer = UIGraphicsImageRenderer(size: targetSize, format: format)
    let rendered = renderer.image { ctx in
      UIColor.black.setFill()
      ctx.fill(CGRect(origin: .zero, size: targetSize))
      sourceImage.draw(in: drawRect)
    }
    return rendered.cgImage
  }
}
