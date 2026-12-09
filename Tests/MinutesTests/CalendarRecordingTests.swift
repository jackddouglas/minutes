import EventKit
import Foundation
import MinutesCore
import Testing

@testable import Minutes

@Test(arguments: [0, 1, 4, 25])
@MainActor func calendarRecordOpensNewMeetingNamedForTheEvent(acceptedCount: Int) throws {
  let suite = "MinutesTests.\(UUID().uuidString)"
  let preferences = try #require(UserDefaults(suiteName: suite))
  let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
  defer {
    preferences.removePersistentDomain(forName: suite)
    try? FileManager.default.removeItem(at: directory)
  }
  let model = AppModel(supportDirectory: directory, preferences: preferences)
  let previous = Meeting(title: "Earlier")
  model.meetings = [previous]
  model.selection = previous.id
  model.title = "Leftover draft"
  model.recordingSystemSpeakers = 4
  let event = CalendarMeeting(
    eventID: "standup", title: "Design Review", start: .now, end: .now.addingTimeInterval(1800),
    url: try #require(URL(string: "https://meet.google.com/abc-defg-hij")),
    acceptedOtherParticipantCount: acceptedCount)
  model.calendarMonitor.invitations = [event]

  model.prepareRecording(for: event)

  // The library keeps what it shows; only the recorder is filled in.
  #expect(model.selection == previous.id)
  #expect(model.title == "Design Review")
  #expect(model.recordingSystemSpeakers == acceptedCount)
  #expect(model.preparedCalendarMeeting == event)
  #expect(model.calendarMonitor.invitations.isEmpty)

  model.recordingSystemSpeakers = 3
  #expect(model.recordingSystemSpeakers == 3)

  model.consumeRecordingDraft()
  #expect(model.title.isEmpty)
  #expect(model.preparedCalendarMeeting == nil)
  #expect(model.calendarMonitor.recordingMeetingID == event.id)

  model.newMeeting()
  #expect(model.recordingSystemSpeakers == 0)
  #expect(model.title.isEmpty)
  #expect(model.preparedCalendarMeeting == nil)
}

@Test @MainActor func calendarAudioSourceRankingPersistsChoicesAndPreservesFallbacks() throws {
  let suite = "MinutesTests.\(UUID().uuidString)"
  let preferences = try #require(UserDefaults(suiteName: suite))
  let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
  defer {
    preferences.removePersistentDomain(forName: suite)
    try? FileManager.default.removeItem(at: directory)
  }
  let discord = AudioSource(
    processID: 1, applicationName: "Discord", bundleID: "com.hnc.Discord", kind: .callApp)
  let helium = AudioSource(
    processID: 2, applicationName: "Helium", bundleID: "net.imput.helium", kind: .browser)
  let safari = AudioSource(
    processID: 3, applicationName: "Safari", bundleID: "com.apple.Safari", kind: .browser)
  var running = [safari, helium, discord]
  func makeModel() -> AppModel {
    AppModel(
      supportDirectory: directory, preferences: preferences,
      runningAudioSources: { running }, defaultBrowserBundleID: { _ in safari.bundleID })
  }
  let event = CalendarMeeting(
    eventID: "meet", title: "Meeting", start: .now, end: .now.addingTimeInterval(1800),
    url: try #require(URL(string: "https://meet.google.com/abc-defg-hij")))
  let model = makeModel()
  model.refreshSources()
  #expect(model.currentAudioSource == nil)
  #expect(model.sourceID == discord.processID)
  model.prepareRecording(for: event)
  #expect(model.sourceID == safari.processID)
  model.selectSource(helium.processID)
  #expect(model.meetingBrowserBundleID == helium.bundleID)

  // Relaunching both apps restores the stable bundle identity, not the old PID.
  let reopenedHelium = AudioSource(
    processID: 20, applicationName: "Helium", bundleID: helium.bundleID, kind: .browser)
  running = [discord, reopenedHelium, safari]
  let restored = makeModel()
  restored.refreshSources()
  #expect(restored.currentAudioSource == .app(reopenedHelium.bundleID))
  #expect(restored.sourceID == reopenedHelium.processID)
  restored.prepareRecording(for: event)
  #expect(restored.sourceID == reopenedHelium.processID)

  // A manual recording choice does not erase the separate Google Meet preference.
  restored.newMeeting()
  restored.selectSource(safari.processID)
  restored.prepareRecording(for: event)
  #expect(restored.sourceID == reopenedHelium.processID)
  running = [discord, safari]
  restored.refreshSources()
  #expect(restored.sourceID == safari.processID)
  #expect(restored.meetingBrowserBundleID == safari.bundleID)
  running = [discord]
  restored.refreshSources()
  #expect(restored.sourceID == discord.processID)
  #expect(preferences.string(forKey: "googleMeetBrowserBundleID") == helium.bundleID)
  #expect(preferences.string(forKey: "lastAudioSourceBundleID") == safari.bundleID)
  running = [discord, reopenedHelium, safari]
  restored.refreshSources()
  #expect(restored.sourceID == reopenedHelium.processID)

  // An explicit session override wins even when the preferred browser returns.
  restored.selectSource(discord.processID)
  restored.refreshSources()
  #expect(restored.sourceID == discord.processID)
  #expect(preferences.string(forKey: "googleMeetBrowserBundleID") == helium.bundleID)
  restored.prepareRecording(for: event)
  #expect(restored.sourceID == reopenedHelium.processID)

  // App lifecycle notifications cannot change the source during capture or setup.
  running = [discord]
  restored.isRecording = true
  restored.refreshSources()
  #expect(restored.sourceID == reopenedHelium.processID)
  restored.isRecording = false
  restored.isBusy = true
  restored.refreshSources()
  #expect(restored.sourceID == reopenedHelium.processID)
  restored.isBusy = false
  running = []
  restored.refreshSources()
  #expect(restored.sourceID == 0)
  #expect(!restored.canStart)
  restored.recordsAllSystemAudio = true
  let broad = makeModel()
  #expect(broad.canStart)
  #expect(broad.currentAudioSource == .allSystem)
  broad.recordsAllSystemAudio = false
  #expect(broad.currentAudioSource == nil)
  broad.setInPersonMeeting(true)
  #expect(broad.canStart)
  #expect(broad.currentAudioSource == .microphoneOnly)
  running = [safari, discord]
  broad.refreshSources()
  broad.selectSource(safari.processID)
  #expect(broad.currentAudioSource == .app(safari.bundleID))
  broad.isBusy = true
  broad.selectSource(discord.processID)
  broad.setInPersonMeeting(true)
  #expect(broad.currentAudioSource == .app(safari.bundleID))
}

@Test @MainActor func calendarParticipantCountUsesOnlyAcceptedOtherPeople() {
  #expect(CalendarMonitor.acceptedOtherParticipantCount([]) == 0)
  #expect(
    CalendarMonitor.acceptedOtherParticipantCount([
      (.accepted, .person, false),
      (.accepted, .unknown, false),
      (.accepted, .person, true),
      (.accepted, .room, false),
      (.accepted, .resource, false),
      (.declined, .person, false),
      (.tentative, .person, false),
      (.pending, .person, false),
      (.unknown, .person, false),
      (.delegated, .person, false),
    ]) == 2)
}

