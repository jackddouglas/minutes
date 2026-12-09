import Testing

@testable import Minutes

@Test(arguments: [0, 5, 30, 60])
func micReleaseStopsAtConfiguredDelay(_ delay: Int) {
  var detector = MeetEndDetector()
  for t in 0...65 {
    detector.observe(inputActive: false, at: Double(t))
    #expect(detector.action(autoStopDelay: delay, displayed: nil) == nil)
  }
  for t in 66...131 {
    detector.observe(inputActive: true, at: Double(t))
    #expect(detector.action(autoStopDelay: delay, displayed: nil) == nil)
  }
  for elapsed in 0...delay {
    detector.observe(inputActive: false, at: Double(132 + elapsed))
    #expect(detector.action(autoStopDelay: delay, displayed: nil) == (elapsed == delay ? .stop : nil))
  }
}

@Test func micReacquisitionRestartsGracePeriod() {
  var detector = MeetEndDetector()
  detector.observe(inputActive: true, at: 0)
  for t in 1...5 { detector.observe(inputActive: false, at: Double(t)) }
  detector.observe(inputActive: true, at: 6)
  for t in 7...11 {
    detector.observe(inputActive: false, at: Double(t))
    #expect(detector.action(autoStopDelay: 5, displayed: nil) == nil)
  }
  detector.observe(inputActive: false, at: 12)
  #expect(detector.action(autoStopDelay: 5, displayed: nil) == .stop)
}

@Test func confirmedExitRequiresPreviouslyObservedMic() {
  var detector = MeetEndDetector()
  detector.observe(inputActive: nil, callAppExited: true, at: 0)
  #expect(detector.action(autoStopDelay: 0, displayed: nil) == nil)
  detector.observe(inputActive: true, at: 1)
  detector.observe(inputActive: nil, callAppExited: true, at: 2)
  #expect(detector.action(autoStopDelay: 0, displayed: nil) == .stop)
}

@Test func missingSamplesCannotCompleteGracePeriod() {
  var detector = MeetEndDetector()
  detector.observe(inputActive: true, at: 0)
  detector.observe(inputActive: false, at: 1)
  detector.observe(inputActive: false, at: 40)
  #expect(detector.action(autoStopDelay: 5, displayed: nil) == nil)
  detector.observe(inputActive: nil, at: 41)
  for t in 42...80 { detector.observe(inputActive: false, at: Double(t)) }
  #expect(detector.action(autoStopDelay: 0, displayed: nil) == nil)
}

@Test func manualReminderCanBeWithdrawnOrDismissedUntilNextRelease() {
  var detector = MeetEndDetector()
  detector.observe(inputActive: true, at: 0)
  for t in 1...5 { detector.observe(inputActive: false, at: Double(t)) }
  #expect(detector.action(autoStopDelay: nil, displayed: nil) == nil)
  detector.observe(inputActive: false, at: 6)
  guard case .show(let id) = detector.action(autoStopDelay: nil, displayed: nil) else {
    Issue.record("Expected a reminder after five seconds")
    return
  }
  #expect(detector.action(autoStopDelay: nil, displayed: id) == nil)
  #expect(detector.action(autoStopDelay: 5, displayed: id) == .stop)
  detector.keepRecording()
  for t in 7...40 {
    detector.observe(inputActive: false, at: Double(t))
    #expect(detector.action(autoStopDelay: 0, displayed: nil) == nil)
    #expect(detector.action(autoStopDelay: nil, displayed: nil) == nil)
  }
  detector.observe(inputActive: true, at: 41)
  for t in 42...47 { detector.observe(inputActive: false, at: Double(t)) }
  guard case .show(let next) = detector.action(autoStopDelay: nil, displayed: nil) else {
    Issue.record("Expected a reminder after the next release")
    return
  }
  #expect(next != id)
  detector.observe(inputActive: true, at: 48)
  #expect(detector.action(autoStopDelay: nil, displayed: next) == .withdraw)
}
