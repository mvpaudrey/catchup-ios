import SwiftData
import SwiftUI

struct RootView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var showAddArticle = false

    var body: some View {
        TabView {
            Tab("À lire", systemImage: "sparkles") {
                HomeView(showAddArticle: $showAddArticle)
            }
            Tab("Bibliothèque", systemImage: "books.vertical.fill") {
                LibraryView(showAddArticle: $showAddArticle)
            }
            Tab("Tags", systemImage: "tag.fill") {
                TagsView()
            }
            Tab("Stats", systemImage: "chart.bar.xaxis") {
                StatsView()
            }
        }
        .sheet(isPresented: $showAddArticle) {
            AddArticleView()
        }
        .onAppear(perform: consumeAddArticleFlag)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { consumeAddArticleFlag() }
        }
    }

    /// Le Control Center et les raccourcis « Coller un article » posent un
    /// drapeau dans l'App Group avant d'ouvrir l'app : on le consomme ici.
    private func consumeAddArticleFlag() {
        if SharedStore.defaults.bool(forKey: SharedStore.addArticleFlagKey) {
            SharedStore.defaults.set(false, forKey: SharedStore.addArticleFlagKey)
            showAddArticle = true
        }
    }
}

#Preview {
    RootView()
        .environment(ReadingSessionManager())
        .modelContainer(for: [Article.self, Tag.self], inMemory: true)
}
