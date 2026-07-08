import SwiftData
import SwiftUI

/// Mode lecture : suit la progression au défilement, alimente la Live
/// Activity et propose un résumé Apple Intelligence.
struct ArticleDetailView: View {
    @Bindable var article: Article

    @Environment(ReadingSessionManager.self) private var readingSession
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var showTagEditor = false
    @State private var showOriginalArticle = false
    @State private var isSummarizing = false
    @State private var intelligenceMessage: String?

    /// URL http(s) valide de l'article original, s'il y en a une.
    private var originalURL: URL? {
        guard let urlString = article.sourceURL,
              let url = URL(string: urlString),
              url.scheme == "http" || url.scheme == "https" else { return nil }
        return url
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                summarySection
                Divider()
                Text(article.content)
                    .font(.body)
                    .lineSpacing(6)
                    .textSelection(.enabled)
                markReadButton
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 40)
        }
        .onScrollGeometryChange(for: Double.self) { geometry in
            let scrollable = geometry.contentSize.height - geometry.containerSize.height
            guard scrollable > 0 else { return 1 }
            return min(1, max(0, geometry.contentOffset.y / scrollable))
        } action: { _, progress in
            guard !article.isRead, progress > article.readingProgress else { return }
            article.readingProgress = progress
            Task { await readingSession.update(progress: progress) }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(
                    article.isFavorite ? "Retirer des favoris" : "Ajouter aux favoris",
                    systemImage: article.isFavorite ? "star.fill" : "star"
                ) {
                    article.isFavorite.toggle()
                }
                .tint(article.isFavorite ? .yellow : nil)
            }
            ToolbarItem(placement: .primaryAction) {
                Button("Modifier les tags", systemImage: "tag") {
                    showTagEditor = true
                }
            }
            if let urlString = article.sourceURL, let url = URL(string: urlString) {
                ToolbarItem(placement: .primaryAction) {
                    ShareLink(item: url)
                }
            }
        }
        .sheet(isPresented: $showTagEditor) {
            TagPickerSheet(article: article)
        }
        .fullScreenCover(isPresented: $showOriginalArticle) {
            if let url = originalURL {
                SafariView(url: url)
                    .ignoresSafeArea()
            }
        }
        .task {
            if !article.isRead {
                readingSession.begin(article: article)
            }
        }
        .onDisappear {
            let progress = article.readingProgress
            Task { await readingSession.end(progress: progress) }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !article.displayTags.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(article.displayTags) { tag in
                            TagChip(name: tag.name, colorHex: tag.colorHex)
                        }
                    }
                }
            }

            Text(article.title)
                .font(.system(.title, design: .serif, weight: .bold))

            HStack(spacing: 10) {
                if !article.sourceName.isEmpty {
                    Text(article.sourceName)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.accentColor)
                }
                Label("\(article.estimatedMinutes) min", systemImage: "clock")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(article.dateAdded, format: .dateTime.day().month(.wide))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            if let url = originalURL {
                Button {
                    showOriginalArticle = true
                } label: {
                    Label(url.host() ?? "Lire l'article original", systemImage: "safari")
                        .font(.subheadline.weight(.medium))
                        .lineLimit(1)
                }
                .buttonStyle(.glass)
            }
        }
        .padding(.top, 8)
    }

    @ViewBuilder
    private var summarySection: some View {
        if let summary = article.summary {
            VStack(alignment: .leading, spacing: 8) {
                Label("Résumé", systemImage: "sparkles")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Color.accentColor)
                Text(summary)
                    .font(.callout)
                    .italic()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.accentColor.opacity(0.08))
            )
        } else if ArticleIntelligence.isAvailable {
            Button {
                summarize()
            } label: {
                if isSummarizing {
                    Label("Résumé en cours…", systemImage: "sparkles")
                } else {
                    Label("Résumer avec Apple Intelligence", systemImage: "sparkles")
                }
            }
            .buttonStyle(.glass)
            .disabled(isSummarizing)
        } else if let message = intelligenceMessage ?? ArticleIntelligence.unavailabilityMessage {
            Text(message)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var markReadButton: some View {
        Button {
            article.markRead()
            try? modelContext.save()
            Task { await readingSession.end(progress: 1) }
            dismiss()
        } label: {
            Label(
                article.isRead ? "Déjà lu" : "J'ai terminé cet article",
                systemImage: "checkmark.circle.fill"
            )
            .font(.body.weight(.semibold))
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glassProminent)
        .disabled(article.isRead)
        .padding(.top, 12)
    }

    private func summarize() {
        isSummarizing = true
        Task {
            defer { isSummarizing = false }
            do {
                let analysis = try await ArticleIntelligence.analyze(
                    title: article.title,
                    content: article.content
                )
                article.summary = analysis.summary
                try? modelContext.save()
            } catch {
                intelligenceMessage = "Le résumé a échoué, réessaie plus tard."
            }
        }
    }
}

/// Sélection des tags d'un article, avec création rapide.
struct TagPickerSheet: View {
    @Bindable var article: Article

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Tag.name) private var allTags: [Tag]

    @State private var newTagName = ""

    var body: some View {
        NavigationStack {
            List {
                Section("Tags") {
                    ForEach(allTags) { tag in
                        Button {
                            toggle(tag)
                        } label: {
                            HStack {
                                Circle()
                                    .fill(Color(hex: tag.colorHex))
                                    .frame(width: 12, height: 12)
                                Text(tag.name)
                                    .foregroundStyle(.primary)
                                Spacer()
                                if isSelected(tag) {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(Color.accentColor)
                                }
                            }
                        }
                    }
                }

                Section("Nouveau tag") {
                    HStack {
                        TextField("Nom du tag", text: $newTagName)
                            .onSubmit(createTag)
                        Button("Créer", action: createTag)
                            .disabled(newTagName.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }
            }
            .navigationTitle("Tags de l'article")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("OK") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func isSelected(_ tag: Tag) -> Bool {
        (article.tags ?? []).contains { $0.persistentModelID == tag.persistentModelID }
    }

    private func toggle(_ tag: Tag) {
        var tags = article.tags ?? []
        if let index = tags.firstIndex(where: { $0.persistentModelID == tag.persistentModelID }) {
            tags.remove(at: index)
        } else {
            tags.append(tag)
        }
        article.tags = tags
    }

    private func createTag() {
        let name = newTagName.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        let tag = Tag(name: name, colorHex: Tag.nextPaletteColor(existing: allTags))
        modelContext.insert(tag)
        article.tags = (article.tags ?? []) + [tag]
        newTagName = ""
    }
}
