import SafariServices
import SwiftUI

/// Lecteur web intégré (SFSafariViewController) pour ouvrir l'article
/// original sans quitter l'app : Reader, partage et « Ouvrir dans Safari »
/// sont fournis par le système.
struct SafariView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let configuration = SFSafariViewController.Configuration()
        configuration.entersReaderIfAvailable = true
        return SFSafariViewController(url: url, configuration: configuration)
    }

    func updateUIViewController(_ controller: SFSafariViewController, context: Context) {}
}
