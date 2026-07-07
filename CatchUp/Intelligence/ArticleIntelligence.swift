import Foundation
import FoundationModels

/// Résultat d'analyse d'un article par le modèle embarqué d'Apple Intelligence.
@Generable
nonisolated struct ArticleAnalysis {
    @Guide(description: "Résumé fidèle de l'article en 2 à 3 phrases, en français, direct et informatif.")
    var summary: String

    @Guide(description: "Entre 3 et 5 tags courts (1 à 2 mots) pour catégoriser l'article : technologies, frameworks ou thèmes. Ex. : SwiftUI, IA, Backend.")
    var tags: [String]
}

/// Analyse d'articles via FoundationModels (Apple Intelligence, 100 % sur
/// l'appareil), avec un repli par mots-clés quand le modèle est indisponible.
enum ArticleIntelligence {
    static var isAvailable: Bool {
        switch SystemLanguageModel.default.availability {
        case .available: true
        default: false
        }
    }

    static var unavailabilityMessage: String? {
        switch SystemLanguageModel.default.availability {
        case .available:
            nil
        case .unavailable(.deviceNotEligible):
            "Cet appareil ne prend pas en charge Apple Intelligence."
        case .unavailable(.appleIntelligenceNotEnabled):
            "Active Apple Intelligence dans Réglages pour profiter des résumés."
        case .unavailable(.modelNotReady):
            "Le modèle Apple Intelligence se télécharge, réessaie dans un instant."
        case .unavailable:
            "Apple Intelligence est indisponible pour le moment."
        }
    }

    static func analyze(title: String, content: String) async throws -> ArticleAnalysis {
        let session = LanguageModelSession(instructions: """
            Tu analyses des articles de veille technologique pour l'app CatchUp.
            Tu produis un résumé fidèle en français et des tags de catégorisation
            courts et pertinents. Reste factuel, sans inventer de contenu.
            """)
        let body = String(content.prefix(8000))
        let prompt = "Analyse cet article.\n\nTitre : \(title)\n\nContenu :\n\(body)"
        let response = try await session.respond(to: prompt, generating: ArticleAnalysis.self)
        return response.content
    }

    /// Repli sans IA : détection de technologies connues dans le texte.
    static func fallbackTags(title: String, content: String) -> [String] {
        let text = (title + " " + content).lowercased()
        let vocabulary: [(keyword: String, tag: String)] = [
            ("swiftui", "SwiftUI"), ("swiftdata", "SwiftData"), ("swift", "Swift"),
            ("cloudkit", "CloudKit"), ("widgetkit", "Widgets"), ("xcode", "Xcode"),
            ("ios", "iOS"), ("macos", "macOS"), ("visionos", "visionOS"),
            ("kotlin", "Kotlin"), ("android", "Android"),
            ("javascript", "JavaScript"), ("typescript", "TypeScript"),
            ("react", "React"), ("rust", "Rust"), ("python", "Python"),
            (" ia ", "IA"), ("llm", "IA"), ("machine learning", "IA"),
            ("intelligence artificielle", "IA"), ("apple intelligence", "IA"),
            ("accessibilité", "Accessibilité"), ("accessibility", "Accessibilité"),
            ("design", "Design"), ("backend", "Backend"), ("api", "API"),
            ("sécurité", "Sécurité"), ("security", "Sécurité"),
            ("test", "Tests"), ("performance", "Performance"),
        ]
        var tags: [String] = []
        for entry in vocabulary where text.contains(entry.keyword) && !tags.contains(entry.tag) {
            tags.append(entry.tag)
            if tags.count == 5 { break }
        }
        return tags.isEmpty ? ["À trier"] : tags
    }
}
