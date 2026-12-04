# Spesa Veloce

A Flutter app for Android and iPhone to track your expenses through the year. It works entirely offline: no server and no account. On Android the release build does not have the permission to access the Internet.

The app is available in English and Italian. By default it follows the phone language (Italian on an Italian phone, English otherwise); the language can also be chosen in **Manage > Language**.

## Download

The Android APK is on the [releases page](https://github.com/feulalorenzo/spesa-veloce/releases/latest), with no need to install Flutter:

1. Download `SpesaVeloce-1.1.apk` on the phone and open it.
2. If Android blocks it, allow installing from this source.
3. Tap **Install**.

For iPhone see [Installing on iPhone](#installing-on-iphone), from Windows or Mac.

## Features

**Overview**
- Total of the month and comparison with the previous month
- Monthly budget progress
- Daily average and month-end forecast (from the 5th)
- Running total chart of the month and spending by category

**Expenses**
- Expenses grouped by day
- Search and filters by period, category and payment method
- Swipe to delete, with undo

**Statistics**
- Spending month by month, with the average
- Running comparison with the previous year
- Categories, each with its own trend
- Days of the week, payment methods, highest expenses and a monthly table

**Manage**
- Overall and per-category monthly budget
- Custom categories (name, icon, color)
- Weekly, monthly or yearly recurring expenses, recorded when due
- Light, dark or system theme
- English, Italian or system language

## Data, export and import

Data is stored in a SQLite database on the phone. On Android automatic backup is turned off; on iPhone the device iCloud backup, if enabled, may include it. Uninstalling the app deletes the data: export a backup now and then.

| Format | Content | Import |
|--------|---------|--------|
| JSON | Full backup: expenses, categories, recurring expenses, budgets, theme and language | Merge with the current data, or replace it |
| CSV | Expenses only | Adds the missing expenses, without duplicates |

The exported CSV follows the app language. In English it uses a comma as separator and a dot for decimals; in Italian a semicolon and a comma, so it opens directly in a spreadsheet set to the same language. When importing, the `Date` and `Amount` columns are required; `Category`, `Description` and `Method` are optional. Column names, built-in categories and payment methods are recognized in both languages. The separators `;`, `,` and tab are accepted, and dates in the `2026-03-05` and `05/03/2026` (day first) formats.

```csv
Date,Amount,Category,Description,Method
2026-03-05,12.50,Groceries,Supermarket,Card
```

Backups made with version 1.0 can still be imported, and installing 1.1 over 1.0 keeps the data.

## Requirements

- Android 7.0 (API 24) or later, or iOS 15 or later
- To build: Flutter 3.50 or later
  - Android: Android SDK 36
  - iOS: macOS with Xcode, or GitHub Actions

## Building

Not needed to use the app on Android: the ready-made APK is in [Download](#download).

### Android

```
flutter pub get
flutter build apk --release
```

The APK is created in `build/app/outputs/flutter-apk/app-release.apk`.

A local build is signed with the debug key of the computer that builds it. An APK signed with a different key does not install over the existing app: export a backup, reinstall the app and import the backup.

#### Publishing a version

The [Release Android](.github/workflows/android.yml) workflow runs the tests, builds the APK and attaches it to a release when a tag is pushed:

```
git tag v1.1
git push origin v1.1
```

To sign every release with the same key, store the debug keystore, base64-encoded, in the repository secret `DEBUG_KEYSTORE_BASE64`. Without the secret each build uses a temporary key and does not install over the previous one.

### iOS

The [Build iOS](.github/workflows/ios.yml) workflow builds the app on a macOS runner and is started by hand:

1. On GitHub open **Actions**, then **Build iOS** and **Run workflow**.
2. When the run finishes, download `SpesaVeloce-ipa` from the Artifacts section of the Summary page.
3. Extract the zip, which contains `SpesaVeloce.ipa`.

On a Mac the same step is `flutter build ios --release --no-codesign`.

The IPA is not signed and must be signed before installing it.

## Installing on iPhone

The IPA built by GitHub Actions is not signed. [Sideloadly](https://sideloadly.io) signs it with an Apple ID and installs it on an iPhone connected with a cable. It works from both Windows and Mac and needs neither Flutter nor Xcode.

Use the Apple ID of the person who will use the iPhone: that person will have to renew the signature.

### From Windows

1. Install iTunes and iCloud from the Apple website (not from the Microsoft Store), and [Sideloadly](https://sideloadly.io).
2. Connect the iPhone with the cable, unlock it and trust the computer.
3. In Sideloadly load `SpesaVeloce.ipa`, select the iPhone, enter your Apple ID and press **Start**.
4. Complete the [iPhone setup](#iphone-setup).

### From Mac

1. Download and install [Sideloadly](https://sideloadly.io) for macOS. On first launch, grant the permissions it asks for.
2. Connect the iPhone with the cable, unlock it and trust the computer.
3. Drag `SpesaVeloce.ipa` into the Sideloadly window, select the iPhone, enter your Apple ID and press **Start**. With two-factor authentication you are also asked for the code received on the iPhone.
4. When it finishes, the Sideloadly log must end with `Done`.
5. Complete the [iPhone setup](#iphone-setup).

### iPhone setup

1. Open the app: iOS shows a warning asking for Developer Mode.
2. Turn on **Settings > Privacy & Security > Developer Mode**. The option appears only after the first app signed by a developer is installed: if it was not there before, it is now at the bottom of the list.
3. The iPhone restarts. After the restart, confirm with **Turn On** and enter the passcode.
4. In **Settings > General > VPN & Device Management** select the Apple ID used for signing and tap **Trust**.

On iOS 15 Developer Mode does not exist and step 4 is enough.

### Renewing the signature

With a free Apple ID the signature lasts 7 days, then the app no longer opens. To renew it, repeat the installation with the same Apple ID: the app is replaced and the data stays. Do not delete the app from the iPhone, because deleting it deletes the data; to be safe, export a backup now and then.

With a paid Apple Developer account the signature lasts one year.

## Tests

```
flutter analyze
flutter test
```

## Project structure

```
lib/
  main.dart       startup and navigation
  l10n.dart       English and Italian texts
  models.dart     expenses, categories, recurring expenses
  legacy.dart     conversion of version 1.0 data
  storage.dart    SQLite database
  store.dart      app state
  stats.dart      statistics
  backup.dart     JSON/CSV export and import
  format.dart     amounts and dates
  theme.dart      colors, icons and theme
  widgets.dart    shared components and charts
  screens/        screens
test/             tests of the logic and the database
```

## Main libraries

- `sqflite`: local database
- `fl_chart`: charts
- `file_picker`: picking and saving files
- `material_ui`: interface components
- `intl`: date and number formats in each language
