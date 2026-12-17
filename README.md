# Pharmacy App (تطبيق صيدلية)

A Flutter pharmacy inventory and dispensing app for managing medicine stock, dispensing medicines to patients, tracking dispense history, and handling medicine requests.

The project uses **Firebase Authentication** and **Cloud Firestore**, and is structured with a lightweight **MVVM** architecture.

## Features

### Authentication
- Email/password login with Firebase Auth.
- Auth gate (routes users to login or home based on session).
- Sign out.
- User-friendly Arabic error messages for common auth failures.

### Inventory management
- View medicine stock in real time (Firestore stream).
- Search medicines by:
  - medicine name
  - active ingredient (API)
  - code
- Add new medicines.
- Edit existing medicines.
- Delete medicines (with confirmation).
- Stock status indicators:
  - available
  - low stock
  - expiring soon
  - expired
  - out of stock
- Dashboard counters (available / attention / out of stock).

### Dispense 
- Dispense a medicine to a patient from the inventory.
- Validates quantity and patient name.
- Shows remaining stock before/after dispensing.
- Confirmation before saving.
- Uses a Firestore transaction to update stock safely and prevent race conditions.

### Dispense history 
- Real-time list of dispensed medicines.
- Shows medicine, patient, date, quantity, and code.
- Search by patient name or medicine.

### Patient prescriptions
- Groups dispensed records by patient name.
- Shows each patient's dispensed medicines and totals.
- Search by patient or medicine.

### Requested medicines
- Add medicine requests (medicine name, patient, quantity).
- View pending and completed requests.
- Mark request as fulfilled / pending.
- Delete requests.

### UI/UX
- Arabic-first interface (RTL).
- Fresh clean design with the existing background image (`assets/images/background.png`).
- Loading, empty, and error states.
- Form validation and feedback snackbars/dialogs.

## Architecture (MVVM)

The app follows a simple MVVM separation:

- **Model** (`lib/models/`)
  - Data models and Firestore serialization/parsing.
  - Examples: `Medicine`, `SoldMedicine`, `RequestedMedicine`.

- **View** (`lib/screens/`, `lib/widgets/`)
  - UI only (screens/widgets, rendering, user input).
  - Views listen to ViewModels and display state.

- **ViewModel** (`lib/viewmodels/`)
  - Screen state and presentation logic.
  - Handles loading/error state, filtering/grouping, and user actions.
  - Uses `ChangeNotifier` + `ListenableBuilder` (no external state-management package).

- **Service / Data layer** (`lib/services/`)
  - Firestore/Firebase access.
  - Business data operations (CRUD, streams, dispense transaction).

### Main ViewModels
- `InventoryViewModel` — inventory stream, search, counters, delete.
- `LoginViewModel` — login and auth error mapping.
- `AddMedicineViewModel` — add/edit medicine.
- `DispenseViewModel` — dispense validation/action.
- `RequestedMedicinesViewModel` — requests stream/actions.
- `SoldHistoryViewModel` — sold history stream/filter.
- `PrescriptionsViewModel` — patient-grouped prescriptions.

## Tech stack

- Flutter (Material 3)
- Dart
- Firebase Core
- Firebase Auth
- Cloud Firestore
- flutter_svg
- intl

## Project structure

```text
lib/
  constants/      # App constants/routes/config values
  models/         # Data models (Firestore mapping)
  screens/        # UI screens (Views)
  services/       # Firebase/Firestore data access
  theme/          # App colors and theme
  viewmodels/     # MVVM view models (state/actions)
  widgets/        # Reusable UI components
  firebase_options.dart
  main.dart
```

## Firestore data (backward compatible)

The app keeps existing collection/field names for compatibility with old data.

### Collections
- `Medicines`
- `Sold`
- `Requested`

### Medicine fields
- `Name` (string)
- `API` (string)
- `Date` (string, entry date)
- `Expiration Date` (string)
- `Quantity` (number)
- `Code` (number)
- `Sold` (number)

### Sold fields
- `Product Name`
- `Patient Name` (also reads legacy `Paitient Name`)
- `API`
- `Purchase Date`
- `Code`
- `Sold` (dispensed quantity)

### Requested fields
- `Medicine name`
- `Patient name`
- `Quantity`
- `fulfilled` (bool, new)
- `createdAt` (timestamp, new)

## Getting started

### Prerequisites
- Flutter SDK (stable)
- Dart SDK (compatible with Flutter)
- Firebase project configured for this app

### 1. Install dependencies

```bash
flutter pub get
```

### 2. Firebase configuration

This project expects Firebase config files:

- `android/app/google-services.json`
- `ios/Runner/GoogleService-Info.plist`
- `macos/Runner/GoogleService-Info.plist` (if building macOS)
- `lib/firebase_options.dart`

If you need to (re)link your Firebase account/project locally:

```bash
flutter upgrade
dart pub global activate flutterfire_cli
firebase login
flutterfire configure
```

`flutterfire configure` regenerates `lib/firebase_options.dart` and platform Firebase config files for the selected Firebase project.

### 3. Run the app

```bash
flutter run
```

## Quality checks

```bash
flutter analyze
flutter test
```

## Build

### Android APK

```bash
flutter build apk --release
```

### Android App Bundle

```bash
flutter build appbundle --release
```

## GitHub Releases workflow

A GitHub Actions workflow is included at:

- `.github/workflows/release.yml`

It will:
- run on tag pushes (`v*`) or manual dispatch
- set up Java + Flutter
- run `flutter pub get`, `flutter analyze`, and `flutter test`
- build Android APK and AAB
- upload build artifacts
- publish files to a GitHub Release (when triggered by a tag)

### Publish a release

```bash
git tag v1.0.0
git push origin v1.0.0
```

Or run the workflow manually from GitHub Actions (`workflow_dispatch`).

## Performance notes

- Uses stream-based real-time updates from Firestore.
- Uses lazy list builders (`SliverList.builder`) for inventory rendering.
- Keeps business logic out of widgets (MVVM ViewModels).
- Disposes controllers/streams/subscriptions.
- Uses Firestore transaction for dispensing to keep stock updates consistent.

## Security / production notes

- Do not commit secrets you do not intend to share.
- Firebase client config files may be present for app builds; secure access with Firebase Auth rules and Firestore Security Rules.
- Review Firestore Security Rules before production deployment (restrict read/write access appropriately).

## Known local-environment limitation

Flutter/Dart tools may not be available in every environment. If `flutter` is not installed locally, install Flutter first, then run the setup commands above.
