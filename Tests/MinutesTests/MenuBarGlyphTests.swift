import AppKit
import Testing

@testable import Minutes

@Test func busyHolesLightInTurnThenHold() {
  let lit = { (frame: Int) in
    MenuBarGlyph.holes.indices.filter { MenuBarGlyph.isLit(hole: $0, in: .busy(frame: frame)) }
  }
  #expect(lit(0) == [0])
  #expect(lit(2) == [0, 1, 2])
  #expect(lit(5) == Array(0..<6))
  #expect(lit(6) == Array(0..<6))
  // The sequence repeats.
  #expect(lit(MenuBarGlyph.busyFrames) == [0])
  #expect(MenuBarGlyph.holes.indices.allSatisfy { MenuBarGlyph.isLit(hole: $0, in: .idle) })
}

@Test func monochromeStatesAreTemplatesAndRecordingKeepsItsLight() {
  #expect(MenuBarGlyph.image(.idle).isTemplate)
  #expect(MenuBarGlyph.image(.busy(frame: 3)).isTemplate)
  #expect(!MenuBarGlyph.image(.recording).isTemplate)
  #expect(MenuBarGlyph.image(.idle).size == NSSize(width: 18, height: 18))
}

@Test func holesSitOnTwoTimesPixelCentres() {
  for hole in MenuBarGlyph.holes {
    for value in [hole.x, hole.y] {
      // At 2x, a 3 px dot is crisp only when centred on a pixel: n + 0.5.
      let pixels = value * 2
      #expect(pixels - pixels.rounded(.down) == 0.5)
    }
  }
}
