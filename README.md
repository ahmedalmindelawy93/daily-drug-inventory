# Daily Drug Inventory (جرد الأدوية اليومي)

Arabic (RTL) Flutter app for Android. Keep a list of drugs, change quantities
with +/- or by typing an exact number, and export a daily report as PDF or PNG.
Data is stored locally in SQLite and survives restarts.

- Package / application ID: `com.dailydrug.inventory`
- Version: `1.0.0+1`
- Pinned toolchain: Flutter **3.35.7** (Dart 3.9.2), JDK **17**, Gradle **8.12**,
  Android Gradle Plugin **8.9.1**, Kotlin **2.1.0** (the exact defaults of the
  Flutter 3.35.7 project template).

## Features

- Add / edit / delete drugs (name, unit, minimum quantity, starting quantity).
- Quantity: `+` / `-` buttons, or tap the number to type an exact value. Never
  goes below zero. Low stock (at or below the minimum) is highlighted in red.
- Every change is logged, so any date can be reported: closing stock per drug,
  net change that day, and a list of the day's movements.
- Export the report as **PDF** (A4, multi-page if long) or **PNG** through the
  Android share sheet (save to Files, Drive, send via WhatsApp, ...).

## How to push and get the APK

1. (Recommended, needs Flutter locally) run `flutter pub get` once and commit
   the generated `pubspec.lock`. Without it the build still works, but
   dependency versions are resolved fresh on every run. If you cannot run
   Flutter locally, push without it, then download the `pubspec-lock` artifact
   from the first Actions run and commit that file.
2. Create a GitHub repository and push the contents of this folder to `main`.
3. Open the repository's **Actions** tab, select **Build Android APK**, and wait
   for the run to finish (about 5 to 10 minutes the first time).
4. Download the `daily-drug-inventory-apk` artifact from the run page. It
   contains `app-release.apk`.

If a step fails, open the failed step in the run log and send me the error text.

## What the CI workflow does

`.github/workflows/build-apk.yml` runs, in order: checkout, JDK 17, pinned
Flutter, `flutter --version` and `dart --version`, `flutter doctor -v`,
`flutter pub get`, `flutter analyze`, `flutter test`,
`flutter build apk --release`, then verifies the APK exists, is non-empty, has
the expected package name and a valid signature, and uploads it.

`.github/workflows/emulator-test.yml` (manual, "Run workflow") runs
`integration_test/app_test.dart` on an Android emulator: real SQLite database,
add/update quantities, persistence after closing and reopening the database,
and PNG/PDF generation.

## Known limitations

- **Signing:** the release APK is signed with the auto-generated debug key so
  it installs directly. That is fine for sideloading but not for the Play
  Store, which needs your own upload keystore.
- **PDF text is not selectable.** Arabic letters are shaped correctly by
  rendering the report with Flutter's text engine and embedding it as page
  images; the `pdf` package cannot shape Arabic on its own.
- Deleting a drug also deletes its history.
- Exports go through the share sheet (stored in the app cache), not directly
  into a Downloads folder. This avoids needing any storage permission.
- No Android permissions are declared because none are needed (no network, no
  shared storage access).

## Local checks

```bash
python3 tool/verify_project.py   # static checks (needs PyYAML)
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

## Font license

Noto Naskh Arabic, SIL Open Font License 1.1 (see `LICENSE_FONTS.txt`).
