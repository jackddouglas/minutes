import AppKit

/// The menu bar item: the recorder's face, reduced to a body, a grille of six
/// holes and the record key. The key fills red while recording. While busy,
/// the grille holes light in turn.
///
/// Drawn on an 18 pt square. Holes are 1.5 pt across with centres on quarter
/// points, so at 2x each is a 3 px dot centred on a pixel; the 1 pt outline
/// sits on half points, so at 2x it covers whole pixels.
enum MenuBarGlyph {
  enum State: Equatable {
    case idle
    case recording
    /// One frame of the busy sequence; see `busyFrames`.
    case busy(frame: Int)
  }

  static let size = NSSize(width: 18, height: 18)
  /// Holes in the order they light while busy.
  static let holes: [CGPoint] = [
    CGPoint(x: 6.75, y: 4.25), CGPoint(x: 9.25, y: 4.25), CGPoint(x: 11.75, y: 4.25),
    CGPoint(x: 6.75, y: 6.75), CGPoint(x: 9.25, y: 6.75), CGPoint(x: 11.75, y: 6.75),
  ]
  /// Each hole lights in turn, then all six hold for a beat.
  static let busyFrames = 7
  /// Shown instead of the sequence when Reduce Motion is on: the top row lit.
  static let stillBusyFrame = 2

  private static let holeRadius: CGFloat = 0.75
  private static let unlitAlpha: CGFloat = 0.25

  /// Whether a hole is lit in a state. Idle and recording light every hole.
  static func isLit(hole index: Int, in state: State) -> Bool {
    guard case .busy(let frame) = state else { return true }
    return index <= frame % busyFrames
  }

  /// A template image when monochrome, so AppKit tints it for the menu bar.
  /// While recording the light keeps its colour, so the image draws itself in
  /// the label colour of the appearance it is drawn in.
  static func image(_ state: State) -> NSImage {
    let image = NSImage(size: size, flipped: true) { _ in
      draw(state, ink: state == .recording ? .labelColor : .black)
      return true
    }
    image.isTemplate = state != .recording
    return image
  }

  private static func draw(_ state: State, ink: NSColor) {
    ink.setStroke()
    let body = NSBezierPath(
      roundedRect: NSRect(x: 4, y: 1, width: 10.5, height: 16), xRadius: 3, yRadius: 3)
    body.lineWidth = 1
    body.stroke()

    for (index, centre) in holes.enumerated() {
      let lit = isLit(hole: index, in: state)
      (lit ? ink : ink.withAlphaComponent(unlitAlpha)).setFill()
      let size = holeRadius * 2
      NSBezierPath(
        ovalIn: NSRect(x: centre.x - holeRadius, y: centre.y - holeRadius, width: size, height: size)
      ).fill()
    }

    let key = NSBezierPath(ovalIn: NSRect(x: 9.25 - 2.4, y: 12.25 - 2.4, width: 4.8, height: 4.8))
    key.lineWidth = 1
    if state == .recording {
      NSColor.systemRed.set()
      key.fill()
    }
    key.stroke()
  }
}
