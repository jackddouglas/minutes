import AppKit
import MinutesCore
import SwiftUI
import Testing

@testable import Minutes

@Test(.enabled(if: ProcessInfo.processInfo.environment["MINUTES_SCROLL_BENCH"] == "1"))
@MainActor func holdingArrowsKeepsTheEditedRecordingNoteVisible() async throws {
  let suite = UUID().uuidString
  let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
  let defaults = try #require(UserDefaults(suiteName: suite))
  defer {
    defaults.removePersistentDomain(forName: suite)
    try? FileManager.default.removeItem(at: directory)
  }
  let model = AppModel(
    supportDirectory: directory, preferences: defaults,
    chatGPT: ChatGPTConnection(defaults: defaults, initialAccounts: []),
    runningAudioSources: { [] })
  var meeting = Meeting(title: "Recording")
  for i in 0..<30 {
    let suffix = i == 29 ? "\nSecond line" : ""
    meeting.addNote(.init(time: Double(i), text: "Note number \(i)" + suffix))
  }
  model.meetings = [meeting]
  model.selection = meeting.id
  model.recordingDidStart(meeting)
  _ = NSApplication.shared
  let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 640, height: 360),
    styleMask: [.titled, .resizable], backing: .buffered, defer: false)
  window.isReleasedWhenClosed = false
  defer { window.close() }
  window.contentViewController = NSHostingController(rootView: RecordingNotesView(model: model, meeting: meeting))
  window.setContentSize(NSSize(width: 640, height: 360))
  NSApp.activate(ignoringOtherApps: true)
  window.makeKeyAndOrderFront(nil)
  try await Task.sleep(for: .milliseconds(400))

  func arrow(up: Bool, pressed: Bool, repeating: Bool = false) throws {
    let key = up ? "\u{F700}" : "\u{F701}"
    let event = try #require(NSEvent.keyEvent(with: pressed ? .keyDown : .keyUp,
      location: .zero, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
      windowNumber: window.windowNumber, context: nil, characters: key, charactersIgnoringModifiers: key,
      isARepeat: repeating, keyCode: up ? 126 : 125))
    NSApp.sendEvent(event)
  }
  func checkEditor(_ note: MeetingNote) throws {
    #expect(model.editingNoteID == note.id)
    let editor = try #require(window.firstResponder as? NSTextView)
    #expect(editor.string == note.text)
    #expect(editor.selectedRange() == NSRange(location: note.text.utf16.count, length: 0))
    let bounds = editor.convert(editor.bounds, to: nil)
    #expect(bounds.minY >= 68 && bounds.maxY <= window.contentLayoutRect.maxY + 1)
  }
  let observer = NotificationCenter.default.addObserver(
    forName: NSTextView.didChangeSelectionNotification, object: nil, queue: .main
  ) { notification in
    guard let editor = notification.object as? NSTextView else { return }
    MainActor.assumeIsolated {
      if editor.window === window,
        editor.string.hasPrefix("Note number") {
        #expect(editor.selectedRange() == NSRange(location: editor.string.utf16.count, length: 0))
      }
    }
  }
  defer { NotificationCenter.default.removeObserver(observer) }
  try arrow(up: true, pressed: true)
  try arrow(up: true, pressed: false)
  try await Task.sleep(for: .milliseconds(100))
  try checkEditor(meeting.notes[29])
  try arrow(up: true, pressed: true)
  for _ in 0..<25 {
    try await Task.sleep(for: .milliseconds(25))
    try arrow(up: true, pressed: true, repeating: true)
  }
  try arrow(up: true, pressed: false)
  let index = try #require(meeting.notes.firstIndex { $0.id == model.editingNoteID })
  #expect(index < 20)
  try await Task.sleep(for: .milliseconds(120))
  try checkEditor(meeting.notes[index])
  let active = try #require(window.firstResponder as? NSTextView)
  let row = active.convert(active.bounds, to: nil)
  // Click the visible row immediately below the one reached by holding Up.
  let point = NSPoint(x: row.midX, y: row.midY - row.height - 20)
  for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
    let click = try #require(NSEvent.mouseEvent(with: type, location: point,
      modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
      windowNumber: window.windowNumber, context: nil, eventNumber: 1, clickCount: 1, pressure: 1))
    NSApp.sendEvent(click)
  }
  try await Task.sleep(for: .milliseconds(100))
  try checkEditor(meeting.notes[index + 1])
  try arrow(up: true, pressed: true)
  try arrow(up: true, pressed: false)
  try await Task.sleep(for: .milliseconds(100))
  try checkEditor(meeting.notes[index])
  try arrow(up: false, pressed: true)
  try arrow(up: false, pressed: false)
  try await Task.sleep(for: .milliseconds(100))
  try checkEditor(meeting.notes[index + 1])
  try arrow(up: false, pressed: true)
  for _ in 0..<13 {
    try await Task.sleep(for: .milliseconds(25))
    try arrow(up: false, pressed: true, repeating: true)
  }
  try arrow(up: false, pressed: false)
  let downIndex = try #require(meeting.notes.firstIndex { $0.id == model.editingNoteID })
  try await Task.sleep(for: .milliseconds(100))
  #expect(downIndex > index + 5)
  try checkEditor(meeting.notes[downIndex])
  try arrow(up: true, pressed: true)
  for _ in 0..<65 {
    try await Task.sleep(for: .milliseconds(25))
    try arrow(up: true, pressed: true, repeating: true)
  }
  try arrow(up: true, pressed: false)
  try checkEditor(meeting.notes[0])
  let editor = try #require(window.firstResponder as? NSTextView)
  editor.insertText(" edited", replacementRange: editor.selectedRange())
  editor.doCommand(by: #selector(NSResponder.insertNewline(_:)))
  try await Task.sleep(for: .milliseconds(100))
  #expect(model.editingNoteID == nil)
  #expect(model.selectedMeeting?.notes[0].text == meeting.notes[0].text + " edited")
}
