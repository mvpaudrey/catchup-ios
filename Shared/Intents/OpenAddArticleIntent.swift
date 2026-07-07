import AppIntents

/// Ouvre l'app directement sur l'écran d'ajout d'article.
/// Déclenché depuis le Control Center, l'écran verrouillé ou Raccourcis.
struct OpenAddArticleIntent: AppIntent {
    static let title: LocalizedStringResource = "Coller un article"
    static let description = IntentDescription("Ouvre CatchUp sur l'écran d'ajout d'article.")
    static let openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult {
        SharedStore.defaults.set(true, forKey: SharedStore.addArticleFlagKey)
        return .result()
    }
}
