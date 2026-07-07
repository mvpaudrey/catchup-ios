import Foundation
import SwiftData

/// Point d'accès unique au conteneur SwiftData, partagé entre l'app,
/// les App Intents et l'extension de widgets via un App Group.
/// L'app synchronise avec CloudKit ; les widgets lisent le même store
/// en local, sans démarrer le moteur de synchronisation.
enum SharedStore {
    static let appGroupID = "group.com.cheulah.CatchUp"
    static let cloudContainerID = "iCloud.com.cheulah.CatchUp"
    static let addArticleFlagKey = "catchup.presentAddArticle"

    static var defaults: UserDefaults {
        UserDefaults(suiteName: appGroupID) ?? .standard
    }

    static var storeURL: URL {
        guard let base = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID) else {
            return URL.documentsDirectory.appending(path: "CatchUp.store")
        }
        return base.appending(path: "CatchUp.store")
    }

    private static var isWidgetProcess: Bool {
        Bundle.main.bundleIdentifier?.hasSuffix(".Widgets") == true
    }

    static let container: ModelContainer = {
        let schema = Schema([Article.self, Tag.self])
        let cloudKit: ModelConfiguration.CloudKitDatabase = isWidgetProcess ? .none : .private(cloudContainerID)
        do {
            let configuration = ModelConfiguration("CatchUp", schema: schema, url: storeURL, cloudKitDatabase: cloudKit)
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            // Dernier recours : store local sans CloudKit, pour ne jamais
            // empêcher le lancement (ex. compte iCloud absent en simulateur).
            let fallback = ModelConfiguration("CatchUp", schema: schema, url: storeURL, cloudKitDatabase: .none)
            do {
                return try ModelContainer(for: schema, configurations: [fallback])
            } catch {
                fatalError("Impossible de créer le ModelContainer CatchUp : \(error)")
            }
        }
    }()
}
