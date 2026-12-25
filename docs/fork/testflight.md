# TestFlight

Stand: 25.12.2026. Tests und TestFlight laufen über Xcode Cloud, der erste Build 1.0 (12) ist am 25.12.2026 beim internen Tester angekommen. GitHub bleibt als Reserve (Abschnitte 1.4, 2 und 3). Der Weg über GitHub ist nicht erprobt.

## Neuen Build hochladen
1. In [App Store Connect](https://appstoreconnect.apple.com) Xcode Cloud ▸ FujiCookbook ▸ **Start Build** ▸ Workflow „TestFlight“ ▸ `main`.
2. Nach dem Build verteilt der Workflow ihn an die Testgruppe „Intern“. Er erscheint in der TestFlight-App auf dem iPhone und läuft nach 90 Tagen ab.

## Xcode Cloud
Xcode Cloud signiert selbst, ein Schlüssel für App Store Connect ist nicht nötig.

- **Produkt:** heißt weiter `FujiCookbook`, ist aber mit dem App-Eintrag „Filmcard“ (Apple-ID 6852039596) verknüpft. Der Produktname steckt im Namen des Pflichttests `FujiCookbook | Tests | Test - iOS`. Ändert er sich, muss „Protect main“ mit Philipps Freigabe angepasst werden.
- **Workflows bearbeiten:** in App Store Connect unter Xcode Cloud ▸ FujiCookbook ▸ Workflows. Den Projektpfad als `Filmcard.xcodeproj` eintippen, der Vorschlag mit `/` am Ende wird abgelehnt.
- **Workflow „Tests“:** Änderungen an Pull Requests und an `main`, Aktion Test auf dem iPhone 17 Pro.
- **Workflow „TestFlight“:** nur von Hand auf `main`, Aktion Archive mit dem Schema `Filmcard` und „App Store Connect“ als Distribution Preparation, danach Verteilung an die Gruppe „Intern“. Nur solche Builds dürfen an externe Tester und in den App Store. Der erste Build 1.0 (12) war „TestFlight (Internal Testing Only)“ und bleibt intern.
- **Skripte:** `ci_scripts/ci_post_clone.sh` schreibt `Config/Local.xcconfig` mit dem Team und den Entitlements ohne iCloud und bricht ab, wenn das iOS-SDK älter als 27.1 ist. `ci_scripts/ci_post_xcodebuild.sh` prüft nach dem Archivieren, ob die signierte App ihre App Group noch hat. Der Build ist dann schon hochgeladen: Steht die Aktion auf „Failed“, den Build nicht verteilen.
- **Einladung:** Sie geht an die Adresse des Entwicklerkontos, lässt sich aber auf einem iPhone mit einem anderen Apple-Konto annehmen (Philipp, 25.12.2026).

## Freunde einladen (externe Tester)
1. Einen Build in die externe Gruppe legen. Den ersten Build einer Version [prüft Apple](https://developer.apple.com/help/app-store-connect/test-a-beta-version/invite-external-testers/), spätere oft nicht mehr. Dafür braucht es unter TestFlight ▸ Test Information eine Beschreibung, eine Feedback-Adresse und Kontaktdaten.
2. Nach der Freigabe in der Gruppe den öffentlichen Link einschalten, mit einer Obergrenze für die Zahl der Tester. Wer den Link hat, kann mitmachen; er lässt sich jederzeit abschalten.

## 1. Apple
Die Schritte 1, 2, 3 und 5 sind erledigt (24. und 25.12.2026), Schritt 4 braucht nur der Weg über GitHub.

1. Im [Apple Developer Program](https://developer.apple.com/programs/enroll/) anmelden (99 USD im Jahr). Als Privatperson steht der bürgerliche Name als Anbieter im App Store.
2. Unter [Certificates, Identifiers & Profiles ▸ Identifiers](https://developer.apple.com/account/resources/identifiers/list) anlegen:
   - App Group `group.cloud.bevier.filmcard`
   - App ID (explizit) `cloud.bevier.filmcard`, Capability **App Groups** mit dieser Gruppe. iCloud und Push bleiben vorerst aus.
3. In [App Store Connect](https://appstoreconnect.apple.com/apps) unter Apps ▸ „+“ ▸ New App: Plattform iOS, Name „Filmcard“, Sprache Englisch, Bundle-ID `cloud.bevier.filmcard`, SKU `filmcard`.
4. Unter [Users and Access ▸ Integrations](https://appstoreconnect.apple.com/access/integrations/api) einen **Team Key** mit der Rolle **Admin** erzeugen. Ohne Admin kann der Schlüssel nicht mit Apples verwaltetem Zertifikat signieren. Die `.p8`-Datei lässt sich nur einmal laden: sicher aufbewahren, nie committen, nie in einen Chat kopieren.
5. In App Store Connect ▸ Filmcard ▸ TestFlight eine interne Testgruppe mit dir selbst anlegen.

## 2. GitHub (Reserve)
1. Unter [Settings ▸ Environments](https://github.com/philippbev/filmcard/settings/environments) die Umgebung `testflight` anlegen. „Deployment branches“ auf `main` beschränken und dich als „Required reviewer“ eintragen, damit kein Upload ohne deine Freigabe läuft.
2. In dieser Umgebung drei **Secrets** anlegen:

   | Name | Inhalt |
   |---|---|
   | `ASC_KEY_ID` | Key ID des Schlüssels |
   | `ASC_ISSUER_ID` | Issuer ID (steht über der Schlüsselliste) |
   | `ASC_PRIVATE_KEY` | gesamter Text der `.p8`-Datei, samt BEGIN- und END-Zeile |

3. Unter [Settings ▸ Actions ▸ Variables](https://github.com/philippbev/filmcard/settings/variables/actions) die **Repository-Variable** `APPLE_TEAM_ID` mit der zehnstelligen Team-ID anlegen (developer.apple.com ▸ Account ▸ Membership). Sie ist nicht geheim.

## 3. Hochladen über GitHub (Reserve)
[Actions ▸ TestFlight](https://github.com/philippbev/filmcard/actions/workflows/testflight.yml) ▸ Run workflow auf `main`, dann den Upload freigeben. Danach verarbeitet Apple den Build, und er erscheint in der TestFlight-App.

- Die Build-Nummer kommt aus der Laufnummer des Workflows.
- Die Builds sind nur für interne Tester. Sie lassen sich nicht versehentlich zur Prüfung einreichen.
- iCloud-Sync geht in diesen Builds nicht. Version 1 kommt ohne Sync (Philipp, 24.12.2026), der Schalter ist ausgeblendet.

## 4. Umzug vom bisherigen Build
Die TestFlight-App (`cloud.bevier.filmcard`) erscheint als zweite App mit leerer Bibliothek neben einem vom Mac installierten Build (`cloud.bevier.filmcard.dev`).

1. In der bisherigen App Settings ▸ Export Recipes and Rolls… wählen, Fotos einschließen und die Datei in Dateien sichern.
2. Das Backup in der TestFlight-App in Recipes ▸ Import from File öffnen.
3. Rezepte, Rolls und Fotos vergleichen. Die bisherige App erst danach löschen.

Das Backup enthält Rezepte und Rolls, auf Wunsch mit Fotos. Location Tracks (in Version 1 ausgeblendet), Einstellungen, die Liste bereits importierter Fotos, im Darkroom entwickelte Bilder und Sicherungen der Kamera-Slots ziehen nicht mit um.
