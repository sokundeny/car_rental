# Car Rental

Flutter car rental app: login and sign up, brand filters and search, car
details, date booking, My Rents, favorites, profile and live chat with car
owners. Owners list their own cars and confirm requests; admins manage
everything.

    flutter pub get
    flutter run -d chrome

This starts in demo mode, with sample cars and no setup. Demo data resets when
the app restarts. Any password of 6 or more characters works:

| Email | Name | Role |
|---|---|---|
| `owner@demo.com` | Jane Smith | Car owner: owns the sample cars, confirms bookings |
| `admin@demo.com` | Mike Johnson | Admin: manages every car and booking |
| any other email | John Doe | Customer |

## Use Firebase

Follow [FIREBASE_SETUP.md](FIREBASE_SETUP.md) to create `.env`, then run:

    flutter run -d chrome --dart-define-from-file=.env

## Project layout

| Path | What it is |
|---|---|
| `lib/screens`, `lib/widgets` | UI |
| `lib/data/backend.dart` | The interface the UI talks to |
| `lib/data/demo_backend.dart` | In-memory demo data |
| `lib/data/firebase_backend.dart` | Firebase Auth and Firestore |
| `firestore.rules` | Database security rules |
