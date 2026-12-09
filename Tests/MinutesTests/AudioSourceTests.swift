import Testing

@testable import Minutes

@Test func audioSourcesExcludeNonBrowserWebHandlers() {
  for id in ["net.imput.helium", "com.apple.Safari", "com.google.Chrome", "org.mozilla.firefox"] {
    #expect(AudioSource.kind(of: id) == .browser)
  }
  for id in [
    "com.openai.codex", "com.cmuxterm.app", "app.bearing.mac", "com.google.Chrome.helper", "",
  ] {
    #expect(AudioSource.kind(of: id) == nil)
  }
}

@Test func audioSourcesIncludeCallApps() {
  for id in [
    "com.apple.FaceTime", "net.whatsapp.WhatsApp", "com.hnc.Discord", "us.zoom.xos",
    "com.microsoft.teams2", "com.tinyspeck.slackmacgap",
  ] {
    #expect(AudioSource.kind(of: id) == .callApp)
  }
  for id in ["com.hnc.Discord.helper", "com.apple.avconferenced", "com.apple.Music"] {
    #expect(AudioSource.kind(of: id) == nil)
  }
}

@Test func automaticSourceFollowsMicUsersAcrossMuteAndAppChanges() {
  var selection = RecordingSourceSelection()
  let playing = CallStreams(input: false, output: true)
  let calling = CallStreams(input: true, output: true)
  #expect(selection.resolve(.automatic, activity: [:]).isEmpty)
  #expect(selection.resolve(.automatic, activity: ["browser": playing, "chat": playing]) == ["browser", "chat"])
  #expect(selection.resolve(.automatic, activity: ["chat": calling, "browser": playing]) == ["chat"])
  #expect(selection.resolve(.automatic, activity: ["browser": playing]) == ["chat"])
  #expect(selection.resolve(.automatic, activity: ["browser": calling]) == ["browser", "chat"])
  #expect(selection.resolve(.app("browser"), activity: ["chat": calling]) == ["browser"])
}

@Test func silentTrackRequiresTenSecondsWithTheSameAlternative() {
  var detector = SilentSourceDetector()
  #expect(detector.suggestion(playing: "Zoom", heardAudio: false, now: 0) == nil)
  #expect(detector.suggestion(playing: "Zoom", heardAudio: true, now: 9) == nil)
  #expect(detector.suggestion(playing: "Zoom", heardAudio: false, now: 10) == nil)
  #expect(detector.suggestion(playing: "Zoom", heardAudio: false, now: 20) == "Zoom")
  #expect(detector.suggestion(playing: nil, heardAudio: false, now: 21) == nil)
}

@Test func automaticSwitchSurvivesAnOpenMicAndKeepsFollowingNewMicActivity() {
  var selection = RecordingSourceSelection()
  let calling = CallStreams(input: true, output: true)
  let playing = CallStreams(input: false, output: true)
  var apps = ["FaceTime": calling, "Zoom": playing]
  #expect(selection.resolve(.automatic, activity: apps) == ["FaceTime"])
  selection.switchAfterSilence(to: "Zoom")
  #expect(selection.resolve(.automatic, activity: apps) == ["Zoom"])
  apps["FaceTime"] = playing
  apps["Chrome"] = calling
  #expect(selection.resolve(.automatic, activity: apps) == ["Zoom", "Chrome"])
  apps["FaceTime"] = calling
  #expect(selection.resolve(.automatic, activity: apps) == ["Zoom", "Chrome", "FaceTime"])
}
