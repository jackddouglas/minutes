import MinutesCore
import SwiftUI

struct TranscriptNoteRow: View {
  let note: MeetingNote
  let selected: Bool
  let play: () -> Void

  var body: some View {
    HStack(spacing: 12) {
      Capsule().fill(.orange.opacity(0.65)).frame(width: 2)
      VStack(alignment: .leading, spacing: 4) {
        HStack(spacing: 7) {
          Label("Your note", systemImage: "note.text").font(.caption.weight(.medium))
          Button(MarkdownExporter.timestamp(note.time), action: play)
            .buttonStyle(.plain).font(.caption.monospacedDigit()).help("Play from this note")
        }.foregroundStyle(.secondary)
        Text(note.text).font(.callout).textSelection(.enabled)
      }
    }.padding(5)
      .background(
        selected ? Color.orange.opacity(0.14) : .clear, in: RoundedRectangle(cornerRadius: 6))
  }
}

struct TranscriptNoteIndex: View {
  let notes: [MeetingNote]
  @Binding var selected: UUID?
  let canDelete: Bool
  let delete: (UUID) -> Void

  var body: some View {
    List(selection: $selected) {
      Section("Your notes") {
        ForEach(notes) { note in
          VStack(alignment: .leading, spacing: 4) {
            Text(note.text).font(.headline).lineLimit(3)
            Text(MarkdownExporter.timestamp(note.time))
              .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
          }
          .padding(.vertical, 6)
          .frame(maxWidth: .infinity, alignment: .leading)
          .contentShape(Rectangle())
          .tag(note.id)
          .contextMenu {
            Button("Delete Note", role: .destructive) { delete(note.id) }.disabled(!canDelete)
          }
        }
      }
    }
    .listStyle(.sidebar)
    .onKeyPress(.escape) {
      guard selected != nil else { return .ignored }
      selected = nil
      return .handled
    }
  }
}

// Observe mouse-down without competing with text selection or passage playback.
struct TranscriptClickObserver: NSViewRepresentable {
  let clicked: () -> Void

  final class ObserverView: NSView {
    var clicked: (() -> Void)?
    var monitor: Any?

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func viewDidMoveToWindow() {
      super.viewDidMoveToWindow()
      if let monitor { NSEvent.removeMonitor(monitor) }
      monitor = nil
      guard window != nil else { return }
      monitor = NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { [weak self] event in
        if let self, event.window === window,
          visibleRect.contains(convert(event.locationInWindow, from: nil))
        {
          clicked?()
        }
        return event
      }
    }
  }

  func makeNSView(context: Context) -> ObserverView { ObserverView() }

  func updateNSView(_ view: ObserverView, context: Context) { view.clicked = clicked }
}
