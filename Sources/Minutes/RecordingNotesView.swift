import MinutesCore
import SwiftUI

struct RecordingNotesView: View {
  let model: AppModel
  let meeting: Meeting
  @FocusState private var writing: Bool
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  var body: some View {
    @Bindable var model = model
    ScrollViewReader { proxy in
      ScrollView {
        VStack(alignment: .leading, spacing: 0) {
          Text(meeting.title).font(.largeTitle.bold())
          Text(meeting.date, format: .dateTime.weekday(.wide).month(.wide).day().hour().minute())
            .font(.subheadline).foregroundStyle(.secondary).padding(.top, 5)
          Text("Notes").font(.headline).padding(.top, 32).padding(.bottom, 10)
          ForEach(meeting.notes) { note in
            HStack(alignment: .firstTextBaseline, spacing: 15) {
              stamp(MarkdownExporter.timestamp(note.time))
              Text(note.text).font(.system(size: 15)).frame(
                maxWidth: .infinity, alignment: .leading)
            }.padding(.horizontal, 12).padding(.vertical, 10)
              .transition(.opacity.combined(with: .offset(y: 4)))
          }
          HStack(spacing: 15) {
            TimelineView(.periodic(from: .now, by: 1)) { ctx in
              stamp(
                MarkdownExporter.timestamp(
                  model.noteDraftTime
                    ?? ctx.date.timeIntervalSince(model.recordingStarted ?? ctx.date)))
            }
            TextField("Write a note…", text: $model.noteDraft).textFieldStyle(.plain)
              .font(.system(size: 15)).focused($writing).onSubmit(save)
            if !model.noteDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
              Button(action: save) { Image(systemName: "return").frame(width: 25, height: 22) }
                .buttonStyle(.borderless).help("Save note (Return)").accessibilityLabel("Save note")
            }
          }.padding(.horizontal, 12).frame(height: 40)
            .background(.background, in: RoundedRectangle(cornerRadius: 9))
            .overlay {
              RoundedRectangle(cornerRadius: 9).strokeBorder(
                writing ? Color.accentColor.opacity(0.7) : Color.secondary.opacity(0.32),
                lineWidth: writing ? 1.5 : 1)
            }
            .contentShape(Rectangle()).onTapGesture { writing = true }
            .padding(.top, 5).id("composer")
        }.padding(.horizontal, 32).padding(.top, 24).padding(.bottom, 80)
          .animation(reduceMotion ? nil : .smooth(duration: 0.22), value: meeting.notes.count)
      }
      .onChange(of: meeting.notes.count) { proxy.scrollTo("composer", anchor: .bottom) }
    }
    .onAppear { writing = true }
  }
  private func stamp(_ time: String) -> some View {
    Text(time).font(.system(size: 12, weight: .medium, design: .monospaced)).foregroundStyle(
      .secondary
    )
    .frame(width: 42, alignment: .leading)
  }
  private func save() {
    model.saveRecordingNote()
    writing = true
  }
}
