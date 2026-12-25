# Filmcard im App Store

Stand: 25.12.2026 (Regeln in der Fassung vom 16.10.2026). Was Apple prüft, was dafür erledigt ist und was noch fehlt. Regeln: [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/).

## Stand

| Erledigt | Punkt | Apples Regel |
|---|---|---|
| ✅ | Eigener Name, eigenes Icon, eigene Bundle-ID; das alte Icon des Originals ist aus dem Projekt gelöscht | 4.1(c) |
| ✅ | Eigener Dokumenttyp `.filmcard`; `.fujirecipe` lässt sich weiter öffnen | – |
| ✅ | Demo-Kamera und Demo-Karte stehen offen auf dem Camera-Tab | 2.1(a) |
| ✅ | Keine Hintergrundmodi, keine Standortabfrage, kein Sync-Schalter ohne Funktion | 2.5.4 |
| ✅ | Datenschutzerklärung 1.4, in der App verlinkt; Privacy Manifest „keine Daten erhoben“ | 5.1.1(i) |
| ✅ | Danksagungen sprechen für Filmcard und nennen das Original | Apache 2.0 |
| ✅ | Settings ▸ About ▸ Support öffnet bevier.cloud/filmcard mit Hilfe und Kontakt, dieselbe Seite wie die Support-URL | 1.5 |
| ✅ | Die Designgalerie mit Filmnamen anderer Marken steckt nur in Debug-Builds | 2.1(a), 5.2.1 |
| ✅ | Starter-Rezepte: „SUNLIGHT 100“ hat eigene Werte, „Acros Pro“ behält seinen Namen (Philipp, 25.12.2026) | 5.2.1 |
| ✅ | Der Xcode-Cloud-Workflow „TestFlight“ erzeugt einreichbare Builds (25.12.2026) | – |
| ✅ | Gerätetest mit der X100VI ohne Abstürze (Build 29, 25.12.2026) | 2.1(a) |
| ✅ | Markensuche durch Philipp (24.12.2026): beim EUIPO kein Treffer, beim DPMA keine aktive Marke „Filmcard“ | 5.2.1 |
| ☐ | iPad-Screenshots; Beschreibung, iPhone-Screenshots und Support-URL sind eingetragen | 2.3 |
| ✅ | Beispieldatei und Kameravideo für die Prüfer sind hochgeladen | 2.1(a) |

## Unterschied zum Original

Das Original „The Fuji Cookbook“ (Grove House Studio) steht kostenlos im App Store. Regel 4.1(a) lehnt Apps ab, die eine andere nur leicht verändern, Regel 4.3(b) Apps, die sich von vorhandenen nicht unterscheiden. **Das ist das größte Risiko bei der Prüfung.** Auch andere Apps laden Rezepte per USB auf die Kamera; für sich genommen ist keine Hauptfunktion von Filmcard einmalig (App-Store-Suche, 24.12.2026). Die Beschreibung sagt deshalb nie „einzige“ oder „erste“ und zeigt mit den Screenshots, was Filmcard zusammenbringt:

1. **Light Table:** Fotos von der Speicherkarte über USB importieren, nach Tagen, mit Filmsimulation je Bild, nur neue Bilder, RAF oder JPEG, in Fotos oder einen Ordner.
2. **Rolls:** sieben feste Plätze C1–C7, leere erlaubt, als Ganzes auf die Kamera ladbar.
3. **Eigene Gestaltung:** Archivkarten mit fortlaufender Nummer, Camera-Tab als Instrument, Darkroom.
4. **iPhone Duo:** ein Layout, das das Klappen übersteht.

Location Track und Geotagging wären der deutlichste Unterschied gewesen und fehlen in Version 1. Umso wichtiger ist der Light Table.

Name, Icon, Bilder und Texte des Originals kommen im Store nicht vor. „Fujifilm“ und Kameranamen stehen im Untertitel („Filmrezepte für Fujifilm“, Philipp, 24.12.2026) und in der Beschreibung, um die Kompatibilität zu nennen; die Beschreibung enthält den Hinweis, dass keine Verbindung zu Fujifilm besteht.

## Prüfhinweise für App Review (Entwurf, Englisch)

> Filmcard works with Fujifilm X and GFX cameras over USB-C. No account is needed, and you can review it without a camera:
>
> 1. **Recipes tab:** a new library offers four starter recipes and a roll.
> 2. **Camera tab ▸ Connect Demo Camera:** a simulated camera inside the app. It runs the same reading, writing and read-back code as a real one. Pick a slot (C1–C7), load a recipe into it, then use Undo Last Push.
> 3. **Rolls tab:** open a roll and load it onto the Demo Camera. All its slots are written in one go.
> 4. **Darkroom tab ▸ Develop**, with the Demo Camera connected: choose the attached RAF file and a recipe. A real camera develops the photo with its own processor. The Demo Camera returns a drawn placeholder image labelled with the settings.
> 5. **Disconnect, then Camera tab ▸ Light Table (Demo Card):** sample pictures from a simulated memory card. Select some and import them to Photos or a folder.
>
> The attached video shows the same steps with a real X100VI.
>
> **Permissions.** Camera: iOS requires it for cameras connected over USB; the app never uses the device's own camera. Add to Photos: only to save developed and imported photos. The app never asks for the location; the purpose string is there because code for a later feature references the API.
>
> **Diagnostic tools.** Settings ▸ Show Diagnostic Tools is off by default. It adds read-outs and slot write tests for unusual camera problems to the Camera and Darkroom tabs. Nothing is sent anywhere.
>
> **Relation to Fuji Cookbook.** Filmcard is based on the open-source project Fuji Cookbook (Apache License 2.0), which is credited in Settings ▸ About ▸ Acknowledgments. It has its own name, icon and design, and adds features the original doesn't have: importing photos from the camera's memory card (Light Table) and rolls with seven fixed slots.
>
> Filmcard is not affiliated with FUJIFILM Corporation.

## Was die Prüfer zusätzlich brauchen

- **Eine RAF-Datei**, ein eigenes Foto von Philipp. Ohne sie lässt sich „Develop“ nicht ausprobieren. Anhang in App Store Connect.
- **Ein kurzes Video** mit der echten X100VI: verbinden, Rezept laden, entwickeln, Fotos importieren.

## Einstellungen in App Store Connect

- **Händlerstatus (EU):** kein Händler (Philipp, 24.12.2026). Ohne diese Angabe erscheint die App nicht in der EU.
- **Altersfreigabe:** alle Fragen mit Nein, ergibt 4+.
- **Verfügbarkeit auf Mac und Apple Vision Pro abwählen:** Apple schaltet beides für iPad-Apps von selbst ein, geprüft ist die App dort nicht.
- **Verschlüsselung:** beantwortet die `Info.plist` (`ITSAppUsesNonExemptEncryption = false`).
- **Lizenz:** Apples Standard-EULA, wie in der App verlinkt.

## Angaben zum Datenschutz in App Store Connect

„Data Not Collected“, passend zu `PrivacyInfo.xcprivacy`. URL der Erklärung: `https://github.com/philippbev/filmcard/blob/main/docs/privacy-policy.md`. Wird das Repo umbenannt, ändern sich die URL hier, in `SettingsView.privacyPolicyURL` und in App Store Connect.
