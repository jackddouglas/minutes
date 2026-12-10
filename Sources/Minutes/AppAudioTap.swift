import AVFoundation
import AppKit
import CoreAudio
import Darwin

// The tap includes only this app, its embedded helpers, and any system process
// that plays its call audio. An empty process list stays silent; it must never
// become an exclusive (global) tap.
struct AppAudioScope {
  let processID: pid_t
  let bundleID: String
  let bundlePath: String

  /// FaceTime renders call audio in avconferenced rather than in FaceTime itself.
  static let companions = ["com.apple.FaceTime": ["com.apple.avconferenced"]]

  var companionBundleIDs: [String] { Self.companions[bundleID] ?? [] }

  func includes(pid: pid_t, bundle: String?, executablePath: String?, webKitOwner: pid_t? = nil) -> Bool {
    pid == processID || webKitOwner == processID || bundle == bundleID
      || bundle.map(companionBundleIDs.contains) == true
      || executablePath?.hasPrefix(bundlePath + "/") == true
  }
}

protocol SystemAudioReceiver: Sendable {
  func receive(_ pcm: AVAudioPCMBuffer, at time: Double)
  func fail(_ error: Error)
}

extension AudioSink: SystemAudioReceiver {
  func receive(_ pcm: AVAudioPCMBuffer, at time: Double) {
    consume(pcm, at: time, of: .audio)
  }

  func fail(_ error: Error) {
    guard failure == nil else { return }
    failure = error
    onFailure?(error.localizedDescription)
  }
}

@MainActor
final class AppAudioTap {
  private var tapID: AudioObjectID = kAudioObjectUnknown
  private var deviceID: AudioObjectID = kAudioObjectUnknown
  private var ioProc: AudioDeviceIOProcID?
  private var description: CATapDescription?
  private var processIDs: [AudioObjectID] = []
  private let queue: DispatchQueue
  private let sink: any SystemAudioReceiver

  init(queue: DispatchQueue, sink: any SystemAudioReceiver) {
    self.queue = queue
    self.sink = sink
  }

  private var route: AppAudioRoute?

  func configure(processes: [AudioObjectID], allSystem: Bool) throws {
    if let description, description.isExclusive == allSystem,
      allSystem || processIDs == processes { return }
    let next = allSystem ? nil : try AppAudioRoute.resolve(processes: processes)
    if let description, description.isExclusive == allSystem, next == route {
      try update(processes: processes)
    } else {
      stop()
      try start(processes: processes, route: next, allSystem: allSystem)
      route = next
    }
  }

  private func start(processes: [AudioObjectID], route: AppAudioRoute?, allSystem: Bool) throws {
    do {
      processIDs = processes
      let description = Self.makeDescription(processes: processes, route: route, allSystem: allSystem)
      self.description = description
      try check(AudioHardwareCreateProcessTap(description, &tapID), "Start app audio capture")
      var format = AudioStreamBasicDescription()
      var address = property(kAudioTapPropertyFormat)
      var size = UInt32(MemoryLayout<AudioStreamBasicDescription>.size)
      try check(
        AudioObjectGetPropertyData(tapID, &address, 0, nil, &size, &format), "Read audio format")
      try CaptureAudioFormat.validate(format)
      let layout = AVAudioChannelLayout(layoutTag: kAudioChannelLayoutTag_DiscreteInOrder | format.mChannelsPerFrame)
      guard let audioFormat = AVAudioFormat(streamDescription: &format, channelLayout: layout) else {
        throw MinutesError.message("The selected app returned an unsupported audio format.")
      }
      let aggregate: [String: Any] = [
        kAudioAggregateDeviceNameKey: MicrophoneDevice.appAudioName,
        kAudioAggregateDeviceUIDKey: MicrophoneDevice.appAudioUIDPrefix + UUID().uuidString,
        kAudioAggregateDeviceIsPrivateKey: true,
        kAudioAggregateDeviceTapAutoStartKey: true,
        kAudioAggregateDeviceTapListKey: [
          [
            kAudioSubTapUIDKey: description.uuid.uuidString,
            kAudioSubTapDriftCompensationKey: true,
          ]
        ],
      ]
      try check(
        AudioHardwareCreateAggregateDevice(aggregate as CFDictionary, &deviceID),
        "Open app audio")
      try check(
        AudioDeviceCreateIOProcIDWithBlock(
          &ioProc, deviceID, queue, Self.makeIOCallback(format: audioFormat, sink: sink, channels: route?.stereoChannels)),
        "Prepare app audio")
      try check(AudioDeviceStart(deviceID, ioProc), "Record app audio")
    } catch {
      stop()
      throw error
    }
  }

