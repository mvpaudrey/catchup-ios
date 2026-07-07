import AppIntents
import SwiftData
import WidgetKit

/// Ajoute un article à la pile depuis Raccourcis, Siri ou la feuille de partage.
struct AddArticleIntent: AppIntent {
    static let title: LocalizedStringResource = "Ajouter un article"
    static let description = IntentDescription("Ajoute un article à ta pile de veille CatchUp.")

    @Parameter(title: "Titre")
    var articleTitle: String?

    @Parameter(title: "Contenu", inputOptions: String.IntentInputOptions(multiline: true))
    var content: String

    @Parameter(title: "Source")
    var sourceName: String?

    static var parameterSummary: some ParameterSummary {
        Summary("Ajouter \(\.$content) à CatchUp") {
            \.$articleTitle
            \.$sourceName
        }
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let resolvedTitle: String
        if let articleTitle, !articleTitle.isEmpty {
            resolvedTitle = articleTitle
        } else {
            resolvedTitle = Article.suggestedTitle(from: content)
        }

        let context = ModelContext(SharedStore.container)
        let article = Article(
            title: resolvedTitle,
            content: content,
            sourceName: sourceName ?? "",
            sourceURL: Article.detectedURL(in: content)
        )
        context.insert(article)
        try context.save()
        WidgetCenter.shared.reloadAllTimelines()

        return .result(dialog: "« \(resolvedTitle) » ajouté à ta pile CatchUp (≈ \(article.estimatedMinutes) min).")
    }
}

/// Fait le point sur la pile de lecture, à la voix ou dans Raccourcis.
struct CatchUpBriefIntent: AppIntent {
    static let title: LocalizedStringResource = "Où en est ma veille"
    static let description = IntentDescription("Résume ce qu'il te reste à lire dans CatchUp.")

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let context = ModelContext(SharedStore.container)
        let descriptor = FetchDescriptor<Article>(
            predicate: #Predicate { $0.isRead == false },
            sortBy: [SortDescriptor(\.dateAdded, order: .reverse)]
        )
        let unread = try context.fetch(descriptor)

        guard let next = unread.first else {
            return .result(dialog: "Tu es à jour, rien à rattraper. 🎉")
        }

        let minutes = unread.reduce(0) { $0 + $1.estimatedMinutes }
        return .result(
            dialog: "Il te reste \(unread.count) article\(unread.count > 1 ? "s" : "") (≈ \(minutes) min). Le prochain : « \(next.title) »."
        )
    }
}

/// Raccourcis exposés à Siri, Spotlight et l'app Raccourcis.
struct CatchUpShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: AddArticleIntent(),
            phrases: [
                "Ajoute un article dans \(.applicationName)",
                "Sauvegarde ça dans \(.applicationName)",
            ],
            shortTitle: "Ajouter un article",
            systemImageName: "plus.circle.fill"
        )
        AppShortcut(
            intent: CatchUpBriefIntent(),
            phrases: [
                "Où en est ma veille dans \(.applicationName)",
                "Qu'est-ce qu'il me reste à lire dans \(.applicationName)",
            ],
            shortTitle: "Ma veille",
            systemImageName: "sparkles"
        )
        AppShortcut(
            intent: OpenAddArticleIntent(),
            phrases: [
                "Colle un article dans \(.applicationName)",
            ],
            shortTitle: "Coller un article",
            systemImageName: "doc.on.clipboard"
        )
    }
}
