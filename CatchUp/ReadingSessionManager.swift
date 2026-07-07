import ActivityKit
import Foundation
import Observation

/// Gère la Live Activity affichée pendant une session de lecture :
/// démarrage à l'ouverture d'un article, mise à jour de la progression
/// (limitée pour ne pas spammer ActivityKit), fin à la sortie.
@Observable
final class ReadingSessionManager {
    private var activity: Activity<ReadingActivityAttributes>?
    private var startedAt: Date = .now
    private var lastSentProgress: Double = 0

    func begin(article: Article) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled, activity == nil else { return }
        startedAt = .now
        lastSentProgress = article.readingProgress
        let attributes = ReadingActivityAttributes(
            articleTitle: article.title,
            estimatedMinutes: article.estimatedMinutes
        )
        let state = ReadingActivityAttributes.ContentState(
            progress: article.readingProgress,
            startedAt: startedAt
        )
        activity = try? Activity.request(
            attributes: attributes,
            content: ActivityContent(state: state, staleDate: nil)
        )
    }

    func update(progress: Double) async {
        guard let activity else { return }
        guard progress - lastSentProgress >= 0.05 || (progress >= 1 && lastSentProgress < 1) else { return }
        lastSentProgress = progress
        let state = ReadingActivityAttributes.ContentState(progress: progress, startedAt: startedAt)
        await activity.update(ActivityContent(state: state, staleDate: nil))
    }

    func end(progress: Double) async {
        guard let activity else { return }
        self.activity = nil
        let state = ReadingActivityAttributes.ContentState(progress: progress, startedAt: startedAt)
        await activity.end(ActivityContent(state: state, staleDate: nil), dismissalPolicy: .immediate)
    }
}
