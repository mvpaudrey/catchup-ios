import SwiftData
import SwiftUI
import WidgetKit

/// Ajout d'un article : collage du contenu depuis une newsletter,
/// extraction automatique du titre et de l'URL source, tags manuels
/// ou suggérés par Apple Intelligence.
struct AddArticleView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Tag.name) private var allTags: [Tag]

    @State private var title = ""
    @State private var content = ""
    @State private var sourceName = ""
    @State private var sourceLink = ""
    @State private var summary: String?
    @State private var selectedTagIDs: Set<PersistentIdentifier> = []
    @State private var isAnalyzing = false
    @State private var analysisMessage: String?

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespaces).isEmpty
            && !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    PasteButton(payloadType: String.self) { strings in
                        guard let pasted = strings.first else { return }
                        Task { @MainActor in
                            applyPastedText(pasted)
                        }
                    }
                    .buttonBorderShape(.capsule)
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                } header: {
                    Text("Colle l'article copié depuis ta newsletter")
                }

                Section("Article") {
                    TextField("Titre", text: $title)
                        .font(.headline)
                    TextEditor(text: $content)
                        .frame(minHeight: 160)
                        .overlay(alignment: .topLeading) {
                            if content.isEmpty {
                                Text("Contenu de l'article…")
                                    .foregroundStyle(.tertiary)
                                    .padding(.top, 8)
                                    .allowsHitTesting(false)
                            }
                        }
                }

                Section {
                    TextField("Nom (ex. Swift Weekly, iOS Dev Weekly)", text: $sourceName)
                    TextField("Lien de l'article (https://…)", text: $sourceLink)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } header: {
                    Text("Source")
                } footer: {
                    Text("Le lien est détecté automatiquement au collage ; tu peux le corriger ici. Il permet d'ouvrir l'article original depuis le mode lecture.")
                }

                Section("Tags") {
                    if allTags.isEmpty && selectedTagIDs.isEmpty {
                        Text("Aucun tag pour l'instant : utilise la suggestion automatique ou crée-les dans l'onglet Tags.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 8)], alignment: .leading, spacing: 8) {
                            ForEach(allTags) { tag in
                                Button {
                                    toggleTag(tag)
                                } label: {
                                    TagChip(
                                        name: tag.name,
                                        colorHex: tag.colorHex,
                                        isSelected: selectedTagIDs.contains(tag.persistentModelID)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    Button {
                        suggestTags()
                    } label: {
                        if isAnalyzing {
                            Label("Analyse en cours…", systemImage: "sparkles")
                        } else {
                            Label("Suggérer des tags", systemImage: "sparkles")
                        }
                    }
                    .disabled(isAnalyzing || content.isEmpty)

                    if let analysisMessage {
                        Text(analysisMessage)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                if !content.isEmpty {
                    Section {
                        Label("≈ \(estimatedMinutes) min de lecture", systemImage: "clock")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Nouvel article")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Enregistrer", action: save)
                        .disabled(!canSave)
                }
            }
        }
    }

    private var estimatedMinutes: Int {
        max(1, Int((Double(content.split(whereSeparator: \.isWhitespace).count) / 220.0).rounded(.up)))
    }

    private func applyPastedText(_ pasted: String) {
        content = pasted.trimmingCharacters(in: .whitespacesAndNewlines)
        if title.isEmpty {
            title = Article.suggestedTitle(from: pasted)
        }
        if sourceLink.isEmpty {
            sourceLink = Article.detectedURL(in: pasted) ?? ""
        }
    }

    private func toggleTag(_ tag: Tag) {
        if selectedTagIDs.contains(tag.persistentModelID) {
            selectedTagIDs.remove(tag.persistentModelID)
        } else {
            selectedTagIDs.insert(tag.persistentModelID)
        }
    }

    /// Suggère des tags via Apple Intelligence (et récupère un résumé au
    /// passage), ou par mots-clés si le modèle est indisponible.
    private func suggestTags() {
        isAnalyzing = true
        analysisMessage = nil
        Task {
            defer { isAnalyzing = false }
            var suggested: [String]
            if ArticleIntelligence.isAvailable {
                do {
                    let analysis = try await ArticleIntelligence.analyze(title: title, content: content)
                    summary = analysis.summary
                    suggested = analysis.tags
                } catch {
                    suggested = ArticleIntelligence.fallbackTags(title: title, content: content)
                    analysisMessage = "Apple Intelligence n'a pas répondu, tags suggérés par mots-clés."
                }
            } else {
                suggested = ArticleIntelligence.fallbackTags(title: title, content: content)
                analysisMessage = ArticleIntelligence.unavailabilityMessage
            }
            applySuggestedTags(suggested)
        }
    }

    private func applySuggestedTags(_ names: [String]) {
        for name in names {
            let cleaned = name.trimmingCharacters(in: .whitespaces)
            guard !cleaned.isEmpty else { continue }
            if let existing = allTags.first(where: { $0.name.caseInsensitiveCompare(cleaned) == .orderedSame }) {
                selectedTagIDs.insert(existing.persistentModelID)
            } else {
                let tag = Tag(name: cleaned, colorHex: Tag.nextPaletteColor(existing: allTags))
                modelContext.insert(tag)
                selectedTagIDs.insert(tag.persistentModelID)
            }
        }
    }

    private func save() {
        let tags = allTags.filter { selectedTagIDs.contains($0.persistentModelID) }
        let trimmedLink = sourceLink.trimmingCharacters(in: .whitespaces)
        let article = Article(
            title: title.trimmingCharacters(in: .whitespaces),
            content: content,
            sourceName: sourceName.trimmingCharacters(in: .whitespaces),
            sourceURL: trimmedLink.isEmpty ? nil : trimmedLink,
            tags: tags
        )
        article.summary = summary
        modelContext.insert(article)
        try? modelContext.save()
        WidgetCenter.shared.reloadAllTimelines()
        dismiss()
    }
}
