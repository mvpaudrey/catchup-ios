import SwiftUI

extension Color {
    /// Crée une couleur depuis un code hexadécimal "#RRGGBB".
    init(hex: String) {
        var cleaned = hex
        if cleaned.hasPrefix("#") { cleaned.removeFirst() }
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)
        self.init(
            .sRGB,
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }
}

extension LinearGradient {
    /// Dégradé signature de CatchUp (violet → turquoise).
    static var catchUpHero: LinearGradient {
        LinearGradient(
            colors: [Color(hex: "#6D5CFF"), Color(hex: "#00A8A0")],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

/// Carte standard de l'app : fond secondaire, coins continus, ombre douce.
struct CatchUpCard: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color(.secondarySystemGroupedBackground))
                    .shadow(color: .black.opacity(0.06), radius: 8, y: 4)
            )
    }
}

extension View {
    func catchUpCard() -> some View {
        modifier(CatchUpCard())
    }
}

/// Pastille de tag colorée.
struct TagChip: View {
    let name: String
    let colorHex: String
    var isSelected: Bool = false

    var body: some View {
        Text(name)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                Capsule().fill(Color(hex: colorHex).opacity(isSelected ? 0.9 : 0.16))
            )
            .foregroundStyle(isSelected ? .white : Color(hex: colorHex))
            .lineLimit(1)
    }
}
