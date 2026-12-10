import Foundation
import Testing

@testable import Minutes

@MainActor private func makeModel(
  _ suite: String, _ preferences: UserDefaults, microphones: @escaping () -> [MicrophoneDevice]
) -> AppModel {
  AppModel(
    supportDirectory: FileManager.default.temporaryDirectory.appendingPathComponent(suite),
    preferences: preferences,
    chatGPT: ChatGPTConnection(defaults: preferences, initialAccounts: []),
    availableMicrophones: microphones)
}

@Test @MainActor func microphoneDefaultsToSystemDefault() throws {
  let suite = "MinutesTests.\(UUID().uuidString)"
  let preferences = try #require(UserDefaults(suiteName: suite))
  defer { preferences.removePersistentDomain(forName: suite) }
  let model = makeModel(suite, preferences) { [MicrophoneDevice(id: "usb", name: "USB Mic")] }
  model.refreshMicrophones()
  #expect(model.microphoneDeviceID == nil)
  #expect(model.microphoneName == "System default")
  #expect(model.microphones.map(\.name) == ["USB Mic"])
}

@Test @MainActor func chosenMicrophonePersistsAndNamesTheMeter() throws {
  let suite = "MinutesTests.\(UUID().uuidString)"
  let preferences = try #require(UserDefaults(suiteName: suite))
  defer { preferences.removePersistentDomain(forName: suite) }
  let devices = [
    MicrophoneDevice(id: "built-in", name: "MacBook Pro Microphone"),
    MicrophoneDevice(id: "usb", name: "USB Mic"),
  ]
  let model = makeModel(suite, preferences) { devices }
  model.refreshMicrophones()
  model.selectMicrophone("usb")
  #expect(model.microphoneName == "USB Mic")

  let reloaded = makeModel(suite, preferences) { devices }
  reloaded.refreshMicrophones()
  #expect(reloaded.microphoneDeviceID == "usb")
  #expect(reloaded.microphoneName == "USB Mic")

  reloaded.selectMicrophone(nil)
  #expect(reloaded.microphoneName == "System default")
  #expect(makeModel(suite, preferences) { devices }.microphoneDeviceID == nil)
}

@Test @MainActor func unpluggedMicrophoneFallsBackWithoutForgettingTheChoice() throws {
  let suite = "MinutesTests.\(UUID().uuidString)"
  let preferences = try #require(UserDefaults(suiteName: suite))
  defer { preferences.removePersistentDomain(forName: suite) }
  var devices = [MicrophoneDevice(id: "usb", name: "USB Mic")]
  let model = makeModel(suite, preferences) { devices }
  model.refreshMicrophones()
  model.selectMicrophone("usb")

  devices = []
  model.refreshMicrophones()
  #expect(model.microphoneName == "System default")
  #expect(model.microphoneDeviceID == "usb")

  devices = [MicrophoneDevice(id: "usb", name: "USB Mic")]
  model.refreshMicrophones()
  #expect(model.microphoneName == "USB Mic")
}

@Test func minutesAppAudioIsNotAMicrophone() {
  #expect(MicrophoneDevice(id: "app.minutes.app-audio.1234", name: "Anything").isMinutesAppAudio)
  #expect(MicrophoneDevice(id: "5C1F-UUID", name: "Minutes app audio").isMinutesAppAudio)
  let builtIn = MicrophoneDevice(id: "BuiltInMicrophoneDevice", name: "MacBook Pro Microphone")
  #expect(!builtIn.isMinutesAppAudio)
}
