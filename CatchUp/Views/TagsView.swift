import SwiftData
import SwiftUI

/// Gestion des tags : création avec couleur, renommage, suppression,
/// et navigation vers les articles de chaque tag.
struct TagsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Tag.name) private var tags: [Tag]

    @State private var editingTag: Tag?
    @State private var isCreating = false

    var body: some View {
        NavigationStack {
            List {
                ForEach(tags) { tag in
                    NavigationLink {
                        TagArticlesView(tag: tag)
                    } label: {
                        HStack(spacing: 12) {
                            Circle()
                                .fill(Color(hex: tag.colorHex))
                                .frame(width: 14, height: 14)
                            Text(tag.name)
                                .font(.body.weight(.medium))
                            Spacer()
                            if tag.unreadCount > 0 {
                                Text("\(tag.unreadCount) à lire")
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(Capsule().fill(Color(hex: tag.colorHex).opacity(0.16)))
                                    .foregroundStyle(Color(hex: tag.colorHex))
                            }
                            Text("\(tag.articleCount)")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .swipeActions(edge: .trailing) {
                        Button("Supprimer", systemImage: "trash", role: .destructive) {
                            modelContext.delete(tag)
                            try? modelContext.save()
                        }
                        Button("Modifier", systemImage: "pencil") {
                            editingTag = tag
                        }
                        .tint(.blue)
                    }
                }
            }
            .navigationTitle("Tags")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Nouveau tag", systemImage: "plus") {
                        isCreating = true
                    }
                }
            }
            .overlay {
                if tags.isEmpty {
                    ContentUnavailableView(
                        "Aucun tag",
                        systemImage: "tag",
                        description: Text("Crée des tags pour catégoriser ta veille : SwiftUI, IA, Backend…")
                    )
                }
            }
            .sheet(isPresented: $isCreating) {
                TagEditorSheet(tag: nil)
            }
            .sheet(item: $editingTag) { tag in
                TagEditorSheet(tag: tag)
            }
        }
    }
}

/// Création / édition d'un tag : nom + couleur de la palette.
struct TagEditorSheet: View {
    let tag: Tag?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var existingTags: [Tag]

    @State private var name = ""
    @State private var colorHex = Tag.palette[0]

    var body: some View {
        NavigationStack {
            Form {
                Section("Nom") {
                    TextField("Ex. SwiftUI, IA, Backend…", text: $name)
                }

                Section("Couleur") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 44))], spacing: 12) {
                        ForEach(Tag.palette, id: \.self) { hex in
                            Button {
                                colorHex = hex
                            } label: {
                                Circle()
                                    .fill(Color(hex: hex))
                                    .frame(width: 36, height: 36)
                                    .overlay {
                                        if colorHex == hex {
                                            Image(systemName: "checkmark")
                                                .font(.footnote.bold())
                                                .foregroundStyle(.white)
                                        }
                                    }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle(tag == nil ? "Nouveau tag" : "Modifier le tag")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Enregistrer", action: save)
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                if let tag {
                    name = tag.name
                    colorHex = tag.colorHex
                } else {
                    colorHex = Tag.nextPaletteColor(existing: existingTags)
                }
            }
        }
        .presentationDetents([.medium])
    }

    private func save() {
        let cleaned = name.trimmingCharacters(in: .whitespaces)
        if let tag {
            tag.name = cleaned
            tag.colorHex = colorHex
        } else {
            modelContext.insert(Tag(name: cleaned, colorHex: colorHex))
        }
        try? modelContext.save()
        dismiss()
    }
}

/// Articles d'un tag donné.
struct TagArticlesView: View {
    let tag: Tag

    private var articles: [Article] {
        (tag.articles ?? []).sorted { $0.dateAdded > $1.dateAdded }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                ForEach(articles) { article in
                    NavigationLink {
                        ArticleDetailView(article: article)
                    } label: {
                        ArticleCardView(article: article)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(tag.name)
        .overlay {
            if articles.isEmpty {
                ContentUnavailableView(
                    "Aucun article",
                    systemImage: "tag",
                    description: Text("Aucun article ne porte encore ce tag.")
                )
            }
        }
    }
}
