# Kharcha Kro

<img src="media/logo.png" width="96" alt="Kharcha Kro icon: a hand-scribbled coin with give and take arrows">

A personal money and *udhaar* (debt) tracker for Android and iOS, built with Flutter.
Log spending in two taps, keep track of who owes you and who you owe, settle up with a slide, and get reminded before money is due. Everything works offline and stays on your phone.

<p>
  <img src="media/screenshots/05-home.png" width="200" alt="Home">
  <img src="media/screenshots/06-ledger.png" width="200" alt="Ledger">
  <img src="media/screenshots/08-amount-entry.png" width="200" alt="Amount entry">
  <img src="media/screenshots/10-success.png" width="200" alt="Success">
</p>
<p>
  <img src="media/screenshots/12-person-detail.png" width="200" alt="Person">
  <img src="media/screenshots/13-stats-month.png" width="200" alt="Stats">
  <img src="media/screenshots/17-notifications.png" width="200" alt="Notifications">
  <img src="media/screenshots/18-home-light.png" width="200" alt="Light theme">
</p>

Demo recording: [`media/video/kharchakro-demo.mp4`](media/video/kharchakro-demo.mp4) (login → lend to a person → slide to confirm → success → their balance).
Screenshots and video were captured from the real app (Flutter web build driven by Playwright); the people in them are fictional sample data.

## Features

