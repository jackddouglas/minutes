import MinutesCore
import SwiftUI

struct RecordingIndicator: View {
  let meeting: Meeting
  let startedAt: Date?
  let showingRecording: Bool
  let stop: () -> Void
  let showRecording: () -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    HStack(spacing: 0) {
      if showingRecording {
        status
        // A round key set into the pill's end, concentric with it: 4 pt all round,
        // 12 pt after the time with the status's 8 pt.
        Button(action: stop) {
          Image(systemName: "stop.fill").font(.system(size: 11))
        }
        .buttonStyle(StopKeyStyle())
        .padding(4)
        .help("Stop & Transcribe")
        .accessibilityLabel("Stop & Transcribe")
      } else {
        Button(action: showRecording) { status }.buttonStyle(.plain)
          .help("Return to the current recording")
      }
    }
    .font(.callout).fixedSize().modifier(RecordingPillSurface())
    .animation(reduceMotion ? nil : .smooth(duration: 0.32), value: showingRecording)
  }

  private var status: some View {
    HStack(spacing: 8) {
      Circle().fill(RecorderFinish.orange).frame(width: 7, height: 7)
      Text(showingRecording ? "Recording" : meeting.title).fontWeight(.medium)
        .lineLimit(1).truncationMode(.tail).frame(maxWidth: 200)
        .fixedSize(horizontal: true, vertical: false)
      TimelineView(.periodic(from: .now, by: 1)) { context in
        Text(MarkdownExporter.timestamp(context.date.timeIntervalSince(startedAt ?? context.date)))
          .monospacedDigit().foregroundStyle(.secondary)
      }
      if !showingRecording { Image(systemName: "chevron.right").font(.caption2) }
    }
    .padding(.leading, 14).padding(.trailing, showingRecording ? 8 : 14)
    .frame(height: 38).contentShape(Capsule())
  }
}

/// The stop key: a neutral round ground in the bar's own grey, with a white or
/// black glyph. The ground is an explicit colour rather than a translucent
/// primary: glass renders those vibrantly, and a 10% primary measured 1.06:1
/// against the pill.
private struct StopKeyStyle: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    StopKey(configuration: configuration)
  }

  private struct StopKey: View {
    let configuration: ButtonStyleConfiguration
    @ViewState private var hovering = false
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
      let dark = colorScheme == .dark
      let level = configuration.isPressed ? 2 : hovering ? 1 : 0
      let ground =
        dark
        ? Color.white.opacity([0.18, 0.24, 0.32][level])
        : Color.black.opacity([0.08, 0.12, 0.18][level])
      configuration.label
        .foregroundStyle(dark ? Color.white : Color.black.opacity(0.85))
        .frame(width: 30, height: 30)
        .background(ground, in: Circle())
        .contentShape(Circle())
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.12), value: level)
    }
  }
}

private struct RecordingPillSurface: ViewModifier {
  @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

  func body(content: Content) -> some View {
    if reduceTransparency {
      content.background(Color(nsColor: .windowBackgroundColor), in: Capsule())
        .overlay {
          Capsule().strokeBorder(.primary.opacity(0.1), lineWidth: 0.5).allowsHitTesting(false)
        }
    } else if #available(macOS 26, *) {
      content.glassEffect(.regular, in: Capsule())
    } else {
      content.background(.regularMaterial, in: Capsule())
    }
  }
}
