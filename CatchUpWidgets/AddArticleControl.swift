import AppIntents
import SwiftUI
import WidgetKit

/// Contrôle pour le Control Center ou l'écran verrouillé : ouvre
/// directement l'écran « Nouvel article » de CatchUp.
struct AddArticleControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "com.cheulah.CatchUp.addArticleControl") {
            ControlWidgetButton(action: OpenAddArticleIntent()) {
                Label("Coller un article", systemImage: "doc.on.clipboard.fill")
            }
        }
        .displayName("Coller dans CatchUp")
        .description("Ouvre CatchUp sur l'ajout d'article.")
    }
}
