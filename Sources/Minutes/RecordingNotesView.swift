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
  @ViewState private var arrowMonitor: Any?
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
                TextField("Write a note…", text: $model.editedNoteText, axis: .vertical)
                  .textFieldStyle(.plain).font(.system(size: 15)).focused($focus, equals: .note(note.id))
                  .onAppear { focus = .note(note.id) }
                  .onSubmit { model.finishNoteEdit() }
                  .onExitCommand { model.cancelNoteEdit() }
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
            .padding(.top, 5).id("composer")
        }.padding(.horizontal, 32).padding(.top, 24).padding(.bottom, 80)
          .animation(reduceMotion ? nil : .smooth(duration: 0.22), value: meeting.notes.count)
      }
      .onChange(of: meeting.notes.count) { proxy.scrollTo("composer", anchor: .bottom) }
    }
    .onAppear {
      focus = .composer
      watchArrows()
    }
    .onChange(of: focus) { previous, next in
      if previous == .title {
        model.renameMeeting(meeting, to: titleDraft)
        titleDraft = model.meetings.first { $0.id == meeting.id }?.title ?? meeting.title
      }
      if case .note(let id) = previous, next != previous, model.editingNoteID == id {
        model.finishNoteEdit()
      }
    }
    .onDisappear {
      model.finishNoteEdit()
      if let arrowMonitor { NSEvent.removeMonitor(arrowMonitor) }
      arrowMonitor = nil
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
  /// Up and Down move between notes while typing in one, as long as the caret
  /// is on the field's first or last line; inside a longer note they move the caret.
  private func watchArrows() {
    guard arrowMonitor == nil else { return }
    let meetingID = meeting.id
    arrowMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
      let up = event.keyCode == 126
      guard up || event.keyCode == 125,
        event.modifierFlags.isDisjoint(with: [.shift, .control, .option, .command]),
        let editor = event.window?.firstResponder as? NSTextView,
        Self.caretOnEdgeLine(of: editor, up: up)
      else { return event }
      let handled = MainActor.assumeIsolated { move(up: up, meetingID: meetingID) }
      return handled ? nil : event
    }
  }
  /// Moves to the next or previous note, or back to the composer below them.
  private func move(up: Bool, meetingID: Meeting.ID) -> Bool {
    guard let current = focus,
      let notes = model.meetings.first(where: { $0.id == meetingID })?.notes,
      let target = current.moved(up: up, through: notes.map(\.id))
    else { return false }
    switch target {
    case .title: return false
    case .composer:
      model.finishNoteEdit()
      focus = .composer
    case .note(let id):
      guard let note = notes.first(where: { $0.id == id }) else { return false }
      model.editRecordingNote(note)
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
