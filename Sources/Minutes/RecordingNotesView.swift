import AppKit
import MinutesCore
import SwiftUI

/// Where typing goes in the recording's notes: the composer, or a note being edited.
enum RecordingNoteField: Hashable {
  case title, composer, note(UUID)

  /// Up and Down walk the notes in order; the composer sits below the last one.
  func moved(up: Bool, through notes: [UUID]) -> Self? {
    let index: Int
    switch self {
    case .title: return nil
    case .composer: index = notes.count
    case .note(let id):
      guard let found = notes.firstIndex(of: id) else { return nil }
      index = found
    }
    let target = index + (up ? -1 : 1)
    guard target >= 0, target <= notes.count else { return nil }
    return target == notes.count ? .composer : .note(notes[target])
  }
}

struct RecordingNotesView: View {
  let model: AppModel
  let meeting: Meeting
  private typealias Field = RecordingNoteField
  @ViewState private var titleDraft = ""
  @FocusState private var focus: Field?
  @ViewState private var repeatTask: Task<Void, Never>?
  @ViewState private var heldArrow: UInt16?
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  var body: some View {
    @Bindable var model = model
    ScrollViewReader { proxy in
      ScrollView {
        VStack(alignment: .leading, spacing: 0) {
          TextField("Meeting name", text: $titleDraft, axis: .vertical)
            .textFieldStyle(.plain).font(.largeTitle.bold())
            .focused($focus, equals: .title)
            .disabled(model.isBusy)
            .onChange(of: meeting.title, initial: true) { _, title in titleDraft = title }
            .onSubmit { focus = .composer }
            .modifier(MeetingHeadingVisibility(meetingID: meeting.id))
          Text(meeting.date, format: .dateTime.weekday(.wide).month(.wide).day().hour().minute())
            .font(.subheadline).foregroundStyle(.secondary).padding(.top, 5)
          Text("Notes").font(.headline).padding(.top, 32).padding(.bottom, 10)
          ForEach(meeting.notes) { note in
            HStack(alignment: .firstTextBaseline, spacing: 15) {
              stamp(MarkdownExporter.timestamp(note.time))
              if model.editingNoteID == note.id {
                RecordingNoteEditor(text: $model.editedNoteText,
                  submit: { model.finishNoteEdit() }, cancel: model.cancelNoteEdit)
                  .focused($focus, equals: .note(note.id))
                  .onAppear { focus = .note(note.id) }
              } else {
                Button { model.editRecordingNote(note) } label: {
                  Text(note.text).font(.system(size: 15))
                    .frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
                }.buttonStyle(.plain).help("Edit note")
              }
            }.padding(.horizontal, 12).padding(.vertical, 10)
              // The note being edited takes the composer's focused outline.
              .background {
                if model.editingNoteID == note.id { fieldFrame(focused: true) }
              }
              .contextMenu {
                Button("Delete Note", role: .destructive) {
                  model.deleteNote(note.id, from: meeting.id)
                }
              }
              .transition(.opacity.combined(with: .offset(y: 4)))
              .id(Field.note(note.id))
          }
          // Laid out as the note rows are, so an edited note's outline and this
          // one match. A vertical field keeps one text view whether focused or
          // not; a single-line field swaps in an editor that sat 1 pt higher.
          HStack(alignment: .firstTextBaseline, spacing: 15) {
            TimelineView(.periodic(from: .now, by: 1)) { ctx in
              stamp(
                MarkdownExporter.timestamp(
                  model.noteDraftTime
                    ?? ctx.date.timeIntervalSince(model.recordingStarted ?? ctx.date)))
            }
            TextField("Write a note…", text: $model.noteDraft, axis: .vertical)
              .textFieldStyle(.plain).font(.system(size: 15))
              .focused($focus, equals: .composer).onSubmit(save)
              .padding(.trailing, hasDraft ? 30 : 0)
          }.padding(.horizontal, 12).padding(.vertical, 10)
            .overlay(alignment: .trailing) {
              if hasDraft {
                Button(action: save) { Image(systemName: "return").frame(width: 25, height: 22) }
                  .buttonStyle(.borderless).help("Save note (Return)").accessibilityLabel("Save note")
                  .padding(.trailing, 8)
              }
            }
            .background { fieldFrame(focused: focus == .composer) }
            .contentShape(Rectangle()).onTapGesture { focus = .composer }
            .padding(.top, 5).id(Field.composer)
        }.padding(.horizontal, 32).padding(.top, 24).padding(.bottom, 12)
          .animation(reduceMotion ? nil : .smooth(duration: 0.22), value: meeting.notes.count)
      }
      .safeAreaInset(edge: .bottom, spacing: 0) { Color.clear.frame(height: 68) }
      .onChange(of: focus) { _, field in
        if let field, field != .title { proxy.scrollTo(field) }
      }
      .onChange(of: meeting.notes.count) { old, new in
        if new > old { proxy.scrollTo(Field.composer, anchor: .bottom) }
      }
    }
    .background { RecordingNoteKeys(handle: handleArrow) }
    .onAppear { focus = .composer }
    .onChange(of: focus) { previous, next in
      if previous == .title {
        model.renameMeeting(meeting, to: titleDraft)
        titleDraft = model.meetings.first { $0.id == meeting.id }?.title ?? meeting.title
      }
      if case .note(let id) = previous, next != previous, model.editingNoteID == id {
        model.finishNoteEdit()
      }
    }
    .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { _ in
      stopRepeating()
    }
    .onDisappear {
      stopRepeating()
      model.finishNoteEdit()
    }
  }
  private func fieldFrame(focused: Bool) -> some View {
    let shape = RoundedRectangle(cornerRadius: 9)
    return shape.fill(.background).overlay {
      shape.strokeBorder(
        focused ? Color.accentColor.opacity(0.7) : Color.secondary.opacity(0.32),
        lineWidth: focused ? 1.5 : 1)
    }
  }
  /// Plain arrows step between saved notes. In the composer, leave a multiline draft at its edge.
  private func handleArrow(_ event: NSEvent) -> Bool {
    let meetingID = meeting.id
    if event.type == .keyUp {
      if event.keyCode == heldArrow { stopRepeating() }
      return false
    }
    guard event.type == .keyDown, [125, 126].contains(event.keyCode),
      event.modifierFlags.isDisjoint(with: [.shift, .control, .option, .command]),
      let window = event.window
    else {
      stopRepeating()
      return false
    }
    if heldArrow == event.keyCode && event.isARepeat { return true }
    stopRepeating()
    let up = event.keyCode == 126
    guard let editor = window.firstResponder as? NSTextView, !editor.hasMarkedText(),
      model.editingNoteID != nil || Self.caretOnEdgeLine(of: editor, up: up)
    else { return false }
    let moved = move(up: up, meetingID: meetingID)
    guard moved || model.editingNoteID != nil else { return false }
    // Keep consuming native repeats through focus handoffs and at the ends of the list.
    heldArrow = event.keyCode
    if moved {
      repeatTask = Task { @MainActor in
        do {
          try await Task.sleep(for: .milliseconds(120))
          while !Task.isCancelled, move(up: up, meetingID: meetingID) {
            try await Task.sleep(for: .milliseconds(28))
          }
        } catch {}
      }
    }
    return true
  }

