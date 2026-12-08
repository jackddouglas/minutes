import AppKit
import SwiftUI

/// Fade the window's own title so AppKit retains its typography and placement.
struct WindowTitleFade: NSViewRepresentable {
  let meetingID: UUID?
  let visible: Bool
  let reduceMotion: Bool

  func makeNSView(context: Context) -> Observer { Observer() }

  func updateNSView(_ view: Observer, context: Context) {
    let animate = view.meetingID == meetingID && !reduceMotion
    view.meetingID = meetingID
    view.visible = visible
    view.apply(animated: animate)
  }

  final class Observer: NSView {
    var meetingID: UUID?
    var visible = false
    private weak var titleField: NSTextField?
    private var targetAlpha: CGFloat?

    override func viewDidMoveToWindow() {
      super.viewDidMoveToWindow()
      NotificationCenter.default.removeObserver(self)
      titleField = nil
      targetAlpha = nil
      guard let window else { return }
      // SwiftUI can install or replace the toolbar after the content attaches.
      NotificationCenter.default.addObserver(
        self, selector: #selector(windowUpdated), name: NSWindow.didUpdateNotification, object: window)
      apply(animated: false)
    }

    @objc private func windowUpdated() {
      if titleField?.window == nil { apply(animated: false) }
    }

    func apply(animated: Bool) {
      guard let window else { return }
      let previous = titleField
      if titleField?.window !== window {
        guard !window.title.isEmpty, let frame = window.contentView?.superview else { return }
        titleField = findTitle(in: frame, window: window)
      }
      guard let field = titleField else { return }
      let alpha: CGFloat = visible ? 1 : 0
      guard previous !== field || targetAlpha != alpha else { return }
      targetAlpha = alpha
      if animated && previous === field {
        NSAnimationContext.runAnimationGroup { context in
          context.duration = 0.18
          context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
          field.animator().alphaValue = alpha
        }
      } else {
        field.alphaValue = alpha
      }
    }

    private func findTitle(in view: NSView, window: NSWindow) -> NSTextField? {
      guard view !== window.contentView else { return nil }
      if let field = view as? NSTextField, !field.isEditable, field.stringValue == window.title {
        return field
      }
      for child in view.subviews {
        if let field = findTitle(in: child, window: window) { return field }
      }
      return nil
    }
  }
}
