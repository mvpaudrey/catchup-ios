import ActivityKit
import SwiftUI
import WidgetKit

/// Live Activity « session de lecture » : bannière sur l'écran verrouillé
/// et Dynamic Island, avec progression et chrono auto-actualisé.
struct ReadingActivityLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ReadingActivityAttributes.self) { context in
            lockScreenView(context: context)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: "book.fill")
                        .font(.title2)
                        .foregroundStyle(Color(hex: "#6D5CFF"))
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(context.attributes.articleTitle)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text("\(Int(context.state.progress * 100)) %")
                        .font(.headline.monospacedDigit())
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 4) {
                        ProgressView(value: context.state.progress)
                            .tint(Color(hex: "#6D5CFF"))
                        HStack {
                            Text(context.state.startedAt, style: .timer)
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text("≈ \(context.attributes.estimatedMinutes) min au total")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            } compactLeading: {
                Image(systemName: "book.fill")
                    .foregroundStyle(Color(hex: "#6D5CFF"))
            } compactTrailing: {
                Text("\(Int(context.state.progress * 100)) %")
                    .font(.caption2.monospacedDigit())
            } minimal: {
                Image(systemName: "book.fill")
                    .foregroundStyle(Color(hex: "#6D5CFF"))
            }
        }
    }

    private func lockScreenView(context: ActivityViewContext<ReadingActivityAttributes>) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Lecture en cours", systemImage: "book.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text(context.state.startedAt, style: .timer)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: 60, alignment: .trailing)
            }

            Text(context.attributes.articleTitle)
                .font(.headline)
                .lineLimit(2)

            HStack(spacing: 10) {
                ProgressView(value: context.state.progress)
                    .tint(Color(hex: "#6D5CFF"))
                Text("\(Int(context.state.progress * 100)) %")
                    .font(.subheadline.weight(.bold).monospacedDigit())
            }
        }
        .padding(16)
        .activityBackgroundTint(nil)
    }
}
