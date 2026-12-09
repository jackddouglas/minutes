import Foundation

enum RecordingAudioSource: Hashable {
  case automatic
  case app(String)
  case allSystem
}

/// Remember mic users through mute and reconnect. Before anyone opens the mic,
/// include only supported apps with an active output stream.
struct RecordingSourceSelection {
  private var followedApps = Set<String>()
  private var previousMicUsers = Set<String>()

  mutating func switchAfterSilence(to app: String) {
    followedApps = [app]
  }

  mutating func resolve(_ source: RecordingAudioSource, activity: [String: CallStreams]) -> Set<String> {
    switch source {
    case .allSystem: return []
    case .app(let id): return [id]
    case .automatic:
      let micUsers = Set(activity.compactMap { $0.value.input ? $0.key : nil })
      // After a silence-triggered switch, an already-open mic is only added
      // again if it stops and starts. New mic users still join automatically.
      followedApps.formUnion(micUsers.subtracting(previousMicUsers))
      previousMicUsers = micUsers
      if !followedApps.isEmpty { return followedApps }
      return Set(activity.compactMap { $0.value.output ? $0.key : nil })
    }
  }
}

struct SilentSourceDetector {
  private var candidate: String?
  private var since: TimeInterval = 0

  mutating func suggestion(playing: String?, heardAudio: Bool, now: TimeInterval) -> String? {
    let next = heardAudio ? nil : playing
    if next != candidate {
      candidate = next
      since = now
    }
    return now - since >= 10 ? candidate : nil
  }
}
