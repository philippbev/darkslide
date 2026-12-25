# Filmcard Privacy Policy

**Effective date:** December 25, 2026 · **Version 1.4**

Filmcard is an iPhone and iPad app for Fujifilm X cameras: it keeps film-simulation recipes, writes
them to the camera's custom slots over USB, develops RAW files on the camera, and imports photos
from the camera's memory card. It is an independent fork of Fuji Cookbook. Earlier versions were
called Darkslide.

## 1. Who is responsible

Philipp Bevier, hello@bevier.cloud.

This policy covers Filmcard as I publish it, through Apple's App Store or TestFlight, the app as
built from this repository, and any email you send to that address. If someone else builds and
distributes the app from this source, they are responsible for their build.

## 2. The short version

- **Your data stays on your device.** There is no account and no Filmcard server. The app
  contains no analytics, tracking, advertising or crash-reporting service.
- **Information leaves the device only when you make it:** by saving or sharing files yourself.
  The app doesn't sync with iCloud and doesn't send your data to any AI service.
- **The app doesn't use your location.**
- **Reports and feedback are not collected** at the moment (Section 9).
- I don't sell personal information or use it for advertising.

## 3. What the app stores on your device

- **Your library:** recipes (names, notes, tags, settings, credits), rolls, sample photos you
  add, and photos the camera develops for you.
- **Settings,** including the cameras you marked as yours and the folder you chose for imports.
- **An import list:** for each file already imported from the camera, its name, size and capture
  time, so the Light Table can hide what you already have.
- **Diagnostic information:** app logs, the report from the most recent camera connection, and
  backups of your camera's slot settings. Logs record outcomes, errors and technical identifiers,
  not recipe contents or locations.
- **In the iOS Keychain:** a random value used to code camera serial numbers (Section 6). It uses
  a device-only setting, so it doesn't sync through iCloud Keychain or move to another device in a
  backup.

Device and iCloud backups can include the app's local data under your Apple settings. Some files,
such as developed photos the app recovered after an interrupted save, are visible in the Files app
under Filmcard.

## 4. Permissions the app asks for

- **Camera.** iOS uses this permission for cameras connected over USB. Filmcard asks for it to
  talk to your Fujifilm camera. It never uses the iPhone's or iPad's own camera or microphone.
- **Files and Folders.** iOS asks for this as well before the app can read the connected camera's
  contents.
- **Add to Photos.** Only adding, never reading: to save developed photos and photos imported from
  the camera into your photo library. When you pick a photo (for example a RAW file), the iOS
  picker gives the app only the photos you select.

The app doesn't ask for your location, and doesn't use contacts or Bluetooth.

## 5. Location

This version doesn't record or use your location. Some builds before version 1.3 of this policy could
record a **location track** on the device and write the position into imported photos. If you used
that, the tracks stay in the app's own storage on your device, unused, until you delete the app; the
app never sends them anywhere. Photos that already carry a position keep it.

## 6. Your camera and USB

When you connect a Fujifilm camera over USB, the app talks to it directly, only while it is
connected. It reads what the camera reports about itself (model, firmware, serial number,
capabilities) and the recipes in its custom slots. It writes to those slots only when you push a
recipe, and reads each write back.

- **Developing RAW files:** the app sends the RAW file to the camera, retrieves the JPEG it makes,
  and removes that temporary JPEG from the camera.
- **Importing photos (Light Table):** the app lists the photos on the memory card, shows previews,
  and copies the ones you select to your photo library or to a folder you choose in Files (on the
  device, in iCloud Drive or on an external drive). It never deletes or changes anything on the
  memory card. Files are copied as the camera wrote them, with their metadata (Section 7).

The camera's serial number isn't stored or logged in readable form. The app keeps only a coded
version: a short hash keyed to the random value in this device's Keychain, which never leaves the
device.

## 7. Files you save or share

Exports and shares are copies you make and send where you choose; the app doesn't send them
anywhere itself. This covers recipe and roll exports (`.filmcard`), library backups, camera slot
backups, developed photos and imported photos.

Photos keep the metadata the camera wrote, which can include camera settings and, if the camera or
an earlier build added it, the location. Check a photo before sharing it if that matters to you.

## 8. iCloud

This version has no iCloud sync: your library stays on the device you made it on. What you choose to
save to iCloud Drive, and your device's iCloud backup, are handled by Apple under your Apple
settings; I can't access either.

## 9. Reports and feedback

Filmcard doesn't collect reports or feedback at the moment. The app's diagnostics report
(Settings ▸ Diagnostics Report) can be read and copied on the device but offers no way to send it,
and there is no feedback form.

**Apple** is separate from the app. If you allow it in your device's settings (Privacy & Security ▸
Analytics & Improvements), Apple shares crash reports and usage statistics of App Store apps with
their developers; they don't identify you to me. If you install a TestFlight build, Apple gives me
its crash reports, information about your use of it (such as sessions and device model), and any
feedback or screenshots you send through TestFlight. Apple's own terms and privacy policy cover both.
I use this only to fix and improve the app.

If you email me yourself, I receive your email address, your message and any attachments, and use
them only to answer you. I delete them when they are no longer needed for that, at the latest six
months after our conversation ends. My email is hosted by a third-party provider.

## 10. Your controls

- **Clear Diagnostics:** removes logs and camera test data, including backups
  of your camera's original settings (the app offers to export them first). It keeps what the app
  last wrote to each slot, so it can notice when a slot changed.
- **iOS Settings:** turn off Photos or Camera access for Filmcard at any time.
- **Deleting the app** removes its local data. The serial-coding value in the Keychain can
  survive.

## 11. Your rights

Under the GDPR you have the right to access, correct or delete personal information I hold about
you, to restrict or object to its processing, to receive a copy of it, and to complain to a data
protection authority. In practice the only personal information I can hold is email you sent me;
what Apple shares with me (Section 9) doesn't tell me who you are, and everything else stays on your
device and under your control. To make a request, email hello@bevier.cloud.

Where I process your email, the legal basis is answering your request (Art. 6(1)(b) GDPR) and my
legitimate interest in replying to messages about the app (Art. 6(1)(f) GDPR).

## 12. Changes

When the app changes how it handles information, I update this policy, its date and version. The
history of every change is in this repository.

**Version 1.4** shortens how long I keep emails you send me, from three years at the latest to six
months after our conversation ends.

**Version 1.3** covers the App Store version. It has no location tracks and no iCloud sync, and
exports recipes as `.filmcard` files.

**Version 1.2** gives the app its new name, Filmcard, and describes TestFlight builds.

**Version 1.1** removes the optional AI scan. Earlier builds could send a recipe screenshot to
Anthropic or OpenAI with an API key you entered, also through a Share Extension. Filmcard no
longer has either, and the app contains no code that contacts an AI service. When you first open a
version without them, the app deletes what they stored on the device: API keys in the Keychain, the
AI settings, and screenshots that were waiting to be scanned. Keys you created stay valid at your
provider until you revoke them there.

## 13. Contact

Philipp Bevier · hello@bevier.cloud
