// Appended to RecordingIndicator.swift by render.sh: layouts for the recording
// bar, each at a short and a long elapsed time, rendered at 2x.
typealias ViewState<Value> = SwiftUI.State<Value>

private struct Dot: View {
  var body: some View { Circle().fill(RecorderFinish.orange).frame(width: 7, height: 7) }
}

private struct Time: View {
  let text: String
  var body: some View { Text(text).monospacedDigit().foregroundStyle(.secondary) }
}

private struct StopLabel: View {
  var body: some View { Label("Stop & Transcribe", systemImage: "stop.fill") }
}

private struct Rule: View {
  var body: some View { Divider().frame(height: 17) }
}

/// B: the rule centred between the time and the stop key, 12 pt each side.
private struct Balanced: View {
  let time: String
  var word = true
  var body: some View {
    HStack(spacing: 0) {
      HStack(spacing: 8) {
        Dot()
        if word { Text("Recording").fontWeight(.medium) }
        Time(text: time)
      }
      Rule().padding(.horizontal, 12)
      StopLabel()
    }
    .padding(.horizontal, 14).frame(height: 38)
    .font(.callout).fixedSize().modifier(RecordingPillSurface())
  }
}

/// D: no rule; the stop control is a key set into the pill, concentric with it.
private struct NestedKey: View {
  let time: String
  var body: some View {
    HStack(spacing: 12) {
      HStack(spacing: 8) {
        Dot()
        Text("Recording").fontWeight(.medium)
        Time(text: time)
      }
      .padding(.leading, 10)
      StopLabel().padding(.horizontal, 11).frame(height: 30)
        .background(.primary.opacity(0.1), in: Capsule())
    }
    .padding(4).frame(height: 38)
    .font(.callout).fixedSize().modifier(RecordingPillSurface())
  }
}

/// E: a round stop key at the end; the words live in its tooltip.
private struct RoundKey: View {
  let time: String
  var body: some View {
    HStack(spacing: 12) {
      HStack(spacing: 8) {
        Dot()
        Text("Recording").fontWeight(.medium)
        Time(text: time)
      }
      .padding(.leading, 10)
      Image(systemName: "stop.fill").font(.system(size: 11))
        .frame(width: 30, height: 30)
        .background(.primary.opacity(0.1), in: Circle())
    }
    .padding(4).frame(height: 38)
    .font(.callout).fixedSize().modifier(RecordingPillSurface())
  }
}

private struct Row<Content: View>: View {
  let label: String
  @ViewBuilder let content: (String) -> Content
  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      Text(label).font(.system(size: 11, weight: .medium)).foregroundStyle(.secondary)
      HStack(spacing: 28) {
        content("00:42")
        content("1:53:46")
      }
    }
  }
}

private struct FixedIndicator: View {
  let time: String
  var showing = true
  var body: some View {
    // The shipping bar, with its clock frozen for the render.
    let started = Date.now.addingTimeInterval(-Self.seconds(time))
    RecordingIndicator(
      meeting: Meeting(title: "Design sync"), startedAt: started, showingRecording: showing,
      stop: {}, showRecording: {})
  }
  static func seconds(_ text: String) -> Double {
    text.split(separator: ":").reduce(0) { $0 * 60 + Double($1)! } + 0.4
  }
}

@main struct BarPreview {
  @MainActor static func main() {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    let out = CommandLine.arguments[1]
    let sheet = VStack(alignment: .leading, spacing: 26) {
      Row(label: "Shipped: on the recording") { FixedIndicator(time: $0) }
      Row(label: "Shipped: another meeting selected") { FixedIndicator(time: $0, showing: false) }
      Row(label: "Shipped: light appearance") { FixedIndicator(time: $0) }
        .padding(12).background(Color(white: 0.93)).environment(\.colorScheme, .light)
      Row(label: "B  Rule centred between time and key, 12 pt each side") { Balanced(time: $0) }
      Row(label: "C  B without the word Recording") { Balanced(time: $0, word: false) }
      Row(label: "D  No rule: stop is a key set into the pill") { NestedKey(time: $0) }
      Row(label: "E  No rule: round stop key, words in its tooltip") { RoundKey(time: $0) }
    }
    .padding(28)
    .background(Color(white: 0.12))
    .environment(\.colorScheme, .dark)
    let host = NSHostingView(rootView: sheet)
    host.frame.size = host.fittingSize
    let window = NSWindow(
      contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
    window.appearance = NSAppearance(named: .darkAqua)
    window.contentView = host
    window.orderFrontRegardless()
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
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