@Test @MainActor func clearingAPreparedRecordingLeavesTheLibraryAlone() throws {
  let suite = "MinutesTests.\(UUID().uuidString)"
  let preferences = try #require(UserDefaults(suiteName: suite))
  let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
  defer {
    preferences.removePersistentDomain(forName: suite)
    try? FileManager.default.removeItem(at: directory)
  }
  let model = AppModel(supportDirectory: directory, preferences: preferences)
  let previous = Meeting(title: "Earlier")
  model.meetings = [previous]
  model.selection = previous.id
  let event = CalendarMeeting(
    eventID: "debrief", title: "Debrief", start: .now, end: .now.addingTimeInterval(1800),
    url: try #require(URL(string: "https://meet.google.com/abc-defg-hij")),
    acceptedOtherParticipantCount: 3)

  model.prepareRecording(for: event)
  model.clearPreparedRecording()

  #expect(model.preparedCalendarMeeting == nil)
  #expect(model.title.isEmpty)
  #expect(model.recordingSystemSpeakers == 0)
  #expect(model.selection == previous.id)
}

@Test @MainActor func recordingACalendarMeetingWithdrawsOnlyItsReminder() throws {
  let suite = "MinutesTests.\(UUID().uuidString)"
  let preferences = try #require(UserDefaults(suiteName: suite))
  let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
  defer {
    preferences.removePersistentDomain(forName: suite)
    try? FileManager.default.removeItem(at: directory)
  }
  let model = AppModel(supportDirectory: directory, preferences: preferences)
  let url = try #require(URL(string: "https://meet.google.com/abc-defg-hij"))
  let debrief = CalendarMeeting(
    eventID: "debrief", title: "Debrief", start: .now, end: .now.addingTimeInterval(1800),
    url: url, acceptedOtherParticipantCount: 3)
  let standup = CalendarMeeting(
    eventID: "standup", title: "Standup", start: .now, end: .now.addingTimeInterval(900),
    url: url, acceptedOtherParticipantCount: 2)
  model.calendarMonitor.invitations = [debrief, standup]

  model.calendarMonitor.recordingMeetingID = debrief.id

  #expect(model.calendarMonitor.invitations == [standup])
}

@Test @MainActor func recorderNameCanBeTypedAndClearedWithoutACalendarMeeting() throws {
  let suite = "MinutesTests.\(UUID().uuidString)"
  let preferences = try #require(UserDefaults(suiteName: suite))
  let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
  defer {
    preferences.removePersistentDomain(forName: suite)
    try? FileManager.default.removeItem(at: directory)
  }
  let model = AppModel(supportDirectory: directory, preferences: preferences)
  model.title = "Interview with Sam"
  model.recordingSystemSpeakers = 2

  // A typed name clears on its own; the chosen speakers stay.
  model.clearRecordingName()
  #expect(model.title.isEmpty)
  #expect(model.recordingSystemSpeakers == 2)

  // A typed name replaces a calendar meeting's name but keeps the meeting.
  let event = CalendarMeeting(
    eventID: "debrief", title: "Debrief", start: .now, end: .now.addingTimeInterval(1800),
    url: try #require(URL(string: "https://meet.google.com/abc-defg-hij")),
    acceptedOtherParticipantCount: 3)
  model.prepareRecording(for: event)
  model.title = "Debrief with design"
  #expect(model.preparedCalendarMeeting == event)

  // Clearing a calendar meeting's name clears what the meeting filled in.
  model.clearRecordingName()
  #expect(model.title.isEmpty)
  #expect(model.preparedCalendarMeeting == nil)
  #expect(model.recordingSystemSpeakers == 0)
}