  static func makeDescription(processes: [AudioObjectID], route: AppAudioRoute?, allSystem: Bool) -> CATapDescription {
    let description: CATapDescription
    if allSystem {
      description = CATapDescription(stereoGlobalTapButExcludeProcesses: [])
    } else if let route {
      description = CATapDescription(
        processes: processes, deviceUID: route.deviceUID, stream: UInt(route.streamIndex))
    } else {
      description = CATapDescription(stereoMixdownOfProcesses: processes)
    }
    description.name = "Minutes system audio"
    description.isPrivate = true
    description.muteBehavior = .unmuted
    return description
  }

  typealias IOCallback =
    @Sendable (
      UnsafePointer<AudioTimeStamp>, UnsafePointer<AudioBufferList>,
      UnsafePointer<AudioTimeStamp>, UnsafeMutablePointer<AudioBufferList>,
      UnsafePointer<AudioTimeStamp>
    ) -> Void

  // Core Audio invokes this on the capture queue. Constructing the block outside
  // MainActor prevents it from inheriting start()'s main-thread isolation.
  nonisolated static func makeIOCallback(format: AVAudioFormat, sink: any SystemAudioReceiver, channels: [Int]? = nil) -> IOCallback {
    { _, input, timestamp, _, _ in
      guard timestamp.pointee.mFlags.contains(.hostTimeValid),
        let buffer = AVAudioPCMBuffer(pcmFormat: format, bufferListNoCopy: input)
      else { return }
      do {
        // A mixdown tap is stereo even when Core Audio labels it discrete.
        // Device-specific taps still use the explicitly resolved output pair.
        let stereoChannels = channels ?? (format.channelCount == 2 ? [0, 1] : nil)
        let captured = try stereoChannels.map { try CaptureAudioFormat.stereo(buffer, channels: $0) } ?? buffer
        sink.receive(captured, at: AVAudioTime.seconds(forHostTime: timestamp.pointee.mHostTime))
      } catch {
        sink.fail(error)
      }
    }
  }

  func stop() {
    if let ioProc {
      AudioDeviceStop(deviceID, ioProc)
      AudioDeviceDestroyIOProcID(deviceID, ioProc)
    }
    ioProc = nil
    if deviceID != kAudioObjectUnknown { AudioHardwareDestroyAggregateDevice(deviceID) }
    deviceID = kAudioObjectUnknown
    if tapID != kAudioObjectUnknown { AudioHardwareDestroyProcessTap(tapID) }
    tapID = kAudioObjectUnknown
    description = nil
    route = nil
    processIDs = []
  }

  private func update(processes: [AudioObjectID]) throws {
    guard processes != processIDs, let description, !description.isExclusive else { return }
    description.processes = processes
    var value = Unmanaged.passUnretained(description).toOpaque()
    var address = property(kAudioTapPropertyDescription)
    try check(
      AudioObjectSetPropertyData(tapID, &address, 0, nil, UInt32(MemoryLayout<UnsafeMutableRawPointer>.size), &value),
      "Update app audio processes")
    processIDs = processes
  }

  private func property(_ selector: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
    AudioObjectPropertyAddress(
      mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal,
      mElement: kAudioObjectPropertyElementMain)
  }

  private func check(_ status: OSStatus, _ action: String) throws {
    guard status == noErr else {
      throw MinutesError.message(
        "\(action) failed (\(status)). Check Minutes in System Settings → Privacy & Security → Screen & System Audio Recording."
      )
    }
  }
}
