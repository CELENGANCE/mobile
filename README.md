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

## Secure Storage

The project includes `flutter_secure_storage` for secure storage of sensitive values such as authentication tokens.

Sensitive credentials should not be stored in `shared_preferences`.

## Current Implementation Notes

- Flutter and Dart are used for mobile application development.
- Riverpod is used for transaction state management.
- Drift is used for structured local transaction storage.
- The Figma design is available in the link above.

