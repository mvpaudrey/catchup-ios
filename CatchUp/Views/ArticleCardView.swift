import SwiftUI

/// Carte d'article réutilisée sur l'accueil et dans la bibliothèque.
struct ArticleCardView: View {
    let article: Article

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                Text(article.title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                Spacer(minLength: 8)
                if article.isFavorite {
                    Image(systemName: "star.fill")
                        .font(.caption)
                        .foregroundStyle(.yellow)
                }
                if !article.isRead {
                    Circle()
                        .fill(Color.accentColor)
                        .frame(width: 9, height: 9)
                        .padding(.top, 5)
                }
            }

            Text(article.excerpt)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.leading)
                .lineLimit(2)

            HStack(spacing: 8) {
                if !article.sourceName.isEmpty {
                    Text(article.sourceName)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }
                Label("\(article.estimatedMinutes) min", systemImage: "clock")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                ForEach(article.displayTags.prefix(2)) { tag in
                    TagChip(name: tag.name, colorHex: tag.colorHex)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .catchUpCard()
    }
}
