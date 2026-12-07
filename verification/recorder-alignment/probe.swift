// Appended to RecordingView.swift by render.sh, so the recorder's private
// views are in scope. Renders the menu bar recorder at 2x for measurement.
typealias ViewState<Value> = SwiftUI.State<Value>

private struct SourceStandIn: View {
  var body: some View {
    HStack(spacing: 3) {
      Text("Google Chrome")
      Image(systemName: "chevron.up.chevron.down").imageScale(.small)
    }
  }
}

private struct PopUp: View {
  var recording = false
  var prepared: String?
  var tape: RecorderTape
  @ViewState var speakers = 0
  @ViewState var preview = false

  var body: some View {
    RecordingView(
      levels: RecordingLevels(), isRecording: recording,
      startedAt: recording ? .now.addingTimeInterval(-6826) : nil,
      microphonePreview: recording ? nil : $preview
    ) {
      SourceStandIn()
    }
    .faceplate(
      RecorderFaceplate(
        speakers: $speakers, tape: tape,
        nextTitle: recording ? nil : .constant(prepared ?? ""), openLibrary: {}))
    .environment(\.recorderFitsContent, true)
  }
}

@main struct AlignmentPreview {
  @MainActor static func main() {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    let out = CommandLine.arguments[1]
    let sheet = HStack(alignment: .top, spacing: 0) {
      PopUp(tape: RecorderTape(
        tag: "Last", title: "Water Cooler", detail: "2 h 2 min", action: .open(UUID())))
      PopUp(prepared: "Design sync", tape: RecorderTape(tag: "Next", title: "Design sync", detail: "Thu 10:00"))
      PopUp(recording: true, tape: RecorderTape(tag: "Recording", title: "Design sync", isLive: true))
    }
    .background(Color(white: 0.11))
    .environment(\.colorScheme, .dark)
    let host = NSHostingView(rootView: sheet)
    host.frame.size = host.fittingSize
    let window = NSWindow(
      contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
    window.appearance = NSAppearance(named: .darkAqua)
    window.contentView = host
    window.orderFrontRegardless()
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
      // Always 2x, so measurements are in half points on any display.
      let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: Int(host.bounds.width * 2),
        pixelsHigh: Int(host.bounds.height * 2), bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0,
        bitsPerPixel: 0)!
      bitmap.size = host.bounds.size
      host.cacheDisplay(in: host.bounds, to: bitmap)
      try! bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
      print("wrote \(out) \(bitmap.pixelsWide)x\(bitmap.pixelsHigh)")
      app.terminate(nil)
    }
    app.run()
  }
}
