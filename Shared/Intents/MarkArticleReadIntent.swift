import AppIntents
import SwiftData
import WidgetKit

/// Marque un article comme lu. Utilisé par les boutons interactifs des
/// widgets et disponible dans Raccourcis.
struct MarkArticleReadIntent: AppIntent {
    static let title: LocalizedStringResource = "Marquer comme lu"
    static let description = IntentDescription("Marque un article CatchUp comme lu.")

    @Parameter(title: "Identifiant de l'article")
    var articleID: String

    init() {}

    init(articleID: UUID) {
        self.articleID = articleID.uuidString
    }

    func perform() async throws -> some IntentResult {
        guard let uuid = UUID(uuidString: articleID) else { return .result() }
        let context = ModelContext(SharedStore.container)
        let descriptor = FetchDescriptor<Article>(predicate: #Predicate { $0.uuid == uuid })
        if let article = try context.fetch(descriptor).first {
            article.markRead()
            try context.save()
        }
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}
