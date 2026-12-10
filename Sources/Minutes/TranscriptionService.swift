import FluidAudio
import Foundation
import MinutesCore

actor TranscriptionService {
  let modelDirectory: URL = FileManager.default.urls(
    for: .applicationSupportDirectory, in: .userDomainMask)[0]
    .appendingPathComponent("Minutes/Models", isDirectory: true)

  private var speechModels: AsrModels?
  private var speakerModels: OfflineDiarizerModels?

  var isLoaded: Bool { speechModels != nil && speakerModels != nil }

  func unload() {
    speechModels = nil
    speakerModels = nil
  }

  func prepare(progress: @Sendable (String) async -> Void) async throws {
    do {
      if speechModels == nil {
        await progress("Loading transcription model…")
        speechModels = try await AsrModels.downloadAndLoad(to: modelDirectory, version: .v3)
      }
      if speakerModels == nil {
        await progress("Loading speaker model…")
        speakerModels = try await OfflineDiarizerModels.load(
          from: modelDirectory.appendingPathComponent("Diarization"))
      }
    } catch {
      unload()
      throw error
    }
  }

  func transcribe(
    _ tracks: AudioTracks, options: TranscriptionOptions = .init(),
    corrections: TranscriptCorrections = .init(),
    progress: @Sendable (String) async -> Void
  ) async throws
    -> [Utterance]
  {
    let diarizationConfig = try Self.diarizationConfig(options)
    try await prepare(progress: progress)
    guard let models = speechModels, let speakerModels else {
      throw MinutesError.message("Models could not load. Try again.")
    }
    let asr = AsrManager(config: .default)
    try await asr.loadModels(models)
    var utterances: [Utterance] = []
    let roomRecording = tracks.diarizeMicrophone == true
    if let source = roomRecording ? tracks.microphone : tracks.remote {
      let prepared = try TranscriptionAudio(source)
      defer { prepared.cleanup() }
      let audio = prepared.url
      await progress("Transcribing the meeting…")
      var decoderState = TdtDecoderState.make(decoderLayers: await asr.decoderLayerCount)
      let result = try await asr.transcribe(audio, decoderState: &decoderState)
      let meetingWords = corrections.apply(to: try words(result))
      if !meetingWords.isEmpty {
        await progress("Identifying voices in the meeting…")
        let diarizer = OfflineDiarizerManager(config: diarizationConfig)
        diarizer.initialize(models: speakerModels)
        // The diarizer finds no turns in short clips that recognition still
        // hears clearly. Keep the words rather than failing the recording.
        let segments: [TimedSpeakerSegment]
        do {
          segments = try await diarizer.process(audio).segments
        } catch OfflineDiarizationError.noSpeechDetected {
          segments = []
        }
        var labels: [String: String] = [:]
        let spans = segments.sorted { $0.startTimeSeconds < $1.startTimeSeconds }.map {
          segment in
          if labels[segment.speakerId] == nil {
            labels[segment.speakerId] = "Speaker \(labels.count + 1)"
          }
          return SpeakerSpan(
            speaker: labels[segment.speakerId]!, start: Double(segment.startTimeSeconds),
            end: Double(segment.endTimeSeconds))
        }
        utterances += SpeakerAlignment.align(
          words: meetingWords, spans: spans,
          offset: roomRecording ? tracks.microphoneOffset : tracks.remoteOffset,
          fixedSpeaker: spans.isEmpty ? Self.singleSpeaker : nil)
      }
    }
    if !roomRecording, let microphone = tracks.microphone {
      await progress("Transcribing your microphone…")
      var decoderState = TdtDecoderState.make(decoderLayers: await asr.decoderLayerCount)
      let result = try await asr.transcribe(microphone, decoderState: &decoderState)
      utterances += SpeakerAlignment.align(
        words: corrections.apply(to: try words(result)), spans: [],
        offset: tracks.microphoneOffset, fixedSpeaker: "You")
    }
    return utterances.sorted { $0.start < $1.start }
  }

  /// Who speaks when the diarizer separates no voices: one speaker, labelled
  /// as the diarizer labels its first.
  static let singleSpeaker = "Speaker 1"

  static func diarizationConfig(_ options: TranscriptionOptions) throws -> OfflineDiarizerConfig {
    if let count = options.expectedSystemSpeakers, !(1...20).contains(count) {
      throw MinutesError.message("Expected system speakers must be between 1 and 20, or Automatic.")
    }
    var config = OfflineDiarizerConfig()
    if options.quality == .thorough {
      config.segmentation.stepRatio = 0.1
      config.embedding.minSegmentDurationSeconds = 0
    }
    config.clustering.numSpeakers = options.expectedSystemSpeakers
    // Recover speech that received no speaker votes instead of accepting the
    // diarizer's arbitrary first-cluster fallback. Preserve evidenced turns.
    config.zeroVoteReembed = .init(enabled: true, minDurationSeconds: 0.4)
    return config
  }

  private func words(_ result: ASRResult) throws -> [TimedWord] {
    guard !result.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return [] }
    guard let tokens = result.tokenTimings, !tokens.isEmpty else {
      throw MinutesError.message(
        "Transcription returned text without timestamps; speaker alignment could not be completed.")
    }
    return try WordTiming.words(tokens)
  }
}