  private func stopRepeating() {
    repeatTask?.cancel()
    repeatTask = nil
    heldArrow = nil
  }

  /// Moves to the next or previous note, or back to the composer below them.
  private func move(up: Bool, meetingID: Meeting.ID) -> Bool {
    guard let current = model.editingNoteID.map(Field.note) ?? focus,
      let notes = model.meetings.first(where: { $0.id == meetingID })?.notes,
      let target = current.moved(up: up, through: notes.map(\.id))
    else { return false }
    switch target {
    case .title: return false
    case .composer:
      guard model.finishNoteEdit() else { return false }
      focus = .composer
    case .note(let id):
      guard let note = notes.first(where: { $0.id == id }) else { return false }
      model.editRecordingNote(note)
      return model.editingNoteID == id
    }
    return true
  }
  private static func caretOnEdgeLine(of editor: NSTextView, up: Bool) -> Bool {
    let text = editor.string as NSString
    let caret = editor.selectedRange().location
    let range =
      up
      ? NSRange(location: 0, length: min(caret, text.length))
      : NSRange(location: min(caret, text.length), length: text.length - min(caret, text.length))
    return text.rangeOfCharacter(from: .newlines, options: [], range: range).location == NSNotFound
  }
  private var hasDraft: Bool {
    !model.noteDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
  }
  private func stamp(_ time: String) -> some View {
    Text(time).font(.system(size: 12, weight: .medium, design: .monospaced)).foregroundStyle(
      .secondary
    )
    .lineLimit(1).fixedSize(horizontal: true, vertical: false)
    .frame(minWidth: 64, alignment: .leading)
  }
  private func save() {
    model.saveRecordingNote()
    focus = .composer
  }
}

/// Handle keys only in the window containing these recording notes.
private struct RecordingNoteKeys: NSViewRepresentable {
  let handle: (NSEvent) -> Bool

  func makeNSView(context: Context) -> Monitor { Monitor() }
  func updateNSView(_ view: Monitor, context: Context) { view.handle = handle }

  static func dismantleNSView(_ view: Monitor, coordinator: ()) { view.handle = nil }

  final class Monitor: NSView {
    var handle: ((NSEvent) -> Bool)?
    private var token: Any?

    override func viewDidMoveToWindow() {
      super.viewDidMoveToWindow()
      if let token { NSEvent.removeMonitor(token) }
      token = nil
      guard window != nil else { return }
      token = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp, .flagsChanged, .leftMouseDown, .rightMouseDown]) { [weak self] event in
        guard let self, let window = self.window, (event.window ?? NSApp.keyWindow) === window else { return event }
        return self.handle?(event) == true ? nil : event
      }
    }
  }
}
