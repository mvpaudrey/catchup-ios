import AppIntents
import SwiftData
import SwiftUI
import WidgetKit

// MARK: - Configuration

struct CatchUpWidgetConfigIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Pile de lecture"
    static let description = IntentDescription("Affiche les articles qu'il te reste à lire.")
}

// MARK: - Timeline

/// Instantané léger d'un article, découplé de SwiftData pour la timeline.
nonisolated struct ArticleSnapshot: Identifiable, Hashable {
    let id: UUID
    let title: String
    let minutes: Int
    let tagName: String?
    let tagColorHex: String?
}

struct ReadingListEntry: TimelineEntry {
    let date: Date
    let unreadCount: Int
    let totalMinutes: Int
    let articles: [ArticleSnapshot]

    static let placeholder = ReadingListEntry(
        date: .now,
        unreadCount: 3,
        totalMinutes: 14,
        articles: [
            ArticleSnapshot(id: UUID(), title: "Les nouveautés de Swift 6.2", minutes: 6, tagName: "Swift", tagColorHex: "#F05138"),
            ArticleSnapshot(id: UUID(), title: "SwiftData et CloudKit en pratique", minutes: 5, tagName: "SwiftData", tagColorHex: "#6D5CFF"),
            ArticleSnapshot(id: UUID(), title: "Design des Live Activities", minutes: 3, tagName: "Design", tagColorHex: "#00C7BE"),
        ]
    )
}

struct ReadingListProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> ReadingListEntry {
        .placeholder
    }

    func snapshot(for configuration: CatchUpWidgetConfigIntent, in context: Context) async -> ReadingListEntry {
        context.isPreview ? .placeholder : fetchEntry()
    }

    func timeline(for configuration: CatchUpWidgetConfigIntent, in context: Context) async -> Timeline<ReadingListEntry> {
        Timeline(entries: [fetchEntry()], policy: .after(.now.addingTimeInterval(30 * 60)))
    }

    private func fetchEntry() -> ReadingListEntry {
        let modelContext = ModelContext(SharedStore.container)
        let descriptor = FetchDescriptor<Article>(
            predicate: #Predicate { $0.isRead == false },
            sortBy: [SortDescriptor(\.dateAdded, order: .reverse)]
        )
        let unread = (try? modelContext.fetch(descriptor)) ?? []
        let snapshots = unread.prefix(4).map { article in
            let tag = article.displayTags.first
            return ArticleSnapshot(
                id: article.uuid,
                title: article.title,
                minutes: article.estimatedMinutes,
                tagName: tag?.name,
                tagColorHex: tag?.colorHex
            )
        }
        return ReadingListEntry(
            date: .now,
            unreadCount: unread.count,
            totalMinutes: unread.reduce(0) { $0 + $1.estimatedMinutes },
            articles: Array(snapshots)
        )
    }
}

// MARK: - Widget

struct ReadingListWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: "com.cheulah.CatchUp.readingList",
            intent: CatchUpWidgetConfigIntent.self,
            provider: ReadingListProvider()
        ) { entry in
            ReadingListWidgetView(entry: entry)
        }
        .configurationDisplayName("Pile de lecture")
        .description("Ce qu'il te reste à lire, sur l'écran d'accueil ou verrouillé.")
        .supportedFamilies([
            .systemSmall, .systemMedium, .systemLarge,
            .accessoryCircular, .accessoryRectangular, .accessoryInline,
        ])
    }
}

struct ReadingListWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: ReadingListEntry

    var body: some View {
        Group {
            switch family {
            case .accessoryInline:
                inlineView
            case .accessoryCircular:
                circularView
            case .accessoryRectangular:
                rectangularView
            case .systemSmall:
                smallView
            default:
                mediumLargeView
            }
        }
        .containerBackground(for: .widget) {
            if family == .systemSmall || family == .systemMedium || family == .systemLarge {
                LinearGradient(
                    colors: [Color(hex: "#6D5CFF"), Color(hex: "#00A8A0")],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            } else {
                Color.clear
            }
        }
    }

    // MARK: Écran verrouillé

    private var inlineView: some View {
        Label(
            entry.unreadCount == 0
                ? "Veille à jour 🎉"
                : "\(entry.unreadCount) article\(entry.unreadCount > 1 ? "s" : "") à lire",
            systemImage: "sparkles"
        )
    }

    private var circularView: some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 0) {
                Image(systemName: "book.fill")
                    .font(.caption2)
                Text("\(entry.unreadCount)")
                    .font(.title3.bold())
            }
        }
    }

    private var rectangularView: some View {
        VStack(alignment: .leading, spacing: 2) {
            Label("CatchUp · \(entry.unreadCount) à lire", systemImage: "sparkles")
                .font(.headline)
            if let next = entry.articles.first {
                Text(next.title)
                    .font(.caption)
                    .lineLimit(2)
            } else {
                Text("Tout est lu 🎉")
                    .font(.caption)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Écran d'accueil

    private var smallView: some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: "sparkles")
                .font(.headline)
            Spacer()
            Text("\(entry.unreadCount)")
                .font(.system(size: 44, weight: .bold, design: .rounded))
                .minimumScaleFactor(0.6)
            Text(entry.unreadCount == 0 ? "veille à jour 🎉" : "article\(entry.unreadCount > 1 ? "s" : "") à lire")
                .font(.caption.weight(.medium))
                .opacity(0.9)
            if entry.unreadCount > 0 {
                Text("≈ \(entry.totalMinutes) min")
                    .font(.caption2)
                    .opacity(0.75)
            }
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private var mediumLargeView: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("CatchUp", systemImage: "sparkles")
                    .font(.subheadline.bold())
                Spacer()
                if entry.unreadCount > 0 {
                    Text("\(entry.unreadCount) à lire · ≈ \(entry.totalMinutes) min")
                        .font(.caption.weight(.medium))
                        .opacity(0.85)
                }
            }

            if entry.articles.isEmpty {
                Spacer()
                Text("Tout est lu 🎉")
                    .font(.headline)
                Spacer()
            } else {
                ForEach(entry.articles.prefix(family == .systemLarge ? 4 : 2)) { article in
                    articleRow(article)
                }
                Spacer(minLength: 0)
            }
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func articleRow(_ article: ArticleSnapshot) -> some View {
        HStack(spacing: 8) {
            Circle()
                .fill(Color(hex: article.tagColorHex ?? "#FFFFFF"))
                .frame(width: 8, height: 8)
            VStack(alignment: .leading, spacing: 1) {
                Text(article.title)
                    .font(.footnote.weight(.semibold))
                    .lineLimit(1)
                Text("\(article.minutes) min\(article.tagName.map { " · \($0)" } ?? "")")
                    .font(.caption2)
                    .opacity(0.75)
            }
            Spacer(minLength: 4)
            Button(intent: MarkArticleReadIntent(articleID: article.id)) {
                Image(systemName: "checkmark.circle")
                    .font(.body)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 2)
    }
}

// La couleur hex est aussi utilisée côté widgets.
extension Color {
    init(hex: String) {
        var cleaned = hex
        if cleaned.hasPrefix("#") { cleaned.removeFirst() }
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)
        self.init(
            .sRGB,
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }
}
