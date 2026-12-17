# Pharmacy App

A Flutter pharmacy inventory and dispensing app for managing medicine stock, dispensing medicines to patients, tracking dispense history, and handling medicine requests.

The project uses **Firebase Authentication** and **Cloud Firestore**, and is structured with a lightweight **MVVM** architecture.

## Landing page

The product landing page is hosted with GitHub Pages at:

**https://itzfady.github.io/Pharmacy-flutter-app/**

Source files live in `docs/` and deploy automatically on changes via `.github/workflows/pages.yml`.

- Bilingual Arabic/English with RTL/LTR layout and persistence.
- Light/dark theme with system preference support and persistence.
- Real dashboard screenshots in `docs/screenshots/` as optimized WebP, generated with `flutter test tool/generate_screenshots_test.dart` (requires `cwebp`; on macOS: `brew install webp`).

## Features

### Authentication
- Email/password login with Firebase Auth.
- Auth gate (routes users to login or home based on session).
- Sign out.
- User-friendly Arabic error messages for common auth failures.

### Inventory management
- View medicine stock in real time (Firestore stream) with offline cache support and syncing status.
- Search medicines by:
  - medicine name
  - active ingredient (API)
  - code
  - barcode
  - category
- Filter by stock status (available, low stock, expiring soon, expired, out of stock) and category.
- Sort by name, nearest expiry, lowest stock, or highest price.
- Add / edit / delete medicines with price, cost, category, barcode, low-stock threshold, and optional batches.
- Batch/lot tracking with FEFO dispensing (earliest expiry first).
- Stock status indicators: available, low stock, expiring soon, expired, out of stock.
- Dashboard counters (available / attention / out of stock) stay in one row on narrow screens.

### Dispense
- Dispense a medicine to a patient from the inventory.
- Validates quantity, patient name, stock, and expiry.
- Shows remaining stock, sale price, and total before/after dispensing.
- Confirmation before saving, plus a receipt dialog with copyable invoice text.
- Uses a Firestore transaction to update stock and batches safely.
- Creates audit log entries automatically.

### Dispense history, returns, and auditing
- Real-time list of dispensed medicines with prices, totals, and returned status.
- Search by patient, medicine, or code.
- Record returns (مرتجع) that restore stock and write an audit entry.
- Stock adjustment screen (add stock or deduct damaged/expired stock with a reason).
- Audit log screen with search and CSV export.

### Reports and alerts
- Sales and profit summary with date filters (today, 7 days, 30 days, all).
- Top-selling medicines.
- Low-stock, out-of-stock, expiring-soon, and expired alerts with suggested reorder quantities.
- Copy reports as CSV (sales, inventory, reorder list) for Excel.

### Egyptian medicine catalog
- Built-in starter catalog of common Egyptian medicines in `assets/data/egyptian_medicines.json`.
- Import screen adds only missing items by code/name without overwriting existing stock.
- Prices in the starter catalog are estimates for review; verify against the latest official pricing before use.

### Backup and import
- Copy a JSON backup of inventory + sales history to the clipboard.
- Copy inventory and sales CSV files.
- Import medicines from a pasted JSON backup (adds missing medicines only).

### Patient prescriptions
- Groups dispensed records by patient name.
- Shows each patient's dispensed medicines, totals, and return status.
- Search by patient or medicine, filter by last 7/30 days.

### Requested medicines
- Add medicine requests (medicine name, patient, quantity).
- View pending and completed requests.
- Mark request as fulfilled / pending.
- Delete requests.

### Roles and security
- Roles: `admin`, `pharmacist`, `staff` stored at `Users/{uid}` with field `role`.
- UI gates add/edit/delete/adjust/audit actions based on the role (missing role documents default to admin for backward compatibility).
- `firestore.rules` enforces role-based access and makes `AuditLogs` append-only.
- To deploy rules: copy `firebase.rules.example.json` to `firebase.json`, create `Users/{yourUid}` with `role: "admin"`, then run `firebase deploy --only firestore:rules`.

### UI/UX
- Arabic-first interface (RTL).
- In-app light/dark theme toggle.
- Fresh clean design with the existing background image (`assets/images/background.png`).
- Barcode field + barcode search/entry (camera scanner integration is ready for a future plugin).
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
- `InventoryViewModel` — inventory stream, search, filters, sorting, counters, delete, stock adjustments.
- `LoginViewModel` — login and auth error mapping.
- `AddMedicineViewModel` — add/edit medicine with duplicate checks.
- `DispenseViewModel` — dispense validation/action.
- `RequestedMedicinesViewModel` — requests stream/actions.
- `SoldHistoryViewModel` — sold history stream/filter/returns.
- `PrescriptionsViewModel` — patient-grouped prescriptions with period filter.
- `ReportsViewModel` — sales/profit reports, top medicines, reorder alerts, exports.
- `AuditLogViewModel` — audit trail stream/search.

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

## Performance notes

- Uses stream-based real-time updates from Firestore.
- Uses lazy list builders (`SliverList.builder`) for inventory rendering.
- Keeps business logic out of widgets (MVVM ViewModels).
- Disposes controllers/streams/subscriptions.
- Uses Firestore transaction for dispensing to keep stock updates consistent.


## Known local-environment limitation

Flutter/Dart tools may not be available in every environment. If `flutter` is not installed locally, install Flutter first, then run the setup commands above.
