import SwiftData
import SwiftUI
import WidgetKit

/// Toute la bibliothèque : recherche, filtres (état, tag), actions de balayage.
struct LibraryView: View {
    @Binding var showAddArticle: Bool

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Article.dateAdded, order: .reverse) private var articles: [Article]
    @Query(sort: \Tag.name) private var allTags: [Tag]

    @State private var searchText = ""
    @State private var filter: LibraryFilter = .all
    @State private var tagFilter: Tag?

    enum LibraryFilter: String, CaseIterable, Identifiable {
        case all = "Tous"
        case unread = "À lire"
        case read = "Lus"
        case favorites = "Favoris"

        var id: String { rawValue }
    }

    private var filteredArticles: [Article] {
        articles.filter { article in
            switch filter {
            case .all: break
            case .unread: if article.isRead { return false }
            case .read: if !article.isRead { return false }
            case .favorites: if !article.isFavorite { return false }
            }

            if let tagFilter,
               !(article.tags ?? []).contains(where: { $0.persistentModelID == tagFilter.persistentModelID }) {
                return false
            }

            if !searchText.isEmpty {
                let haystack = "\(article.title) \(article.content) \(article.sourceName) \((article.tags ?? []).map(\.name).joined(separator: " "))"
                return haystack.localizedCaseInsensitiveContains(searchText)
            }
            return true
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("Filtre", selection: $filter) {
                        ForEach(LibraryFilter.allCases) { value in
                            Text(value.rawValue).tag(value)
                        }
                    }
                    .pickerStyle(.segmented)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                }

                Section {
                    ForEach(filteredArticles) { article in
                        NavigationLink {
                            ArticleDetailView(article: article)
                        } label: {
                            ArticleRow(article: article)
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button("Supprimer", systemImage: "trash", role: .destructive) {
                                delete(article)
                            }
                        }
                        .swipeActions(edge: .leading) {
                            Button(
                                article.isRead ? "Non lu" : "Lu",
                                systemImage: article.isRead ? "circle" : "checkmark.circle.fill"
                            ) {
                                toggleRead(article)
                            }
                            .tint(.green)

                            Button(
                                article.isFavorite ? "Retirer" : "Favori",
                                systemImage: article.isFavorite ? "star.slash" : "star.fill"
                            ) {
                                article.isFavorite.toggle()
                            }
                            .tint(.yellow)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .searchable(text: $searchText, prompt: "Titre, contenu, tag ou source")
            .navigationTitle("Bibliothèque")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    tagFilterMenu
                }
                ToolbarItem(placement: .primaryAction) {
                    Button("Ajouter un article", systemImage: "plus") {
                        showAddArticle = true
                    }
                }
            }
            .overlay {
                if filteredArticles.isEmpty {
                    ContentUnavailableView(
                        searchText.isEmpty ? "Aucun article" : "Aucun résultat",
                        systemImage: searchText.isEmpty ? "books.vertical" : "magnifyingglass",
                        description: Text(
                            searchText.isEmpty
                                ? "Les articles que tu ajoutes apparaîtront ici."
                                : "Essaie un autre mot-clé ou retire les filtres."
                        )
                    )
                }
            }
        }
    }

    private var tagFilterMenu: some View {
        Menu {
            Button("Tous les tags") { tagFilter = nil }
            Divider()
            ForEach(allTags) { tag in
                Button {
                    tagFilter = tag
                } label: {
                    if tagFilter?.persistentModelID == tag.persistentModelID {
                        Label(tag.name, systemImage: "checkmark")
                    } else {
                        Text(tag.name)
                    }
                }
            }
        } label: {
            Label(
                tagFilter?.name ?? "Tag",
                systemImage: tagFilter == nil ? "tag" : "tag.fill"
            )
        }
    }

    private func toggleRead(_ article: Article) {
        if article.isRead {
            article.isRead = false
            article.dateRead = nil
            article.readingProgress = 0
        } else {
            article.markRead()
        }
        try? modelContext.save()
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func delete(_ article: Article) {
        modelContext.delete(article)
        try? modelContext.save()
        WidgetCenter.shared.reloadAllTimelines()
    }
}

private struct ArticleRow: View {
    let article: Article

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                if !article.isRead {
                    Circle()
                        .fill(Color.accentColor)
                        .frame(width: 8, height: 8)
                }
                Text(article.title)
                    .font(.body.weight(.medium))
                    .lineLimit(2)
                if article.isFavorite {
                    Image(systemName: "star.fill")
                        .font(.caption2)
                        .foregroundStyle(.yellow)
                }
            }

            HStack(spacing: 8) {
                if !article.sourceName.isEmpty {
                    Text(article.sourceName)
                }
                Text("\(article.estimatedMinutes) min")
                Text(article.dateAdded, format: .dateTime.day().month())
                ForEach(article.displayTags.prefix(2)) { tag in
                    TagChip(name: tag.name, colorHex: tag.colorHex)
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}
