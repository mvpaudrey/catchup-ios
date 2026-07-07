import ActivityKit
import Foundation

/// Attributs de la Live Activity « session de lecture », partagés entre
/// l'app (qui la démarre) et l'extension de widgets (qui l'affiche).
nonisolated struct ReadingActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        /// Progression de lecture, entre 0 et 1.
        var progress: Double
        /// Début de la session, pour afficher un chrono auto-actualisé.
        var startedAt: Date
    }

    var articleTitle: String
    var estimatedMinutes: Int
}
