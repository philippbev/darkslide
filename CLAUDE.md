# Filmcard

Fork von zgrimz/fuji-cookbook von Philipp (Fujifilm X100VI), Name **Filmcard** (bis 24.12.2026 Darkslide). Ziel: Veröffentlichung im App Store, vor allem für den Alltag mit der X100VI. Repo: https://github.com/philippbev/filmcard (bis 24.12.2026 `philippbev/darkslide`, bis 15.11.2026 `philippbev/fuji-cookbook`). Projekt, Targets und Ordner heißen ebenfalls `Filmcard` (bis 24.12.2026 `FujiCookbook`). Der Pflichttest auf `main` kommt aus Xcode Cloud und trägt den Namen von Xcode-Cloud-Produkt (weiter `FujiCookbook`), Workflow und Aktion: Wer einen davon ändert, muss mit Philipps Freigabe auch „Protect main“ anpassen, sonst lässt sich nichts mehr mergen. Native SwiftUI-App für iPhone und iPad; macOS ist on hold. Roadmap: `docs/fork/roadmap.md` (Kopie aus dem claude.ai-Projekt „fuji-cookbook fork“, dort ist die führende Version).

## Mobile first (verbindlich)
- iPhone und iPad haben Vorrang. macOS ist on hold.
- Die Mac-Catalyst-Basis bleibt im Code und darf nicht kaputtgehen: Änderungen müssen weiter für Catalyst kompilieren (`#if`/`isMacCatalystApp`-Zweige mitpflegen).
- Keine Mac-spezifischen Anpassungen und keine Mac-only-Features mehr, bis Philipp den Mac wieder aufnimmt.
- Die App muss auch auf dem iPhone Duo laufen, auf- und zugeklappt (Philipp, 24.12.2026). Aufgeklappt ist die Breite `regular` wie auf dem iPad; Layout nie am Gerätetyp festmachen, und offene Ansichten und ungespeicherte Änderungen müssen das Klappen überstehen.
- Neue Features werden auf dem iPhone gebaut und getestet: Simulator (iPhone 17 Pro) für die laufende Arbeit, das eigene iPhone für Gerätetests.

## Sprache
- Mit Philipp auf Deutsch kommunizieren. Code, Kommentare und Commit-Messages auf Englisch (wie im Upstream).

## Build & Test
- Xcode 27.1+ (Tests und TestFlight laufen in Xcode Cloud, GitHub ist Reserve): Erst mit dem iOS-SDK 27.1 nutzt die App das aufgeklappte Display des iPhone Duo ganz. iOS-SDK 26 hinter Availability-Checks, Deployment Target iOS 17, Swift 5, keine Drittanbieter-Abhängigkeiten.
- Einmalig: `cp Config/Local.example.xcconfig Config/Local.xcconfig`, dort `DEVELOPMENT_TEAM` (Personal Team fürs eigene iPhone) und `APP_IDENTIFIER_BASE` setzen. Die ausgelieferte Bundle-ID ist `cloud.bevier.filmcard` (`Config/Base.xcconfig`); sie bleibt nach dem ersten Upload fest. Philipps bisherige Installation nutzt `cloud.bevier.fujicookbook`: eine andere ID öffnet eine leere Bibliothek, also vorher Backup exportieren.
- TestFlight: Xcode-Cloud-Workflow „TestFlight“, in App Store Connect von Hand auf `main` gestartet; Anleitung in `docs/fork/testflight.md`. `.github/workflows/testflight.yml` ist nur die Reserve.
- Tests (keine Hardware nötig), Simulator an die lokal verfügbaren anpassen:
  `xcodebuild test -scheme Filmcard -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -collect-test-diagnostics never`
