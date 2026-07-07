import Foundation
import SwiftData

/// Un article de veille technologique collé depuis une newsletter.
/// Toutes les propriétés ont une valeur par défaut et les relations sont
/// optionnelles : c'est une exigence de la synchronisation CloudKit de SwiftData.
@Model
final class Article {
    var uuid: UUID = UUID()
    var title: String = ""
    var content: String = ""
    var summary: String?
    var sourceName: String = ""
    var sourceURL: String?
    var dateAdded: Date = Date.now
    var dateRead: Date?
    var isRead: Bool = false
    var isFavorite: Bool = false
    var readingProgress: Double = 0
    var notes: String = ""
    var tags: [Tag]? = []

    init(
        title: String,
        content: String,
        sourceName: String = "",
        sourceURL: String? = nil,
        tags: [Tag] = []
    ) {
        self.uuid = UUID()
        self.title = title
        self.content = content
        self.sourceName = sourceName
        self.sourceURL = sourceURL
        self.dateAdded = .now
        self.tags = tags
    }
}

extension Article {
    var wordCount: Int {
        content.split(whereSeparator: \.isWhitespace).count
    }

    /// Temps de lecture estimé, sur une base de 220 mots par minute.
    var estimatedMinutes: Int {
        max(1, Int((Double(wordCount) / 220.0).rounded(.up)))
    }

    var displayTags: [Tag] {
        (tags ?? []).sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    var excerpt: String {
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        return String(trimmed.prefix(180))
    }

    var inProgress: Bool {
        !isRead && readingProgress > 0.02
    }

    func markRead() {
        isRead = true
        readingProgress = 1
        dateRead = .now
    }

    /// Extrait un titre plausible depuis un texte collé (première ligne non vide).
    static func suggestedTitle(from text: String) -> String {
        let firstLine = text
            .split(separator: "\n", omittingEmptySubsequences: true)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .first { !$0.isEmpty } ?? "Article sans titre"
        return String(firstLine.prefix(90))
    }

    /// Détecte la première URL présente dans un texte collé.
    static func detectedURL(in text: String) -> String? {
        guard let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) else {
            return nil
        }
        let range = NSRange(text.startIndex..., in: text)
        return detector.firstMatch(in: text, range: range)?.url?.absoluteString
    }
}
