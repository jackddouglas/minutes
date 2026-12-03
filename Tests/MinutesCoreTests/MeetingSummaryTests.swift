import CryptoKit
import Foundation
import Testing

@testable import MinutesCore

@Test func summariesExportBeforeTranscriptAndSurviveReload() throws {
  var meeting = Meeting(
    title: "Planning", utterances: [.init(speaker: "A", start: 0, end: 3, text: "Ship Friday.")])
  meeting.summary = MeetingSummary(
    markdown: "### Decisions\n- Ship Friday.", meeting: meeting, model: "test-model")
  let restored = try JSONDecoder().decode(Meeting.self, from: JSONEncoder().encode(meeting))
  let markdown = MarkdownExporter.render(restored)
  #expect(
    markdown.range(of: "## Summary")!.lowerBound < markdown.range(of: "## Transcript")!.lowerBound)
  #expect(markdown.contains("### Decisions\n- Ship Friday."))
  #expect(markdown.contains("**A** · 00:00"))
  #expect(restored.summary == meeting.summary)
}

@Test func summaryInvalidatesWhenSourceChanges() {
  var meeting = Meeting(
    title: "Planning", utterances: [.init(speaker: "A", start: 0, end: 3, text: "Ship Friday.")])
  meeting.summary = MeetingSummary(markdown: "Ship Friday.", meeting: meeting, model: "test")
  #expect(meeting.currentSummary != nil)
  meeting.speakerNames["A"] = "Alice"
  #expect(meeting.currentSummary == nil)
  #expect(!MarkdownExporter.render(meeting).contains("## Summary"))
  #expect(meeting.reprocessedDraft(options: .init()).summary == nil)
}

@Test func oldMeetingsStillDecodeWithoutSummary() throws {
  let meeting = Meeting(title: "Old")
  let data = try JSONEncoder().encode(meeting)
  #expect(!String(decoding: data, as: UTF8.self).contains("summary"))
  #expect(try JSONDecoder().decode(Meeting.self, from: data).summary == nil)
  #expect(!MarkdownExporter.render(meeting).contains("## Summary"))
}

@Test(arguments: [false, true])
func existingSummarySurvivesRenameOnlyWhenTranscriptMatches(edited: Bool) throws {
  let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
  defer { try? FileManager.default.removeItem(at: directory) }
  let store = MeetingStore(directory: directory)
  var meeting = Meeting(
    title: "Stand-up", utterances: [.init(speaker: "A", start: 0, end: 3, text: "Ship Friday.")])
  let oldExport = MarkdownExporter.render(meeting)
  var summary = MeetingSummary(markdown: "Ship Friday.", meeting: meeting, model: "test")
  summary.inputDigest = SHA256.hash(data: Data(oldExport.utf8)).map { String(format: "%02x", $0) }
    .joined()
  meeting.summary = summary
  if edited { meeting.utterances[0].text = "Ship Monday." }
  try store.save(meeting)

  var loaded = try #require(store.load().first)
  loaded.title = "Planning"
  try store.save(loaded)
  let renamed = try #require(store.load().first)
  #expect(renamed.currentSummary?.markdown == (edited ? nil : summary.markdown))
  #expect(MarkdownExporter.render(renamed).contains("## Summary") == !edited)
}
