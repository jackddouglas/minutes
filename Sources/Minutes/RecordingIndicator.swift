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
    HStack(spacing: 9) {
      if showingRecording {
        status
        Divider().frame(height: 17)
        Button(action: stop) {
          Label("Stop & Transcribe", systemImage: "stop.fill")
            .padding(.trailing, 15).frame(height: 38)
        }.buttonStyle(.plain)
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
    }.padding(.horizontal, 14).frame(height: 38).contentShape(Capsule())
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
