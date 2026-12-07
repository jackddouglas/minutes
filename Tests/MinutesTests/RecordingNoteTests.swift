import Foundation
import MinutesCore
import Testing

@testable import Minutes

@Test @MainActor func recordingNotesKeepTheirTimestampAndSurviveStop() async throws {
  let suite = "MinutesTests.\(UUID().uuidString)"
  let defaults = try #require(UserDefaults(suiteName: suite))
  let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
  defer {
    defaults.removePersistentDomain(forName: suite)
    try? FileManager.default.removeItem(at: directory)
  }
  let model = AppModel(
    supportDirectory: directory, preferences: defaults,
    chatGPT: ChatGPTConnection(defaults: defaults, initialAccounts: []))
  let meeting = Meeting(title: "Stand-up")
  let older = Meeting(title: "Design review")
  model.meetings = [meeting, older]
  model.selection = meeting.id
  model.recordingDidStart(meeting)
  model.recordingStarted = Date().addingTimeInterval(-20)
  model.noteDraft = "First"
  let time = try #require(model.noteDraftTime)
  model.selection = older.id
  model.noteDraft += " note"
  #expect(model.noteDraftTime == time)
  model.saveRecordingNote()
  let store = MeetingStore(directory: directory.appendingPathComponent("Meetings"))
  let saved = try #require(store.load().first)
  #expect(saved.notes.first?.id == model.meetings.first?.notes.first?.id)
  #expect(saved.notes.first?.text == "First note")
  #expect(saved.notes.first?.time == time)
  #expect(model.selection == older.id)
  model.renameMeeting(meeting, to: "Renamed")
  model.noteDraft = "Remove during recording"
  model.saveRecordingNote()
  let removed = try #require(model.meetings.first?.notes.last)
  model.editRecordingNote(removed)
  model.noteDraft = "Last note"
  model.deleteNote(removed.id, from: meeting.id)
  #expect(model.editingNoteID == nil)
  #expect(model.noteDraft == "Last note")
  let note = try #require(saved.notes.first)
  model.editRecordingNote(note)
  model.editedNoteText = "Revised first note"
  model.stop()
  // With no audio hardware in this test, stop takes the retained-recording recovery path.
  while model.isBusy { await Task.yield() }
  let finished = try #require(store.load().first)
  #expect(finished.title == "Renamed")
  #expect(finished.notes.map(\.text) == ["Revised first note", "Last note"])
  #expect(finished.notes.first?.id == note.id)
  #expect(finished.notes.first?.time == time)
  #expect(model.noteDraft.isEmpty)
}

@Test @MainActor func deletingTranscriptNoteUpdatesMeetingAndMarkdown() throws {
  let suite = "MinutesTests.\(UUID().uuidString)"
  let defaults = try #require(UserDefaults(suiteName: suite))
  let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
  defer {
    defaults.removePersistentDomain(forName: suite)
    try? FileManager.default.removeItem(at: directory)
  }
  let model = AppModel(
    supportDirectory: directory, preferences: defaults,
    chatGPT: ChatGPTConnection(defaults: defaults, initialAccounts: []))
  model.exportDirectory = directory
  var meeting = Meeting(title: "Review")
  meeting.transcribedAt = Date()
  let note = MeetingNote(time: 1, text: "Remove this note")
  meeting.addNote(note)
  model.meetings = [meeting]
  let export = try MarkdownExporter.write(meeting, to: directory)
  #expect(try String(contentsOf: export, encoding: .utf8).contains(note.text))
  model.deleteNote(note.id, from: meeting.id)
  let store = MeetingStore(directory: directory.appendingPathComponent("Meetings"))
  #expect(try #require(store.load().first).notes.isEmpty)
  #expect(try !String(contentsOf: export, encoding: .utf8).contains(note.text))
}

@Test @MainActor func emptyingAnEditedNoteDeletesItAndEscapeKeepsIt() throws {
  let suite = "MinutesTests.\(UUID().uuidString)"
  let defaults = try #require(UserDefaults(suiteName: suite))
  let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
  defer {
    defaults.removePersistentDomain(forName: suite)
    try? FileManager.default.removeItem(at: directory)
  }
  let model = AppModel(
    supportDirectory: directory, preferences: defaults,
    chatGPT: ChatGPTConnection(defaults: defaults, initialAccounts: []))
  let meeting = Meeting(title: "Stand-up")
  model.meetings = [meeting]
  model.recordingDidStart(meeting)
  model.recordingStarted = Date().addingTimeInterval(-20)
  for text in ["Keep", "Remove"] {
    model.noteDraft = text
    model.saveRecordingNote()
  }
  let notes = try #require(model.meetings.first?.notes)
  model.editRecordingNote(notes[0])
  model.editedNoteText = "  "
  model.cancelNoteEdit()
  model.editRecordingNote(notes[1])
  model.editedNoteText = " \n"
  #expect(model.finishNoteEdit())
  #expect(model.editingNoteID == nil)
  #expect(model.meetings.first?.notes.map(\.text) == ["Keep"])
  let store = MeetingStore(directory: directory.appendingPathComponent("Meetings"))
  #expect(try store.load().first?.notes.map(\.text) == ["Keep"])
}

@Test func arrowKeysWalkNotesAndReturnToTheComposer() {
  let first = UUID()
  let second = UUID()
  let notes = [first, second]
  #expect(RecordingNoteField.composer.moved(up: true, through: notes) == .note(second))
  #expect(RecordingNoteField.composer.moved(up: false, through: notes) == nil)
  #expect(RecordingNoteField.note(second).moved(up: true, through: notes) == .note(first))
  #expect(RecordingNoteField.note(first).moved(up: true, through: notes) == nil)
  #expect(RecordingNoteField.note(first).moved(up: false, through: notes) == .note(second))
  #expect(RecordingNoteField.note(second).moved(up: false, through: notes) == .composer)
  #expect(RecordingNoteField.composer.moved(up: true, through: []) == nil)
  #expect(RecordingNoteField.note(UUID()).moved(up: true, through: notes) == nil)
}
