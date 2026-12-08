import AppKit
import SwiftUI

/// A wrapping field that starts editing with a caret instead of selecting the note.
struct RecordingNoteEditor: NSViewRepresentable {
  @Binding var text: String
  let submit: () -> Void
  let cancel: () -> Void

  func makeCoordinator() -> Coordinator { Coordinator(self) }

  func makeNSView(context: Context) -> NSTextField {
    let field = NSTextField()
    let cell = NoteCell(textCell: "")
    field.cell = cell
    field.isEditable = true
    field.isBordered = false
    field.drawsBackground = false
    field.focusRingType = .none
    field.font = .systemFont(ofSize: 15)
    field.placeholderString = "Write a note…"
    field.setAccessibilityLabel("Write a note")
    cell.wraps = true
    cell.isScrollable = false
    field.delegate = context.coordinator
    return field
  }

  func updateNSView(_ field: NSTextField, context: Context) {
    context.coordinator.parent = self
    if field.stringValue != text { field.stringValue = text }
  }

  func sizeThatFits(_ proposal: ProposedViewSize, nsView field: NSTextField, context: Context) -> CGSize? {
    guard let width = proposal.width, let cell = field.cell else { return nil }
    let bounds = NSRect(x: 0, y: 0, width: width, height: .greatestFiniteMagnitude)
    return CGSize(width: width, height: ceil(cell.cellSize(forBounds: bounds).height))
  }

  private final class NoteCell: NSTextFieldCell {
    override func select(withFrame frame: NSRect, in view: NSView, editor: NSText,
      delegate: Any?, start: Int, length: Int) {
      super.select(withFrame: frame, in: view, editor: editor, delegate: delegate,
        start: stringValue.utf16.count, length: 0)
    }
  }

  @MainActor final class Coordinator: NSObject, NSTextFieldDelegate {
    var parent: RecordingNoteEditor
    init(_ parent: RecordingNoteEditor) { self.parent = parent }

    func controlTextDidChange(_ notification: Notification) {
      guard let field = notification.object as? NSTextField else { return }
      parent.text = field.stringValue
      field.invalidateIntrinsicContentSize()
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy command: Selector) -> Bool {
      switch command {
      case #selector(NSResponder.insertNewline(_:)): parent.submit()
      case #selector(NSResponder.cancelOperation(_:)): parent.cancel()
      default: return false
      }
      return true
    }
  }
}