- **Accounts:** animated onboarding, log in, sign up, forgot password. The default account is local and offline: email + password, salted PBKDF2-SHA256 hash, stored with `flutter_secure_storage`. You get a one-time recovery code at sign-up, which is how a local password is reset. Firebase Auth can be switched on with a build flag (see below).
- **App lock:** optional 4-digit PIN plus fingerprint / Face ID (`local_auth`). The app locks again when it goes to the background.
- **Money both ways:** expenses, income, money lent, money borrowed, loans, and partial or full repayments. Each entry has a person, amount, currency (PKR by default, 10 more selectable), category, note, date and time, place (text plus optional current location), payment method (cash, bank, JazzCash, Easypaisa, card, other), due date, repeat (weekly / monthly), and an optional receipt photo.
- **People:** initials avatars, "owes you" / "you owe" balances, open debts with progress, full history, **settle up** (slide to confirm; settles both directions if money went both ways), and a polite **reminder message** sent through WhatsApp (if a number is saved) or the share sheet.
- **Screens:** Home (greeting, rolling net balance, You'll get / You owe card, recent activity), Ledger (Give / Take toggle, quick people row, Add expense · Lend · Borrow · Split bill, Scheduled dues with date badges, Activity grouped by day with Pending / Overdue tags), Stats (by month, category and person with `fl_chart`), Profile / Settings.
- **Settings:** currency, dark (default) / light theme, sounds, haptics, notifications, export CSV, backup and restore (JSON), sample data, sign out, delete account.
- **Notifications** (offline, `flutter_local_notifications` + `timezone`):
  - the day before (6 PM) and on the due date (9 AM): "Ali owes you Rs 5,000 — due today";
  - overdue nudges 1, 3, 7, 14 and 30 days after the due date, both when someone hasn't paid you and when you owe;
  - **inactivity roasts:** every time the app opens it cancels and re-schedules friendly roasts for 2, 4 and 7 days of not opening it, rotating through 22 lines in English and Roman Urdu ("Kharcha karte ho, likhte nahi? 🤨"). They tease the habit, never anyone's money situation. **No roasts** in Settings turns them off;
  - permission is asked with an explainer sheet first; Android 13+ `POST_NOTIFICATIONS` and exact alarms are requested, with inexact scheduling as the fallback; iOS asks for alert / badge / sound;
  - Settings → *Preview scheduled notifications* shows exactly what is scheduled.
- **Design:** Apple-style UI: Inter on Apple's type scale, iOS system colours in dark and light, large titles that collapse into a frosted bar, a floating glass tab bar, inset-grouped lists, Settings-style icon badges, iOS segmented controls, switches, wheel date pickers, sheets, alerts and push transitions with swipe-back.
- **Motion:** page and hero transitions, sliding toggle pill and nav pill, collapsing black header, staggered list items, odometer-style rolling numbers, digit pop-in on the keypad, slide-to-confirm that turns into a loader, popping success check, animated empty state.
- **Sounds:** original tap, keypad, success, reminder and error sounds synthesised by `tool/make_sounds.py` (released as CC0), plus haptics.
- **Storage:** SQLite through Drift, schema v2 with a real v1→v2 migration. Works fully offline (on the web build it uses the bundled `sqlite3.wasm`).

## Project layout

```
lib/
  domain/     pure Dart: models, money formatting, balance + FIFO debt math, notification planner, roasts
  data/       Drift database, LedgerRepository (CRUD, CSV, JSON backup), auth (interface, local, Firebase)
  services/   settings, notifications, app lock, sounds + haptics
  features/   auth, home, ledger, entry (amount screen, details, success), people, stats, settings
  ui/         theme, routes, shared widgets (keypad, slide-to-confirm, toggles, nav pill, rolling numbers)
  app/        root gate, main shell, Riverpod providers
test/         unit tests (balances, repayments, notification scheduling, money, auth, SQLite) + widget flow tests
tool/         generators for the sounds and the icon / splash art
```

State management is Riverpod 3. UI kit: `lib/ui/widgets/kit.dart` (glass, large-title page, inset groups, buttons, segmented control, tab bar).

## Run it

Requires Flutter 3.50 (stable).

```bash
flutter pub get
flutter run                 # on a connected phone or emulator
flutter test                # 43 tests
flutter analyze
```

If you change the database tables, regenerate the Drift code with `dart run build_runner build --delete-conflicting-outputs`.

## Install on Android

Every push to `main` runs the GitHub Actions workflow, which builds a release APK and attaches it to a GitHub Release (**Releases → latest → `KharchaKro-<n>.apk`**).

1. Open the release page on your phone and download the `.apk`.
2. Open it. Android asks you to allow installing apps from your browser or Files app: allow it once.
3. Play Protect may warn that the app is from an unknown developer, because the APK is signed with a debug key and not published on the Play Store. Choose *Install anyway*.

To build it yourself: `flutter build apk --release` → `build/app/outputs/flutter-apk/app-release.apk`.

## iOS

The CI `ios` job runs `flutter build ios --release --no-codesign` on macOS to prove the iOS app compiles. Installing it on an iPhone needs code signing, which needs an Apple ID:

- **Free Apple ID:** open `ios/Runner.xcworkspace` in Xcode on a Mac, pick your Apple ID as the team under *Signing & Capabilities*, plug in the iPhone and press Run. Free-account installs expire after 7 days.
- **Apple Developer Program ($99/year):** archive in Xcode and distribute through TestFlight or the App Store.

Bundle ID: `com.ceoraynuc.kharchakro`.

## Enable Firebase Auth (optional)

The app uses the local offline account unless you build it with Firebase settings.

1. Create a project at <https://console.firebase.google.com>, enable **Authentication → Email/Password**.
2. Add an Android app with package `com.ceoraynuc.kharchakro` (and an iOS app with the same bundle ID if needed). From the app settings copy the API key, App ID, Sender ID and Project ID.
3. Build with:

```bash
flutter build apk --release \
  --dart-define=AUTH_BACKEND=firebase \
  --dart-define=FIREBASE_API_KEY=... \
  --dart-define=FIREBASE_APP_ID=... \
  --dart-define=FIREBASE_SENDER_ID=... \
  --dart-define=FIREBASE_PROJECT_ID=...
```

With Firebase, "Forgot password" sends a reset email instead of using a recovery code. Your ledger data still stays on the phone; only sign-in moves to Firebase. To build Firebase in CI, add these values as repository secrets and pass them in the `android` job.

## Credits and licences

- Font: Inter, SIL Open Font License (`assets/fonts/OFL-Inter.txt`).
- Sounds, icon, splash, avatars and illustrations: original, made in code for this app. The icon is a hand-scribbled coin with two arrows (money out, money back), drawn by `tool/make_brand.py`; no letters.
- The visual style follows a monochrome money-app reference; no names, logos or artwork were copied.
