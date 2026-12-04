import Foundation
import MinutesCore
import Testing

@Test func timestampedNotesSurviveReloadAndReprocessing() throws {
  let passage = Utterance(speaker: "Sam", start: 2, end: 4, text: "Hello")
  var meeting = Meeting(title: "Review", utterances: [passage])
  let before = MeetingNote(time: 1, text: "Before speech")
  let during = MeetingNote(time: 2, text: "At the start")
  let after = MeetingNote(time: 5, text: "During silence")
  for note in [before, during, after] { meeting.addNote(note) }
  let saved = try JSONDecoder().decode(Meeting.self, from: JSONEncoder().encode(meeting))
  #expect(saved.notes == [before, during, after])
  #expect(saved.transcriptEntries.map(\.id) == [before.id, passage.id, during.id, after.id])
  #expect(
    saved.reprocessedDraft(options: .init()).transcriptEntries.map(\.id) == saved.notes.map(\.id))
  let old = Meeting(title: "Older meeting")
  #expect(try JSONDecoder().decode(Meeting.self, from: JSONEncoder().encode(old)).notes.isEmpty)
}

@Test func markdownInterleavesNotesWithoutInvalidatingTheSavedSummary() {
  var meeting = Meeting(title: "Planning", utterances: [
    .init(speaker: "Jack", start: 25, end: 30, text: "Thursday works."),
    .init(speaker: "Eileen", start: 12, end: 22, text: "Can we test on Thursday?"),
  ])
  meeting.summary = MeetingSummary(markdown: "Thursday test", meeting: meeting, model: "test")
  meeting.addNote(.init(time: 18, text: "Bring the prototype.\n\nAsk about *timing*."))
  let markdown = MarkdownExporter.render(meeting)
  #expect(markdown.contains("## Summary\n\nThursday test"))
  #expect(markdown.hasSuffix(#"""
    ## Transcript

    **Eileen** · 00:12

    Can we test on Thursday?

    > **Your note** · 00:18
    >
    > Bring the prototype.
    >
    > Ask about \*timing\*.

    **Jack** · 00:25

    Thursday works.

    """#))
}
