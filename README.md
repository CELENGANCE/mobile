## Local Database and Offline Support

Celengance Mobile uses Drift as its local database for structured transaction data.

### Local Transaction Storage
- Transaction data fetched from the backend can be stored in the local database.
- The `lastFetched` field records the fetch time in UTC milliseconds.
- Local transaction data can be loaded when the API request fails.

### Reactive Data Updates
- Drift's `.watch()` stream observes changes in the local transaction table.
- Riverpod manages transaction state and makes updated data available to the UI.

### Offline Support
- The application includes a local-data fallback when fetching transactions from the API fails.
- Full offline transaction creation, editing, and deletion still need to be verified.
- Flutter web uses `web/sqlite3.wasm` and `web/drift_worker.js`; keep these assets in sync with the `sqlite3` and `drift` versions in `pubspec.lock`.

## Secure Storage

The project includes `flutter_secure_storage` for secure storage of sensitive values such as authentication tokens.

Sensitive credentials should not be stored in `shared_preferences`.

## Receipt Images

The add-transaction form offers **Ambil foto** and **Pilih file**. On Android
and iOS, either choice reads receipt text on-device and sends only that text to
the authenticated backend AI endpoint to suggest the merchant, amount, and
category. Review the suggestions before saving; receipt images are not uploaded.

On Flutter Web, **Ambil foto** opens a live browser camera preview and captures
a photo, while **Pilih file** opens the local image picker. The browser flow
does not run the native ML Kit OCR plugin, so enter the transaction details
manually after capturing or selecting an image. Camera access in Chrome
requires the browser's permission and a secure context (HTTPS or localhost).

## Current Implementation Notes

- Flutter and Dart are used for mobile application development.
- Riverpod is used for transaction state management.
- Drift is used for structured local transaction storage.
- The Figma design is available in the link above.


