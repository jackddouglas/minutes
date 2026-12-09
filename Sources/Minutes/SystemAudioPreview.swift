import AVFoundation

/// Used only on the tap's serial queue. Preview samples never reach a track writer.
final class SystemPreviewMeter: SystemAudioReceiver, @unchecked Sendable {
  private var accumulator = RecordingLevelAccumulator()
  private var failure: Error?

  func receive(_ pcm: AVAudioPCMBuffer, at time: Double) { accumulator.consume(pcm) }
  func fail(_ error: Error) { failure = error }

  func reading() throws -> RecordingLevel {
    if let failure { throw failure }
    return accumulator.takeReading()
  }
}
