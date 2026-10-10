# POS Offline App

A Flutter point-of-sale (POS) application prototype with an Arabic interface, local database storage, product management, barcode-oriented search, a shopping cart, and invoice checkout.

## Current implementation

The source currently includes:
- Arabic UI and right-to-left localization delegates.
- Product listing and search by product name or barcode.
- A dialog for adding products.
- A Riverpod-managed cart with quantity updates, discount and tax calculations.
- Local SQLite tables for categories, products, invoices, invoice items, and settings.
- Invoice checkout that saves the invoice and its line items in a database transaction.
- Database factory configuration intended for Android/iOS and desktop/web targets.

## Technology

- Flutter / Dart
- Riverpod for state management
- SQLite through sqflite
- sqflite_common_ffi and sqflite_common_ffi_web for additional platforms

## Important limitations

This repository should be treated as a work in progress, not a production-ready POS system. The checkout code now rejects invalid sale-line data and prevents selling more units than are in stock; the database transaction is intended to roll back the invoice and all stock changes if any line fails. Duplicate barcode inserts now fail instead of replacing an existing product row. These safeguards still need automated and end-to-end testing. Invoice-total consistency, database migration, platform-specific database support, and broader error handling also need review. The current implementation does not yet demonstrate multi-device synchronization or a cloud backend.

A destructive startup instruction that deleted `pos_database.db` at every launch has been removed. The app should now open the existing local database instead of intentionally erasing it on startup. This change has been committed but has not been runtime-tested in this review.

## Run locally

1. Install Flutter and the platform tools required for your target.
2. Clone this repository.
3. Run `flutter pub get`.
4. Run `flutter analyze`.
5. Run `flutter test`.
6. Launch on a supported device or emulator with `flutter run`.

Database behavior should be tested with sample data on a development copy before using this application for real sales. Keep backups of any existing database.

## License

No explicit project license is currently documented in this README. Add a license file before distributing the application publicly.
