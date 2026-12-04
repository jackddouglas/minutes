import CryptoKit
import Foundation

public struct MeetingSummary: Codable, Equatable, Sendable {
  public var markdown: String
  public var inputDigest: String
  public var model: String
  public var generatedAt: Date

  public init(markdown: String, meeting: Meeting, model: String) {
    self.markdown = markdown
    self.inputDigest = meeting.summaryInputDigest
    self.model = model
    self.generatedAt = Date()
  }
}

extension Meeting {
  public var summaryInput: String {
    MarkdownExporter.transcript(self, includingNotes: false)
  }

  public var summaryInputDigest: String {
    "transcript:" + Self.digest(summaryInput)
  }

  mutating func upgradeLegacySummaryDigest() {
    guard let saved = summary, !saved.inputDigest.hasPrefix("transcript:") else { return }
    var original = self
    original.summary = nil
    // Older releases hashed the entire Markdown export, including the title.
    if saved.inputDigest == Self.digest(MarkdownExporter.render(original, includingNotes: false)) {
      let digest = summaryInputDigest
      summary?.inputDigest = digest
    }
  }

  private static func digest(_ input: String) -> String {
    SHA256.hash(data: Data(input.utf8)).map { String(format: "%02x", $0) }.joined()
  }

  public var currentSummary: MeetingSummary? {
    guard let summary, summary.inputDigest == summaryInputDigest else { return nil }
    return summary
  }
}
