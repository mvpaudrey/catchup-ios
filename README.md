# CatchUp 📚✨

Application iOS native pour rester à la page de ta veille technologique :
tu copies un article depuis une newsletter, tu le colles dans CatchUp, et
l'app gère ta lecture — tags, progression, résumés, widgets et Siri.

## Fonctionnalités

- **Collage d'articles** — bouton *Coller* qui extrait automatiquement le
  titre, l'URL source et estime le temps de lecture (220 mots/min).
- **Tags colorés** — catégorisation libre (SwiftUI, IA, Backend…), filtres
  et compteurs « à lire » par tag.
- **Mode lecture** — progression suivie au défilement, favoris,
  reprise de lecture depuis l'accueil.
- **Apple Intelligence** (FoundationModels, 100 % sur l'appareil) — résumé
  en 2-3 phrases et suggestion de tags, avec repli par mots-clés quand le
  modèle est indisponible.
- **Synchronisation CloudKit** — SwiftData + base privée iCloud, mêmes
  données sur tous tes appareils.
- **Widgets** — écran d'accueil (small/medium/large avec bouton interactif
  « marquer comme lu ») et écran verrouillé (inline, circulaire,
  rectangulaire).
- **Live Activity** — session de lecture sur l'écran verrouillé et dans la
  Dynamic Island : progression + chrono.
- **App Intents & Raccourcis** — « Ajoute un article dans CatchUp »,
  « Où en est ma veille », ouverture directe de l'écran d'ajout.
- **Control Center** — contrôle « Coller dans CatchUp ».
- **Stats** — articles lus, minutes de lecture, streak et graphique
  Swift Charts des 14 derniers jours.
- **TipKit** — coup de pouce à la première utilisation.

## Prérequis

- **Xcode 26** (Swift 6.2, mode langage Swift 6, isolation `MainActor` par
  défaut, concurrence « approachable »)
- **iOS 26** minimum (Liquid Glass, FoundationModels)
- Un compte développeur Apple pour CloudKit, les App Groups et les push

## Mise en route

1. Ouvre `CatchUp.xcodeproj` dans Xcode 26.
2. Sélectionne ton équipe de développement pour les deux cibles
   (*CatchUp* et *CatchUpWidgetsExtension*) — la signature est automatique.
3. Vérifie que ton compte peut créer les identifiants suivants (adapte-les
   si tu changes le bundle ID `com.cheulah.CatchUp`) :
   - App Group : `group.com.cheulah.CatchUp` (les deux cibles)
   - Conteneur iCloud : `iCloud.com.cheulah.CatchUp` (app uniquement)
4. Lance sur un appareil avec Apple Intelligence activé pour profiter des
   résumés (l'app fonctionne sans, avec un repli par mots-clés).

## Architecture

| Dossier | Rôle |
|---|---|
| `CatchUp/` | L'app : vues SwiftUI, thème, raccourcis Siri, Apple Intelligence, Live Activity |
| `CatchUpWidgets/` | Extension WidgetKit : widgets, Live Activity UI, contrôle Control Center |
| `Shared/` | Compilé dans les deux cibles : modèles SwiftData, store partagé (App Group), attributs d'activité, intents communs |
| `Configs/` | Entitlements et Info.plist de l'extension |

Choix techniques notables :

- Le store SwiftData vit dans l'App Group ; l'app l'ouvre avec
  `cloudKitDatabase: .private(...)`, les widgets l'ouvrent en local
  (`.none`) pour ne pas démarrer le moteur de sync dans l'extension.
- Conformité CloudKit : toutes les propriétés des modèles ont une valeur
  par défaut et les relations sont optionnelles.
- Chaque article porte un `uuid` propre, utilisé par les intents des
  widgets interactifs (`MarkArticleReadIntent`).
- Le contrôle Control Center pose un drapeau dans l'App Group puis ouvre
  l'app, qui présente l'écran d'ajout (`RootView.consumeAddArticleFlag`).