- Nach jeder Änderung bauen und die betroffenen Tests laufen lassen; vor einem Merge die ganze Suite.
- Kamera ohne Hardware: Camera-Tab ▸ Connect Demo Camera (ohne Diagnose-Schalter, auch für Apples Prüfer; `DemoEntry`).
- Mac (Mac Catalyst, ohne Apple-Team): `scripts/run-mac.sh` baut, signiert lokal mit `Config/LocalMac.entitlements` und startet. Dieser Build hat eine eigene Bibliothek (`SharedContainer`), kein iCloud und keinen USB-Kamerazugriff (`SharedContainer.isLocalMacBuild`). Mac-UI-Prüfung: Menüs per `osascript`/System Events, Fenster per `screencapture -l`.

## Niemals committen
- `Config/Local.xcconfig` (git-ignored)
- ein `DEVELOPMENT_TEAM` in `project.pbxproj` (Signing nur über `Local.xcconfig`, nicht über den Xcode-Signing-Pane)

## Struktur
- `Shared/` – Modelle (Recipe, Chapter, RecipeFile/PortableChapter), Import, Matching, Design-Tokens
- `Filmcard/Camera/` – PTP-Protokoll, Session, Slots lesen/schreiben, RAW-Konvertierung, Diagnose
- `Filmcard/Features/` – UI: Library, Editor, Chapters, Camera, Kitchen, Recommender, ImportExport, Settings
- `Filmcard/Support/` – EXIF/MakerNote, RAF-Header, Rendering, Feature Flags

## Feature Flags (`Filmcard/Support/FeatureFlags.swift`)
- `reportsEnabled = false`: Filmcard sammelt keine Berichte/kein Feedback. Ausgeblendet: Send Feedback, Teilen und Support-Adresse im Diagnose-Screen, „Report a Problem“-Hinweise in Camera/Darkroom, der Camera Test. Welche View was zeigt, steht zentral in `ReportSurfaces` – Views lesen `ReportSurfaces.current`, nicht das Flag. Der Diagnosebericht bleibt unter Settings lesbar und kopierbar. Wiedereinschalten nur zusammen mit `docs/privacy-policy.md`.
- `iCloudSyncEnabled = false` und `locationTrackEnabled = false`: nicht in Version 1 (Philipp, 24.12.2026), kommen vielleicht per Update zurück. Ohne Location Track gibt es auch kein Geotagging. Was beim Einschalten sonst noch nötig ist (Hintergrundmodi, Entitlements, Datenschutz), steht am Flag.
- Dateien: Export als `.filmcard` (`cloud.bevier.filmcard.recipe`), `.fujirecipe` bleibt importierbar (Umzug aus Darkslide).
- App Store: Stand, Prüfhinweise und Unterschied zum Original in `docs/fork/app-store.md`.
- Kontakt: `SupportContact.address` = `hello@bevier.cloud`; Settings ▸ About ▸ Support öffnet `SupportContact.pageURL` (Regel 1.5, nicht ausblenden). Datenschutzerklärung: `docs/privacy-policy.md`, in der App auf GitHub verlinkt.
- `docs/` – Protokoll, Rezeptformat, Kameras, CloudKit, Rebranding

## KI-Funktionen
- KI-Scan, Share Extension und Ideas sind entfernt (15.11.2026). Kein Code darf Anthropic, OpenAI oder einen anderen KI-Dienst ansprechen; Neues in diese Richtung vorher mit Philipp klären und `docs/privacy-policy.md` im selben Change anpassen.
- `RetiredAIData` löscht beim Start, was frühere Builds gespeichert haben (API-Keys im Keychain, `ai.*`-Defaults, Screenshot-Inbox). Das SwiftData-Modell `Recommendation` bleibt nur fürs Schema.

## Regeln für Kamera-Code (aus CONTRIBUTING.md, verbindlich)
- Alles, was auf die Kamera schreibt (Push, Undo Last Push, RAW-Conversion-Profil, `CameraModelRegistry`), nur mit besonderer Sorgfalt ändern.
- Safe-Write-Disziplin: vor dem Schreiben lesen, Unbearbeitetes durchreichen, Geschriebenes zurücklesen, nie Werte erfinden.
- Verhalten gegen `MockCameraTransport` testen; `MockCameraFaults` für Fehlerfälle.
- Verifikationsstufe einer Kamera nie ohne Belege vom Gerät anheben.
- Neue Kamera-Funktionen (Foto-Import, Geotagging) lesen nur – Schreibzugriffe auf die Kamera vorher mit Philipp abstimmen.

