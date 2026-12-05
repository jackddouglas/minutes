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
  model.noteDraft = "Last note"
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
