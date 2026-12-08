import AppKit
import MinutesCore
import SwiftUI
import Testing

@testable import Minutes

// Opt in on a Mac with WindowServer. The timings are measurements for comparing
// revisions on the same machine. The scroll geometry assertions are independent of speed.
@Test(.enabled(if: ProcessInfo.processInfo.environment["MINUTES_SCROLL_BENCH"] == "1"))
@MainActor func switchingLongTranscriptsKeepsTheTopEdgeStable() async throws {
  let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
  let suite = UUID().uuidString
  let preferences = try #require(UserDefaults(suiteName: suite))
  defer {
    preferences.removePersistentDomain(forName: suite)
    try? FileManager.default.removeItem(at: directory)
  }

  let model = AppModel(
    supportDirectory: directory, preferences: preferences,
    chatGPT: ChatGPTConnection(defaults: preferences, initialAccounts: []),
    runningAudioSources: { [] })
  let short = Meeting(
    title: "Short", utterances: [.init(speaker: "A", start: 0, end: 1, text: "Hello.")])
  var long = Meeting(title: "Long", duration: 14_000)
  for i in 0..<304 {
    let start = Double(i * 45)
    long.utterances.append(
      .init(speaker: i.isMultiple(of: 2) ? "A" : "B", start: start, end: start + 40,
            text: String(repeating: "We should review the recording before the next meeting. ", count: i % 13 + 1)))
  }
  long.addNote(.init(time: 48, text: "Check the recording"))
  long.addNote(.init(time: 1820, text: "Review the follow-up"))
  model.meetings = [long, short]
  model.selection = short.id
  _ = NSApplication.shared
  let window = NSWindow(
    contentRect: NSRect(x: 0, y: 0, width: 1350, height: 680),
    styleMask: [.titled, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
  window.isReleasedWhenClosed = false
  defer { window.close() }
  window.contentViewController = NSHostingController(rootView: ContentView(model: model))
  window.setContentSize(NSSize(width: 1350, height: 680))
  window.center()
  window.makeKeyAndOrderFront(nil)
  try await Task.sleep(for: .milliseconds(500))

  func longTranscript(in view: NSView) -> NSScrollView? {
    if let scroll = view as? NSScrollView, (scroll.documentView?.bounds.height ?? 0) > 5000 {
      return scroll
    }
    for child in view.subviews {
      if let scroll = longTranscript(in: child) { return scroll }
    }
    return nil
  }

  let root = try #require(window.contentView)
  let clock = ContinuousClock()
  var times: [Duration] = []
  for trial in 0..<5 {
    let start = clock.now
    model.selection = long.id
    while longTranscript(in: root) == nil && start.duration(to: clock.now) < .seconds(10) {
      try await Task.sleep(for: .milliseconds(1))
    }
    _ = try #require(longTranscript(in: root))
    window.displayIfNeeded()
    times.append(start.duration(to: clock.now))
    if trial < 4 {
      model.selection = short.id
      try await Task.sleep(for: .milliseconds(600))
      #expect(longTranscript(in: root) == nil)
    }
  }
  print("Meeting switch durations: \(times), median: \(times.sorted()[2])")

  let scroll = try #require(longTranscript(in: root))
  let document = try #require(scroll.documentView)
  func searchField(in view: NSView) -> NSSearchField? {
    if let field = view as? NSSearchField { return field }
    return view.subviews.lazy.compactMap { searchField(in: $0) }.first
  }
  func searchTrailingInset() throws -> CGFloat {
    let frameView = try #require(root.superview)
    let field = try #require(searchField(in: frameView))
    return window.frame.width - field.convert(field.bounds, to: nil).maxX
  }
  let initialInset = try searchTrailingInset()
  // Only the two inspector buttons and their margins follow the search field.
  #expect(initialInset < 150)
  let top = scroll.contentView.bounds.minY
  func titleView() throws -> NSView {
    func find(in view: NSView) -> NSTextField? {
      if view === root { return nil }
      if let field = view as? NSTextField, field.stringValue == window.title { return field }
      for child in view.subviews {
        if let field = find(in: child) { return field }
      }
      return nil
    }
    let frame = try #require(root.superview)
    return try #require(find(in: frame))
  }
  #expect(window.title == long.title)
  let nativeTitle = try titleView()
  #expect(nativeTitle.alphaValue == 0)
  func wheel(_ pixels: Int32, phase: Int64) async throws {
    let cgEvent = try #require(CGEvent(
      scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 1, wheel1: pixels, wheel2: 0, wheel3: 0))
    cgEvent.setIntegerValueField(.scrollWheelEventIsContinuous, value: 1)
    cgEvent.setIntegerValueField(.scrollWheelEventScrollPhase, value: phase)
    scroll.scrollWheel(with: try #require(NSEvent(cgEvent: cgEvent)))
    try await Task.sleep(for: .milliseconds(16))
  }
  for depth in [6000, 19000, 33000] {
    scroll.contentView.scroll(to: NSPoint(x: 0, y: depth))
    scroll.reflectScrolledClipView(scroll.contentView)
    var sawPartialOpacity = false
    for _ in 0..<20 {
      try await Task.sleep(for: .milliseconds(15))
      let opacity = nativeTitle.layer?.presentation()?.opacity ?? Float(nativeTitle.alphaValue)
      if opacity > 0 && opacity < 1 { sawPartialOpacity = true }
    }
    if !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion { #expect(sawPartialOpacity) }
    #expect(scroll.contentView.bounds.minY > top + 3500)
    #expect(nativeTitle.alphaValue == 1)
    #expect(abs(try searchTrailingInset() - initialInset) < 2)
    var edgeHeights: Set<Int> = []
    try await wheel(60, phase: 1)
    for _ in 0..<500 {
      let previous = scroll.contentView.bounds.minY
      if previous <= top + 1 { break }
      let pixels: Int32 = previous > top + 700 ? 280 : 24
      try await wheel(pixels, phase: 2)
      if previous < top + 600 {
        edgeHeights.insert(Int(document.frame.height))
        let distance = previous - scroll.contentView.bounds.minY
        #expect(distance >= -1 && distance <= Double(pixels) + 2)
      }
    }
    // Keep pushing against the edge, then release and let AppKit settle.
    for _ in 0..<12 {
      try await wheel(24, phase: 2)
      edgeHeights.insert(Int(document.frame.height))
    }
    try await wheel(0, phase: 4)
    try await Task.sleep(for: .milliseconds(600))
    edgeHeights.insert(Int(document.frame.height))
    #expect(edgeHeights.count == 1)
    #expect(abs(scroll.contentView.bounds.minY - top) < 1)
    #expect(nativeTitle.alphaValue == 0)
  }

  var recording = Meeting(title: "Live notes")
  for index in 0..<200 {
    recording.addNote(.init(time: Double(index), text: "Note \(index)"))
  }
  model.meetings.insert(recording, at: 0)
  model.recordingDidStart(recording)
  model.selection = recording.id
  try await Task.sleep(for: .milliseconds(600))
  let notes = try #require(longTranscript(in: root))
  func scrollNotes(to y: CGFloat) async throws {
    notes.contentView.scroll(to: NSPoint(x: 0, y: y))
    notes.reflectScrolledClipView(notes.contentView)
    try await Task.sleep(for: .milliseconds(300))
  }
  try await scrollNotes(to: 3000)
  #expect(try titleView().alphaValue == 1)
  try await scrollNotes(to: -notes.contentInsets.top)
  #expect(try titleView().alphaValue == 0)
}