## Stil
- Code um die Änderung herum matchen; kein Formatter/Linter.
- Kommentare erklären das Warum, im Präsens. Hardware-Belege datieren („X100VI fw 1.31, 2026-11-xx“).
- Jede Verhaltensänderung braucht einen Test.

## Design-System
- Spezifikation: `docs/fork/design-system.md` (v2.8: Hardware-Instrument + technisches Archiv, neutrale Grautöne ohne Farbstich, Signalfarbe Klein-Blau nur für Aktives und die Hauptaktion, Begriffe aus dem Fotolabor). Vor jeder UI-Arbeit lesen. Referenz-PNGs folgen in `docs/fork/design/`.
- Code mit Präfix `DS`: Tokens in `Shared/DesignSystem/`, Komponenten in `Filmcard/DesignSystem/Components/`:
  - Tokens: `DSColor` (`DSColors.swift`), Simulationsfarben als Extension `FilmSimulation.dsStyle`/`dsCode`/`dsFill`/`dsText` (`DSSimulationColors.swift`), `DSFont` + Modifier `dsObjectNumber`/`dsFieldLabel`/`dsMetaMono`/`dsKeyLabel` (feste Größen skalieren über `@ScaledMetric`), `DSSpacing`, `DSRadius`, `DSLine`, `DSSize` (`DSMetrics.swift`), Navigationsleiste `DSAppearance` und `DSSectionLabel` (`DSAppearance.swift`).
  - Komponenten unter `Components/`: `DSHardwareKeyStyle` (`.dsPrimary`, `.dsSecondary`, `DSIconKey`, `DSTextKey`), `DSLED`, `DSSlotKey`, `DSFilmRoll`, `DSKnob`, `DSHardwareSwitchStyle` (`.dsHardware`, `.dsHardwareSwitchOnly`), `DSDevicePanel`, `DSArchiveCard` + Teile, `DSDataFieldRow`, `DSRecipeRow`/`DSArchiveList`, `DSBarcode`, `DSContactSheetTile`/`DSContactSheetGrid`, `DSTag`, `DSFloatingActionBar`, `DSStepHeader`, `DSFlowLayout`, `DSArchiveSection`. Komponenten bekommen Daten nur als Parameter.
  - Vorschau: Settings ▸ Diagnostics ▸ Show Diagnostic Tools ▸ Design System (nur Debug-Builds), plus `#Preview` in jeder Komponenten-Datei.
- Neue UI nur über diese Tokens und Komponenten – keine hartkodierten `Color(...)`/Font-Werte mehr in Views.
- Token-Umstellung ist durch: alle Views nutzen DS-Tokens, `AccentColor` ist `signalText`, die Navigationsleiste nutzt `DSAppearance` (keine Serif mehr). Offen ist Phase 5 der Roadmap: die Layouts nach v2.6, Screen für Screen.
- `Theme` ist entfernt. Hinweise, was die App nicht lesen/schreiben/prüfen konnte, nutzen `DSColor.caution`/`cautionSoft` (im Code; in Spezifikation v2.6 nicht aufgeführt). Ältere gemeinsame Views (`themedCard`, `FilterChip`, `ParamChip`, `SettingsTable`, `OutlineButtonStyle` …) liegen in `Shared/Support/CommonViews.swift` und zeichnen mit DS-Tokens; neue UI nimmt die DS-Komponenten.
- Feste Farben nur noch für Foto-Overlays (Schwarz hinter Bildern, Hilfslinien). Frame & Fit und die Share Cards (`CardPalette`) sind seit 15.11.2026 entfernt.

## Git
- Ein Branch pro Feature (`feature/chapter-share`, `feature/usb-import`, …), PR gegen `main` des Forks.
- Commits mit `git commit -s` (DCO-Sign-off, wie im Upstream).
- Upstream als Remote `upstream` behalten und regelmäßig mergen.
