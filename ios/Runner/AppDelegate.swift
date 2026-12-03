import AVFoundation
import CoreGraphics
import CoreVideo
import Flutter
import MediaPlayer
import PhotosUI
import UIKit
import UniformTypeIdentifiers

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var videoExporter: PhotoVideoExporter?
  private var videoAudioBridge: PhotoVideoAudioBridge?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let messenger = engineBridge.applicationRegistrar.messenger()
    videoExporter = PhotoVideoExporter(messenger: messenger)
    videoAudioBridge = PhotoVideoAudioBridge(messenger: messenger)
  }
}

private final class PhotoVideoAudioBridge: NSObject,
  UIDocumentPickerDelegate,
  PHPickerViewControllerDelegate,
  MPMediaPickerControllerDelegate
{
  private let channel: FlutterMethodChannel
  private var audioPlayer: AVAudioPlayer?
  private var pendingPickResult: FlutterResult?

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(
      name: "com.sun.pic_grid/video_audio",
      binaryMessenger: messenger
    )
    super.init()

    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else { return }
      switch call.method {
      case "pickAudioFile":
        self.handlePickAudioFile(result: result)
      case "pickAudioFromVideo":
        self.handlePickAudioFromVideo(result: result)
      case "pickAudioFromMusicLibrary":
        self.handlePickAudioFromMusicLibrary(result: result)
      case "prepareAudio":
        self.handlePrepareAudio(arguments: call.arguments, result: result)
      case "playAudio":
        self.handlePlayAudio(arguments: call.arguments, result: result)
      case "pauseAudio":
        self.audioPlayer?.pause()
        result(nil)
      case "seekAudio":
        self.handleSeekAudio(arguments: call.arguments, result: result)
      case "stopAudio":
        self.audioPlayer?.stop()
        self.audioPlayer = nil
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func topViewController() -> UIViewController? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let window = scenes.flatMap(\.windows).first(where: \.isKeyWindow)
      ?? scenes.flatMap(\.windows).first
    var top = window?.rootViewController
    while let presented = top?.presentedViewController {
      top = presented
    }
    return top
  }

  private func handlePickAudioFile(result: @escaping FlutterResult) {
    if let existing = pendingPickResult {
      existing(nil)
      pendingPickResult = nil
    }

    guard let presenter = topViewController() else {
      result(FlutterError(code: "NO_PRESENTER", message: "Unable to present file picker.", details: nil))
      return
    }

    pendingPickResult = result
    let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.audio], asCopy: true)
    picker.delegate = self
    picker.allowsMultipleSelection = false
    presenter.present(picker, animated: true)
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    let callback = pendingPickResult
    pendingPickResult = nil

    guard let sourceURL = urls.first else {
      callback?(nil)
      return
    }

    let originalName = sourceURL.lastPathComponent
    let ext = sourceURL.pathExtension.isEmpty ? "mp3" : sourceURL.pathExtension.lowercased()
    let destName = "pic_grid_audio_\(Int(Date().timeIntervalSince1970 * 1000)).\(ext)"
    let destURL = FileManager.default.temporaryDirectory.appendingPathComponent(destName)
    try? FileManager.default.removeItem(at: destURL)

    do {
      try FileManager.default.copyItem(at: sourceURL, to: destURL)
      callback?([
        "path": destURL.path,
        "name": originalName,
      ])
    } catch {
      callback?(
        FlutterError(
          code: "COPY_FAILED",
          message: error.localizedDescription,
          details: nil
        )
      )
    }
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    let callback = pendingPickResult
    pendingPickResult = nil
    callback?(nil)
  }

  private func handlePickAudioFromVideo(result: @escaping FlutterResult) {
    if let existing = pendingPickResult {
      existing(nil)
      pendingPickResult = nil
    }

    guard let presenter = topViewController() else {
      result(FlutterError(code: "NO_PRESENTER", message: "Unable to present video picker.", details: nil))
      return
    }

    pendingPickResult = result
    var config = PHPickerConfiguration()
    config.filter = .videos
    config.selectionLimit = 1
    let picker = PHPickerViewController(configuration: config)
    picker.delegate = self
    presenter.present(picker, animated: true)
  }

  func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
    picker.dismiss(animated: true)

    let callback = pendingPickResult
    pendingPickResult = nil

    guard let picked = results.first else {
      callback?(nil)
      return
    }

    let provider = picked.itemProvider
    let suggestedName = provider.suggestedName
    guard provider.hasItemConformingToTypeIdentifier(UTType.movie.identifier) else {
      callback?(
        FlutterError(
          code: "INVALID_VIDEO",
          message: "Selected item is not a supported video.",
          details: nil
        )
      )
      return
    }

    provider.loadFileRepresentation(forTypeIdentifier: UTType.movie.identifier) { [weak self] url, error in
      guard let self else { return }
      if let error {
        DispatchQueue.main.async {
          callback?(
            FlutterError(
              code: "LOAD_VIDEO_FAILED",
              message: error.localizedDescription,
              details: nil
            )
          )
        }
        return
      }
      guard let sourceURL = url else {
        DispatchQueue.main.async { callback?(nil) }
        return
      }

      // Copy synchronously before PHPicker deletes the temporary representation.
      let ext = sourceURL.pathExtension.isEmpty ? "mov" : sourceURL.pathExtension.lowercased()
      let tempVideoURL = FileManager.default.temporaryDirectory
        .appendingPathComponent("pic_grid_extract_src_\(Int(Date().timeIntervalSince1970 * 1000)).\(ext)")
      try? FileManager.default.removeItem(at: tempVideoURL)

      do {
        try FileManager.default.copyItem(at: sourceURL, to: tempVideoURL)
      } catch {
        DispatchQueue.main.async {
          callback?(
            FlutterError(
              code: "COPY_FAILED",
              message: error.localizedDescription,
              details: nil
            )
          )
        }
        return
      }

      let baseName = (suggestedName?.isEmpty == false ? suggestedName! : sourceURL.deletingPathExtension().lastPathComponent)
      self.exportAudioTrackToM4A(
        sourceURL: tempVideoURL,
        displayName: "\(baseName).m4a",
        deleteSourceAfter: true,
        callback: callback
      )
    }
  }

  private func handlePickAudioFromMusicLibrary(result: @escaping FlutterResult) {
    if let existing = pendingPickResult {
      existing(nil)
      pendingPickResult = nil
    }

    MPMediaLibrary.requestAuthorization { [weak self] status in
      DispatchQueue.main.async {
        guard let self else { return }
        guard status == .authorized else {
          result(
            FlutterError(
              code: "PERMISSION_DENIED",
              message: "Media library permission denied.",
              details: nil
            )
          )
          return
        }
        guard let presenter = self.topViewController() else {
          result(
            FlutterError(
              code: "NO_PRESENTER",
              message: "Unable to present music picker.",
              details: nil
            )
          )
          return
        }

        self.pendingPickResult = result
        let picker = MPMediaPickerController(mediaTypes: .music)
        picker.delegate = self
        picker.allowsPickingMultipleItems = false
        picker.showsCloudItems = false
        picker.showsItemsWithProtectedAssets = true
        presenter.present(picker, animated: true)
      }
    }
  }

  func mediaPicker(
    _ mediaPicker: MPMediaPickerController,
    didPickMediaItems mediaItemCollection: MPMediaItemCollection
  ) {
    mediaPicker.dismiss(animated: true)

    let callback = pendingPickResult
    pendingPickResult = nil

    guard let item = mediaItemCollection.items.first else {
      callback?(nil)
      return
    }

    if item.hasProtectedAsset || item.assetURL == nil {
      callback?(
        FlutterError(
          code: "DRM_PROTECTED",
          message: "Selected song is DRM protected.",
          details: nil
        )
      )
      return
    }

    let title = (item.title?.isEmpty == false ? item.title! : "Music")
    exportAudioTrackToM4A(
      sourceURL: item.assetURL!,
      displayName: "\(title).m4a",
      deleteSourceAfter: false,
      callback: callback
    )
  }

  func mediaPickerDidCancel(_ mediaPicker: MPMediaPickerController) {
    mediaPicker.dismiss(animated: true)
    let callback = pendingPickResult
    pendingPickResult = nil
    callback?(nil)
  }

  private func exportAudioTrackToM4A(
    sourceURL: URL,
    displayName: String,
    deleteSourceAfter: Bool,
    callback: FlutterResult?
  ) {
    let cleanupSource = {
      if deleteSourceAfter {
        try? FileManager.default.removeItem(at: sourceURL)
      }
    }

    let asset = AVURLAsset(url: sourceURL)
    guard let audioTrack = asset.tracks(withMediaType: .audio).first else {
      cleanupSource()
      DispatchQueue.main.async {
        callback?(
          FlutterError(
            code: "NO_AUDIO_TRACK",
            message: "Selected media does not contain an audio track.",
            details: nil
          )
        )
      }
      return
    }

    let duration = asset.duration
    guard duration.isValid, duration > .zero else {
      cleanupSource()
      DispatchQueue.main.async {
        callback?(
          FlutterError(
            code: "NO_AUDIO_TRACK",
            message: "Selected media has zero duration.",
            details: nil
          )
        )
      }
      return
    }

    let composition = AVMutableComposition()
    guard let compAudio = composition.addMutableTrack(
      withMediaType: .audio,
      preferredTrackID: kCMPersistentTrackID_Invalid
    ) else {
      cleanupSource()
      DispatchQueue.main.async {
        callback?(
          FlutterError(
            code: "EXTRACT_FAILED",
            message: "Unable to create audio composition.",
            details: nil
          )
        )
      }
      return
    }

    do {
      try compAudio.insertTimeRange(
        CMTimeRange(start: .zero, duration: duration),
        of: audioTrack,
        at: .zero
      )
    } catch {
      cleanupSource()
      DispatchQueue.main.async {
        callback?(
          FlutterError(
            code: "EXTRACT_FAILED",
            message: error.localizedDescription,
            details: nil
          )
        )
      }
      return
    }

    let destURL = FileManager.default.temporaryDirectory
      .appendingPathComponent("pic_grid_audio_\(Int(Date().timeIntervalSince1970 * 1000)).m4a")
    try? FileManager.default.removeItem(at: destURL)

    guard let exportSession = AVAssetExportSession(
      asset: composition,
      presetName: AVAssetExportPresetAppleM4A
    ) else {
      cleanupSource()
      DispatchQueue.main.async {
        callback?(
          FlutterError(
            code: "EXTRACT_FAILED",
            message: "Unable to create audio export session.",
            details: nil
          )
        )
      }
      return
    }

    exportSession.outputURL = destURL
    exportSession.outputFileType = .m4a
    exportSession.exportAsynchronously {
      cleanupSource()
      DispatchQueue.main.async {
        if exportSession.status == .completed {
          callback?([
            "path": destURL.path,
            "name": displayName,
          ])
        } else {
          try? FileManager.default.removeItem(at: destURL)
          callback?(
            FlutterError(
              code: "EXTRACT_FAILED",
              message: exportSession.error?.localizedDescription ?? "Failed to extract audio.",
              details: nil
            )
          )
        }
      }
    }
  }

  private func handlePrepareAudio(arguments: Any?, result: @escaping FlutterResult) {
    guard
      let args = arguments as? [String: Any],
      let path = args["path"] as? String,
      !path.isEmpty
    else {
      result(FlutterError(code: "INVALID_ARGS", message: "Audio path is required.", details: nil))
      return
    }

    audioPlayer?.stop()
    audioPlayer = nil

    do {
      let session = AVAudioSession.sharedInstance()
      try session.setCategory(.playback, mode: .default)
      try session.setActive(true)

      let player = try AVAudioPlayer(contentsOf: URL(fileURLWithPath: path))
      player.numberOfLoops = -1
      player.prepareToPlay()
      audioPlayer = player
      result(nil)
    } catch {
      result(
        FlutterError(
          code: "AUDIO_PREPARE_FAILED",
          message: error.localizedDescription,
          details: nil
        )
      )
    }
  }

  private func handlePlayAudio(arguments: Any?, result: @escaping FlutterResult) {
    guard let player = audioPlayer else {
      result(nil)
      return
    }
    if let args = arguments as? [String: Any], let posMs = args["positionMs"] as? Int {
      seekPlayer(player, positionMs: posMs)
    }
    if !player.isPlaying {
      player.play()
    }
    result(nil)
  }

  private func handleSeekAudio(arguments: Any?, result: @escaping FlutterResult) {
    guard
      let player = audioPlayer,
      let args = arguments as? [String: Any],
      let posMs = args["positionMs"] as? Int
    else {
      result(nil)
      return
    }
    seekPlayer(player, positionMs: posMs)
    result(nil)
  }

  private func seekPlayer(_ player: AVAudioPlayer, positionMs: Int) {
    let duration = player.duration
    guard duration > 0 else { return }
    let seconds = Double(max(0, positionMs)) / 1000.0
    player.currentTime = seconds.truncatingRemainder(dividingBy: duration)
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

    let audioPath = args["audioPath"] as? String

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
        audioPath: audioPath,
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
    audioPath: String?,
    completion: @escaping (Result<String, Error>) -> Void
  ) {
    let targetSize = CGSize(width: width, height: height)
    let hasAudio = audioPath.map { !$0.isEmpty && FileManager.default.fileExists(atPath: $0) } ?? false
    let videoProgressWeight: Double = hasAudio ? 0.85 : 1.0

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
    let videoOnlyURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
    try? FileManager.default.removeItem(at: videoOnlyURL)

    let writer: AVAssetWriter
    do {
      writer = try AVAssetWriter(outputURL: videoOnlyURL, fileType: .mp4)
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
        let overallProgress = (Double(frameIndex) / Double(totalFrames)) * videoProgressWeight
        let percent = Int(overallProgress * 100.0)
        if percent != lastReportedPercent {
          lastReportedPercent = percent
          self.emitProgress(overallProgress)
        }
      }

      if frameIndex >= totalFrames && !finished {
        finished = true
        writerInput.markAsFinished()
        writer.finishWriting {
          guard writer.status == .completed else {
            completion(
              .failure(
                writer.error ?? NSError(
                  domain: "PhotoVideoExporter",
                  code: 6,
                  userInfo: [NSLocalizedDescriptionKey: "Failed to finalize video file."]
                )
              )
            )
            return
          }

          if hasAudio, let audioPath {
            self.muxAudio(
              audioPath: audioPath,
              intoVideoURL: videoOnlyURL,
              completion: completion
            )
          } else {
            completion(.success(videoOnlyURL.path))
          }
        }
      }
    }
  }

  private func muxAudio(
    audioPath: String,
    intoVideoURL videoURL: URL,
    completion: @escaping (Result<String, Error>) -> Void
  ) {
    let videoAsset = AVURLAsset(url: videoURL)
    let audioAsset = AVURLAsset(url: URL(fileURLWithPath: audioPath))

    guard
      let sourceVideoTrack = videoAsset.tracks(withMediaType: .video).first,
      let sourceAudioTrack = audioAsset.tracks(withMediaType: .audio).first
    else {
      // Fall back to video-only if audio track cannot be decoded.
      completion(.success(videoURL.path))
      return
    }

    let videoDuration = videoAsset.duration
    let audioDuration = audioAsset.duration
    guard videoDuration.isValid, videoDuration > .zero, audioDuration.isValid, audioDuration > .zero else {
      completion(.success(videoURL.path))
      return
    }

    let composition = AVMutableComposition()
    guard
      let compVideoTrack = composition.addMutableTrack(
        withMediaType: .video,
        preferredTrackID: kCMPersistentTrackID_Invalid
      ),
      let compAudioTrack = composition.addMutableTrack(
        withMediaType: .audio,
        preferredTrackID: kCMPersistentTrackID_Invalid
      )
    else {
      completion(.success(videoURL.path))
      return
    }

    do {
      try compVideoTrack.insertTimeRange(
        CMTimeRange(start: .zero, duration: videoDuration),
        of: sourceVideoTrack,
        at: .zero
      )

      var cursor = CMTime.zero
      while cursor < videoDuration {
        let remaining = CMTimeSubtract(videoDuration, cursor)
        let sliceDuration = CMTimeMinimum(audioDuration, remaining)
        if sliceDuration <= .zero { break }
        try compAudioTrack.insertTimeRange(
          CMTimeRange(start: .zero, duration: sliceDuration),
          of: sourceAudioTrack,
          at: cursor
        )
        cursor = CMTimeAdd(cursor, sliceDuration)
      }
    } catch {
      try? FileManager.default.removeItem(at: videoURL)
      completion(.failure(error))
      return
    }

    // Apply a smooth 1-second fade-out at the end of the audio track.
    let fadeLength = CMTimeMinimum(CMTime(seconds: 1.0, preferredTimescale: 600), videoDuration)
    let fadeStart = CMTimeSubtract(videoDuration, fadeLength)
    let audioParams = AVMutableAudioMixInputParameters(track: compAudioTrack)
    audioParams.setVolume(1.0, at: .zero)
    audioParams.setVolumeRamp(
      fromStartVolume: 1.0,
      toEndVolume: 0.0,
      timeRange: CMTimeRange(start: fadeStart, duration: fadeLength)
    )
    let audioMix = AVMutableAudioMix()
    audioMix.inputParameters = [audioParams]

    let finalName = "pic_grid_video_audio_\(Int(Date().timeIntervalSince1970 * 1000)).mp4"
    let finalURL = FileManager.default.temporaryDirectory.appendingPathComponent(finalName)
    try? FileManager.default.removeItem(at: finalURL)

    guard let exportSession = AVAssetExportSession(
      asset: composition,
      presetName: AVAssetExportPresetHighestQuality
    ) else {
      completion(.success(videoURL.path))
      return
    }

    exportSession.outputURL = finalURL
    exportSession.outputFileType = .mp4
    exportSession.audioMix = audioMix
    exportSession.shouldOptimizeForNetworkUse = true

    exportSession.exportAsynchronously { [weak self] in
      try? FileManager.default.removeItem(at: videoURL)
      if exportSession.status == .completed {
        self?.emitProgress(1.0)
        completion(.success(finalURL.path))
      } else {
        try? FileManager.default.removeItem(at: finalURL)
        completion(
          .failure(
            exportSession.error ?? NSError(
              domain: "PhotoVideoExporter",
              code: 7,
              userInfo: [NSLocalizedDescriptionKey: "Failed to mix audio into video."]
            )
          )
        )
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
