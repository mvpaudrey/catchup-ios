import Foundation
import SwiftData

/// Un tag de catégorisation (ex. SwiftUI, IA, Backend), avec sa couleur.
@Model
final class Tag {
    var name: String = ""
    var colorHex: String = "#6D5CFF"
    var dateCreated: Date = Date.now

    @Relationship(inverse: \Article.tags)
    var articles: [Article]? = []

    init(name: String, colorHex: String = "#6D5CFF") {
        self.name = name
        self.colorHex = colorHex
        self.dateCreated = .now
    }
}

extension Tag {
    var articleCount: Int { articles?.count ?? 0 }

    var unreadCount: Int { (articles ?? []).count { !$0.isRead } }

    /// Palette proposée pour les nouveaux tags.
    static let palette: [String] = [
        "#6D5CFF", "#00C7BE", "#FF9F0A", "#FF375F",
        "#30D158", "#64D2FF", "#BF5AF2", "#FFD60A",
    ]

    static func nextPaletteColor(existing: [Tag]) -> String {
        let used = Set(existing.map(\.colorHex))
        return palette.first { !used.contains($0) } ?? palette[existing.count % palette.count]
    }
}
