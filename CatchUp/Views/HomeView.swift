import SwiftData
import SwiftUI
import TipKit

/// Tableau de bord : carte héro avec l'état de la pile, reprise de lecture,
/// et articles à lire du plus récent au plus ancien.
struct HomeView: View {
    @Binding var showAddArticle: Bool

    @Query(
        filter: #Predicate<Article> { $0.isRead == false },
        sort: \Article.dateAdded,
        order: .reverse
    )
    private var unreadArticles: [Article]

    private let addTip = AddFirstArticleTip()

    private var totalMinutes: Int {
        unreadArticles.reduce(0) { $0 + $1.estimatedMinutes }
    }

    private var articleInProgress: Article? {
        unreadArticles
            .filter(\.inProgress)
            .max { $0.readingProgress < $1.readingProgress }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    heroCard

                    if unreadArticles.isEmpty {
                        TipView(addTip)
                        emptyState
                    } else {
                        if let current = articleInProgress {
                            resumeSection(for: current)
                        }
                        unreadSection
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("CatchUp")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Ajouter un article", systemImage: "plus") {
                        showAddArticle = true
                    }
                }
            }
        }
    }

    private var heroCard: some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(LinearGradient.catchUpHero)

            VStack(alignment: .leading, spacing: 6) {
                Label("Ta veille tech", systemImage: "sparkles")
                    .font(.subheadline.weight(.semibold))
                    .opacity(0.9)

                if unreadArticles.isEmpty {
                    Text("Tout est lu 🎉")
                        .font(.system(.largeTitle, design: .rounded, weight: .bold))
                    Text("Colle ton prochain article pour rester à la page.")
                        .font(.subheadline)
                        .opacity(0.9)
                } else {
                    Text("\(unreadArticles.count) article\(unreadArticles.count > 1 ? "s" : "")")
                        .font(.system(.largeTitle, design: .rounded, weight: .bold))
                    Label("≈ \(totalMinutes) min de lecture", systemImage: "clock")
                        .font(.subheadline.weight(.medium))
                        .opacity(0.9)
                }
            }
            .foregroundStyle(.white)
            .padding(24)
        }
        .frame(maxWidth: .infinity)
        .frame(minHeight: 150)
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "doc.on.clipboard")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
            Text("Aucun article en attente")
                .font(.headline)
            Text("Copie un article depuis ta newsletter préférée, puis ajoute-le ici.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button {
                showAddArticle = true
            } label: {
                Label("Coller un article", systemImage: "plus")
                    .font(.body.weight(.semibold))
                    .padding(.horizontal, 8)
            }
            .buttonStyle(.glassProminent)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }

    private func resumeSection(for article: Article) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Reprendre")
                .font(.title3.bold())

            NavigationLink {
                ArticleDetailView(article: article)
            } label: {
                VStack(alignment: .leading, spacing: 10) {
                    Text(article.title)
                        .font(.headline)
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)
                        .lineLimit(2)
                    ProgressView(value: article.readingProgress)
                        .tint(.accentColor)
                    Text("\(Int(article.readingProgress * 100)) % lu · ≈ \(article.estimatedMinutes) min")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .catchUpCard()
            }
            .buttonStyle(.plain)
        }
    }

    private var unreadSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("À lire")
                .font(.title3.bold())

            ForEach(unreadArticles) { article in
                NavigationLink {
                    ArticleDetailView(article: article)
                } label: {
                    ArticleCardView(article: article)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

/// Incite à coller le premier article (TipKit).
struct AddFirstArticleTip: Tip {
    var title: Text {
        Text("Colle ta première trouvaille")
    }

    var message: Text? {
        Text("Copie un article depuis ta newsletter préférée : CatchUp s'occupe du titre, du temps de lecture et des tags.")
    }

    var image: Image? {
        Image(systemName: "doc.on.clipboard")
    }
}
