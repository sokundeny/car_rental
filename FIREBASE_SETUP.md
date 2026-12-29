# Connect the app to Firebase

The Firebase code is already written. You create the project and link it. Run all commands in PowerShell from this folder.

## 1. Create the Firebase project

1. Open https://console.firebase.google.com and choose **Create a project**.
2. Name it (for example `car-rental`). Google Analytics is optional.

## 2. Turn on login

1. Go to **Authentication > Get started > Sign-in method**.
2. Enable **Email/Password**.
3. Enable **Google** and choose a support email.
4. To test in Chrome, open **Authentication > Settings > Authorized domains**
   and add `localhost` if it is not listed.

Apple login also needs a paid Apple Developer account. You can skip it.

## 3. Create the database

1. Go to **Firestore Database > Create database**.
2. Keep the `(default)` database name, choose the location nearest your users
   (it cannot be changed later), and start in **production mode**.
3. Open the **Rules** tab, replace everything with the contents of
   `firestore.rules`, and choose **Publish**.

## 4. Link this app

    npm install -g firebase-tools
    dart pub global activate flutterfire_cli
    firebase login
    flutterfire configure

In `flutterfire configure`, pick your project and the platforms you need
(android, ios, web). If it asks to overwrite `lib/firebase_options.dart`, say
yes. It may also edit `android/app/build.gradle.kts`: undo that change with
`git checkout android`, because the file already handles Firebase.

Then write the settings to `.env`:

    dart run tool/make_env.dart

`.env` and the generated Firebase files are ignored by git.

If `flutterfire` is not recognized, add `%LOCALAPPDATA%\Pub\Cache\bin` to your
PATH and open a new terminal.

## 5. Run with Firebase

    flutter run -d chrome --dart-define-from-file=.env

In VS Code you can choose **Firebase (.env)** under Run and Debug instead.
Without `.env` the app runs in demo mode.

Sign up with a real email. The new user
appears under **Authentication > Users**. The car list is still empty.

## 6. Add the cars

Make yourself an admin to upload the sample cars:

1. In **Authentication > Users**, copy your **User UID**.
2. In **Firestore Database > Data**, choose **Start collection**, name it
   `admins`, paste your UID as the **Document ID**, add any field
   (for example `role` = `admin`), and save.
3. Restart the app, open **Profile**, and tap **Upload sample cars**.

The button only shows while the database has no cars. The uploaded cars belong
to your admin account, so book them from a second account.

Admins manage every car and booking in the **Admin** tab. Car owners choose
**List my car** at sign-up (or **Rent Out My Car** in Profile) and manage only
their own cars and requests in the **My Cars** tab.

## 7. Google login on phones

**Android:** add your SHA-1 key.

1. Run `cd android`, then `.\gradlew signingReport`, and copy the `SHA1` value.
   This needs Android Studio (Android SDK and Java) installed.
2. In **Project settings > Your apps > Android app**, choose
   **Add fingerprint** and paste it.
3. Run `flutterfire configure` again.

**iOS** (needs a Mac): in Xcode, add the `REVERSED_CLIENT_ID` from
`GoogleService-Info.plist` as a URL scheme, and set `GIDClientID` in
`Info.plist` to its `CLIENT_ID`.

## Database layout

| Collection | Document ID | Contents |
|---|---|---|
| `cars` | car id | ownerId, name, brand, price, photos, specifications |
| `bookings` | automatic | userId, ownerId, carId, dates, price, status |
| `users` | user UID | role (`customer` or `owner`), location, favorites |
| `admins` | user UID | anything; its existence makes the user an admin |

If `firestore.rules` changes in the project, publish it again (step 3).

## If something goes wrong

| Message | Fix |
|---|---|
| The app shows demo data | Run it with `--dart-define-from-file=.env` (step 5) |
| You do not have permission / Could not load data | Publish the rules (step 3) |
| Sign-in method is not enabled | Enable it (step 2) |
| Domain not authorized | Add `localhost` (step 2) |
| There are no cars in the database yet | Upload the cars (step 6) |

## Before real customers use it

- Two customers can request the same dates. The app stops an owner confirming
  both, but only a Cloud Function could guarantee it.
- Anyone can sign up as a car owner. Nothing checks who they are.
- Owners pick a bundled photo or paste an https link. Uploading photos from the
  phone needs Firebase Storage.
- The app does not take payments.
