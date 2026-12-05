import Foundation

public struct MeetingNote: Codable, Equatable, Identifiable, Sendable {
  public let id: UUID
  public let time: TimeInterval
  public internal(set) var text: String

  public init(time: TimeInterval, text: String) {
    self.id = UUID()
    self.time = time
    self.text = text
  }
}

public enum TranscriptEntry: Identifiable {
  case passage(Utterance)
  case note(MeetingNote)

  public var id: UUID {
    switch self {
    case .passage(let passage): passage.id
    case .note(let note): note.id
    }
  }
}

extension Meeting {
  /// Merge notes into the transcript by recording time, including notes made during silence.
  public var transcriptEntries: [TranscriptEntry] {
    guard !notes.isEmpty else { return utterances.map(TranscriptEntry.passage) }
    var entries: [TranscriptEntry] = []
    var remaining = notes.sorted { $0.time < $1.time }[...]
    for passage in utterances.sorted(by: { $0.start < $1.start }) {
      while let note = remaining.first, note.time < passage.start {
        entries.append(.note(remaining.removeFirst()))
      }
      entries.append(.passage(passage))
    }
    entries.append(contentsOf: remaining.map(TranscriptEntry.note))
    return entries
  }
}
