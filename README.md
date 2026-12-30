# BuDDy — AI Study Assistant

A clean, production-quality Flutter & Firebase AI Study Assistant built with **Material 3**, **Riverpod 3.x** (hand-written Notifiers), **Cloud Firestore**, **Firebase Auth**, **Firebase AI Logic (Gemini Developer API)**, and **App Check**.

---

## Feature Checklist

### Compulsory
- [x] Email/Password Sign Up & Login with inline validation, password toggle, friendly `FirebaseAuthException` messages, and protected `go_router` routes
- [x] Personalized Home Dashboard with KPI cards (**Pending Tasks**, **Total Study Time**, **Today's Study**, **Current Streak**) & Daily Study Goal bar
- [x] Embedded drift-free **Stopwatch** / **Pomodoro (25/5 focus)** timer with wall-clock `DateTime` deltas, `shared_preferences` persistence, `<10s` discard confirmation, and animated circular progress ring
- [x] Live **7-Day Study Activity Bar Chart** (`fl_chart`) driven from Firestore sessions
- [x] **Completed Session History** with delete + Undo snackbar
- [x] Segmented **Tasks & Notes** screen with full CRUD, Undo snackbar, priority badges, due dates, subject/status filters, **Focus** jump-to-timer button, live note search, and color accent tags
- [x] **AI Tutor Chatbot** using `firebase_ai` + `firebase_app_check` with `flutter_markdown_plus` (`MarkdownBody`), styled code blocks, one-tap Copy, starter prompt chips, Clear Chat confirmation, and inline retry for offline/403/rate-limit errors
- [x] Strict per-user Firestore isolation (`users/{uid}/...`) with `firestore.rules`

### Bonus
- [x] Material 3 Light / Dark / System theme toggle persisted locally + Firestore
- [x] Profile display name & daily study goal editor in Settings
- [x] AI Backend abstraction (`AiService`) with a single-file switch to a documented REST fallback (`--dart-define=AI_API_KEY=...`)
- [x] Compile-time safe bootstrap shim rendering a diagnostic setup screen until `flutterfire configure` is run
- [x] Clean Logout flow with Save / Discard prompt when a study timer is active
- [x] Always-active `/AGENTS.md` workspace invariants

---

## Architecture & Folder Tree

```text
lib/
├── main.dart
├── app.dart
├── core/
│   ├── constants/        # AppConstants (single Gemini model constant), AppSpacing
│   ├── firebase/         # Safe Firebase + App Check bootstrap shim
│   ├── router/           # go_router + authStateChanges() redirect
│   ├── theme/            # Material 3 Light/Dark palette, ThemeData, ThemeModeNotifier
│   ├── utils/            # Date utils & streak calc, duration formatting, validators
│   └── widgets/          # AppCard, AppPrimaryButton, state views, snackbar, AppShell, SetupScreen
└── features/
    ├── auth/             # Email/Password auth, UserProfile model, Splash/Login/SignUp
    ├── dashboard/        # Home KPIs, Goal bar, drift-free Timer, 7-day Chart, History
    ├── planner/          # Tasks & Notes CRUD, filters, search, Focus link
    ├── chatbot/          # AiService abstraction, FirebaseAiService, RestAiService, MarkdownBody chat
    └── settings/         # Profile edit, Daily Goal, Theme toggle, AI status badge, Logout
```

---

## Firebase Setup (Free Spark Plan)

1. **Install & run FlutterFire CLI:**
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   This generates `lib/firebase_options.dart`.

2. **Wire `lib/firebase_options.dart` into the bootstrap shim:**
   Open `lib/core/firebase/firebase_bootstrap.dart`, uncomment the `firebase_options.dart` import, set `kIsFirebaseConfigured = true`, and pass `options: DefaultFirebaseOptions.currentPlatform` to `Firebase.initializeApp(...)`.

3. **Enable Firebase services in Firebase Console:**
   - **Authentication:** Enable **Email/Password** sign-in provider.
   - **Cloud Firestore:** Create database in production mode.
   - **Firebase AI Logic:** Enable the **Gemini Developer API** provider (uses the model defined in `AppConstants.geminiModelName`, currently `gemini-2.5-flash`).
   - **App Check:** Enable App Check for your app(s).

4. **Deploy Firestore security rules & indexes:**
   ```bash
   firebase deploy --only firestore:rules,firestore:indexes
   ```

5. **Register your App Check debug token (Debug builds):**
   - Run the app once in debug mode (`flutter run`).
   - Copy the debug token printed in the device/console logs.
   - In **Firebase Console → App Check → Apps → (your app) → Manage debug tokens**, paste and save the token.

### Optional: Switch to the REST Fallback
Zero keys are ever hardcoded. Pass your key strictly via `--dart-define`:
```bash
flutter run --dart-define=USE_REST_AI_FALLBACK=true --dart-define=AI_API_KEY=YOUR_GEMINI_API_KEY
```

---

## Run, Analyze & Test

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

---

## Screenshots & Demo Checklist
- [ ] Login / Sign Up
- [ ] Home + Active Timer
- [ ] Session History + Chart
- [ ] Tasks & Notes
- [ ] AI Chatbot with Code Block
- [ ] Dark Mode
