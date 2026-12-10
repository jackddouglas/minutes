import AVFoundation

/// An audio input the recorder can capture from.
struct MicrophoneDevice: Identifiable, Equatable {
  /// The capture device's unique ID, stable across launches and reconnections.
  let id: String
  let name: String

  static func available() -> [MicrophoneDevice] {
    AVCaptureDevice.DiscoverySession(
      deviceTypes: [.microphone, .external], mediaType: .audio, position: .unspecified
    ).devices
      .map { MicrophoneDevice(id: $0.uniqueID, name: $0.localizedName) }
      .filter { !$0.isMinutesAppAudio }
  }

  /// Minutes' own aggregate device for app audio appears as an input while a
  /// system-audio tap is open; it is not a microphone.
  var isMinutesAppAudio: Bool {
    id.hasPrefix(Self.appAudioUIDPrefix) || name == Self.appAudioName
  }

  static let appAudioName = "Minutes app audio"
  static let appAudioUIDPrefix = "app.minutes.app-audio."

  /// The chosen input, or the system default when none is chosen or the
  /// chosen one is not connected.
  static func captureDevice(for id: String?) -> AVCaptureDevice? {
    id.flatMap { AVCaptureDevice(uniqueID: $0) } ?? AVCaptureDevice.default(for: .audio)
  }
}
