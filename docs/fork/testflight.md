# TestFlight einrichten

Stand: 24.12.2026. Einmalig nötig, bevor der Workflow [`testflight.yml`](../../.github/workflows/testflight.yml) hochladen kann. Der Upload selbst ist noch nicht erprobt, weil dafür die Mitgliedschaft fehlt.

## Xcode Cloud (Entscheidung 24.12.2026)
Tests und TestFlight laufen künftig über Xcode Cloud, GitHub bleibt als Reserve. Der Schlüssel für App Store Connect entfällt damit, denn Xcode Cloud signiert selbst. Eingerichtet ist es noch nicht.

- **Skripte:** `ci_scripts/ci_post_clone.sh` schreibt `Config/Local.xcconfig` mit dem Team und den Entitlements ohne iCloud und bricht ab, wenn das iOS-SDK älter als 27.1 ist. `ci_scripts/ci_post_xcodebuild.sh` prüft nach dem Archivieren, ob die signierte App ihre App Group noch hat.
- **Einrichten:** einmal in Xcode, Report Navigator ▸ Cloud ▸ Get Started. Dafür ein Projekt öffnen, dessen `Config/Local.xcconfig` keine eigene `APP_IDENTIFIER_BASE` setzt, sonst richtet Xcode die falsche App ein. GitHub nur für dieses Repo freigeben.
- **Workflow „Tests“:** Änderungen an Pull Requests und an `main`, Aktion Test auf dem iPhone 17 Pro.
- **Workflow „TestFlight“:** nur von Hand auf `main`, Aktion Archive, nur interne Tester.
- **Xcode-Version** ausdrücklich auf 27.1 oder neuer stellen, nicht auf „Latest Release“.

Die Abschnitte 1.4, 2 und 3 unten beschreiben den Weg über GitHub, falls Xcode Cloud nicht klappt.

## 1. Apple
1. Im [Apple Developer Program](https://developer.apple.com/programs/enroll/) anmelden (99 USD im Jahr). Als Privatperson steht der bürgerliche Name als Anbieter im App Store.
2. Unter [Certificates, Identifiers & Profiles ▸ Identifiers](https://developer.apple.com/account/resources/identifiers/list) anlegen:
   - App Group `group.cloud.bevier.filmcard`
   - App ID (explizit) `cloud.bevier.filmcard`, Capability **App Groups** mit dieser Gruppe. iCloud und Push bleiben vorerst aus.
3. In [App Store Connect](https://appstoreconnect.apple.com/apps) unter Apps ▸ „+“ ▸ New App: Plattform iOS, Name „Filmcard“, Sprache Englisch, Bundle-ID `cloud.bevier.filmcard`, SKU `filmcard`. Hier zeigt sich, ob der Name frei ist. Falls nicht, vor dem ersten Upload stoppen.
4. Unter [Users and Access ▸ Integrations](https://appstoreconnect.apple.com/access/integrations/api) einen **Team Key** mit der Rolle **Admin** erzeugen. Ohne Admin kann der Schlüssel nicht mit Apples verwaltetem Zertifikat signieren. Die `.p8`-Datei lässt sich nur einmal laden: sicher aufbewahren, nie committen, nie in einen Chat kopieren.
5. In App Store Connect ▸ Filmcard ▸ TestFlight eine interne Testgruppe mit dir selbst anlegen.

## 2. GitHub
1. Unter [Settings ▸ Environments](https://github.com/philippbev/filmcard/settings/environments) die Umgebung `testflight` anlegen. „Deployment branches“ auf `main` beschränken und dich als „Required reviewer“ eintragen, damit kein Upload ohne deine Freigabe läuft.
2. In dieser Umgebung drei **Secrets** anlegen:

   | Name | Inhalt |
   |---|---|
   | `ASC_KEY_ID` | Key ID des Schlüssels |
   | `ASC_ISSUER_ID` | Issuer ID (steht über der Schlüsselliste) |
   | `ASC_PRIVATE_KEY` | gesamter Text der `.p8`-Datei, samt BEGIN- und END-Zeile |

3. Unter [Settings ▸ Actions ▸ Variables](https://github.com/philippbev/filmcard/settings/variables/actions) die **Repository-Variable** `APPLE_TEAM_ID` mit der zehnstelligen Team-ID anlegen (developer.apple.com ▸ Account ▸ Membership). Sie ist nicht geheim.

## 3. Hochladen
[Actions ▸ TestFlight](https://github.com/philippbev/filmcard/actions/workflows/testflight.yml) ▸ Run workflow auf `main`, dann den Upload freigeben. Danach verarbeitet Apple den Build, und er erscheint in der TestFlight-App.

- Die Build-Nummer kommt aus der Laufnummer des Workflows.
- Die Builds sind nur für interne Tester. Sie lassen sich nicht versehentlich zur Prüfung einreichen.
- iCloud-Sync geht in diesen Builds nicht. Version 1 kommt ohne Sync (Philipp, 24.12.2026), der Schalter ist ausgeblendet.

## 4. Umzug vom bisherigen Build
Filmcard hat eine neue Bundle-ID und erscheint deshalb als zweite App mit leerer Bibliothek neben Darkslide.

1. In Darkslide Settings ▸ Export Recipes and Rolls… wählen, Fotos einschließen und die Datei in Dateien sichern.
2. Filmcard über TestFlight installieren und das Backup in Recipes ▸ Import from File öffnen.
3. Rezepte, Rolls und Fotos vergleichen. Darkslide erst danach löschen.

Das Backup enthält Rezepte und Rolls, auf Wunsch mit Fotos. Location Tracks (in Version 1 ausgeblendet), Einstellungen, die Liste bereits importierter Fotos, im Darkroom entwickelte Bilder und Sicherungen der Kamera-Slots ziehen nicht mit um.
