import Foundation
import MinutesCore
import Testing

@testable import Minutes

@MainActor private func withModel(_ body: (AppModel) throws -> Void) throws {
  let suite = "MinutesTests.\(UUID().uuidString)"
  let preferences = try #require(UserDefaults(suiteName: suite))
  let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
  defer {
    preferences.removePersistentDomain(forName: suite)
    try? FileManager.default.removeItem(at: directory)
  }
  try body(
    AppModel(
      supportDirectory: directory, preferences: preferences,
      chatGPT: ChatGPTConnection(defaults: preferences, initialAccounts: [])))
}

@Test @MainActor func callRecordingsCountOtherParticipants() throws {
  try withModel { model in
    model.recorderSpeakers = 3
    #expect(model.recordingSystemSpeakers == 3)
    #expect(model.recordingRoomSpeakers == 0)
    #expect(!model.speakersIncludeYou)
    #expect(model.transcriptionOptions(for: .allSystem).expectedSystemSpeakers == 3)
    model.recorderSpeakers = 0
    #expect(model.transcriptionOptions(for: .allSystem).expectedSystemSpeakers == nil)
  }
}

@Test @MainActor func microphoneOnlyRecordingsCountEveryoneInTheRoom() throws {
  try withModel { model in
    model.recordingSystemSpeakers = 2
    model.setInPersonMeeting(true)
    #expect(model.speakersIncludeYou)
    #expect(model.recorderSpeakers == 0)

    model.recorderSpeakers = 4
    #expect(model.recordingRoomSpeakers == 4)
    #expect(model.recordingSystemSpeakers == 2)
    #expect(model.transcriptionOptions(for: .microphoneOnly).expectedSystemSpeakers == 4)

    // Each source keeps its own count when switching back.
    model.setInPersonMeeting(false)
    model.recordsAllSystemAudio = true
    #expect(model.recorderSpeakers == 2)
  }
}

@Test @MainActor func calendarMeetingsFillBothCountsAndNewMeetingsClearThem() throws {
  try withModel { model in
    let event = CalendarMeeting(
      eventID: "review", title: "Review", start: .now, end: .now.addingTimeInterval(1800),
      url: try #require(URL(string: "https://meet.google.com/abc-defg-hij")),
      acceptedOtherParticipantCount: 3)
    model.prepareRecording(for: event)
    #expect(model.recordingSystemSpeakers == 3)
    // In the room, the microphone also hears you.
    #expect(model.recordingRoomSpeakers == 4)

    model.newMeeting()
    #expect(model.recordingSystemSpeakers == 0)
    #expect(model.recordingRoomSpeakers == 0)

    let unknown = CalendarMeeting(
      eventID: "solo", title: "Solo", start: .now, end: .now.addingTimeInterval(1800),
      url: try #require(URL(string: "https://meet.google.com/abc-defg-hij")))
    model.prepareRecording(for: unknown)
    #expect(model.recordingRoomSpeakers == 0)
  }
}
