import Foundation

struct MeetEndDetector {
  static let delaySeconds = 5

  enum Action: Equatable {
    case withdraw, stop, show(UUID)
  }

  private var observedInput = false
  private var releasedSince: TimeInterval?
  private var lastSample: TimeInterval?
  private var releaseID: UUID?

  func action(autoStopDelay: Int?, displayed: UUID?) -> Action? {
    guard let releaseID, let releasedSince, let lastSample,
      lastSample - releasedSince >= Double(autoStopDelay ?? Self.delaySeconds)
    else { return displayed == nil ? nil : .withdraw }
    if autoStopDelay != nil { return .stop }
    return displayed == releaseID ? nil : .show(releaseID)
  }

  mutating func observe(inputActive: Bool?, callAppExited: Bool = false, at now: TimeInterval) {
    guard inputActive != nil || callAppExited else {
      self = Self()
      return
    }
    if let lastSample, now - lastSample > 2 {
      // A delayed poll cannot establish continuous release across the gap.
      releasedSince = nil
    }
    lastSample = now
    if inputActive == true {
      observedInput = true
      releasedSince = nil
      releaseID = nil
    } else if observedInput && releasedSince == nil {
      releasedSince = now
      releaseID = UUID()
    }
  }

  mutating func keepRecording() {
    // Require fresh mic activity before another release can trigger an action.
    self = Self()
  }
}
