# Learnova — Flutter UI prototype

Mobile Computing Lab | Air University Islamabad | BSIT-3B

This is the first frontend-only implementation of the approved 15-screen Learnova UI proposal. It uses Flutter and Dart, with built-in Material widgets and no third-party runtime dependencies. All colours, cards, icons, buttons, fields and navigation are Flutter widgets, not static screenshots. The prototype uses the pastel lavender, mint, butter yellow and off-white palette. It uses the platform's default sans-serif font instead of downloading Poppins. The illustrations and logo are drawn with widgets and a custom painter.

## Start on Windows (VS Code / Android Studio)

1. Install a recent stable Flutter SDK, add Flutter to PATH, and configure Chrome or an Android emulator. Verify with `flutter doctor`.
2. Extract the ZIP. Open a terminal in the extracted `Learnova_UI` folder (the folder with `pubspec.yaml`).
3. Generate the Flutter platform scaffolding once. This ZIP contains the app source, not the generated Android/web/Windows runner files. The following command creates the missing scaffolding without the `--overwrite` flag:

```powershell
flutter create --platforms=android,web,windows --project-name learnova .
flutter pub get
```

4. Launch in Chrome to preview the screens (no Firebase required):

```powershell
flutter run -d chrome
```

For an Android emulator or connected phone, start the device first, then:

```powershell
flutter devices
flutter run
```

For a more realistic phone-size browser preview, resize the browser window or use Chrome's responsive device toolbar. If you prefer creating a fresh Flutter project, run `flutter create learnova`, replace its `lib` folder and `pubspec.yaml` with the ones in this ZIP, replace the generated `test` folder with the supplied `test` folder, then run `flutter pub get`.

## Explore all 15 screens

| # | Screen | How to reach it |
|---|---|---|
| 01 | Splash | Launch app (automatically opens Welcome) |
| 02 | Welcome | After splash; Profile > Sign out returns here |
| 03 | Login | Welcome > Already have an account? Sign in |
| 04 | Sign Up | Welcome > Get started |
| 05 | Home Dashboard | Create an account (Sign Up) or sign in with an existing one |
| 06 | Academic Library | Library tab |
| 07 | Upload / Edit Resource | Library > +, or My uploads > menu > Edit |
| 08 | PDF Viewer | Tap any resource card |
| 09 | Discover Skills | Swap tab |
| 10 | Student Details | Tap Connect or the arrow on a peer card |
| 11 | Manage My Skills | Swap > Manage my skills, or Profile > Manage my skills |
| 12 | My Sessions | Sessions tab |
| 13 | Book / Edit Session | Sessions > Request a session or Reschedule |
| 14 | Achievements & Contributions | Profile > Achievements or Home > Your contributions |
| 15 | My Profile | Profile tab |

## Source layout

- `lib/main.dart`: entry point and Material theme.
- `lib/components.dart`: palette, reusable UI widgets, dialogs, bottom sheets, book logo, guarded navigation helpers.
- `lib/sha256.dart`: SHA-256, HMAC and PBKDF2 for password hashing.
- `lib/validators.dart`: format checks for name, email, registration number and passwords.
- `lib/auth_service.dart`: sign up, sign in, session, sign out, roles and permissions, `RequireAuth` guard.
- `lib/auth_screens.dart`: splash, welcome, login and registration.
- `lib/main_screens.dart`: five-tab navigation, home, notification/filter sheets.
- `lib/library_screens.dart`: library, resource form and mock PDF viewer.
- `lib/skill_screens.dart`: discover, peer profile and skill form.
- `lib/session_screens.dart`: session cards, appointment form and feedback sheet.
- `lib/profile_screens.dart`: achievements and profile.

## Authentication and authorization

**Sign up** checks every field before an account is created:

| Field | Rule |
|---|---|
| Full name | 3–50 letters; spaces, `.`, `'`, `-` allowed between words |
| University email | valid email format, must end in `.edu` or `.edu.pk` (change `Validators.universityDomains`) |
| Registration number | digits only, 6–8 digits, must not already be registered |
| Password | 8–64 characters, capital, small letter, number and symbol, no spaces, must not contain the email name |
| Confirm password | must match |
| Student checkbox | must be ticked |

The same checks run again inside `AuthService`, so the rules hold even if a screen is changed. Duplicate emails and registration numbers are refused.

**Sign in** compares a salted PBKDF2-SHA256 hash (written in plain Dart in `lib/sha256.dart`, no packages); the real password is never stored. Wrong email and wrong password give the same message. After 5 wrong passwords the account is locked for 5 minutes.

**Session**: signing in creates a session (7-day limit). While the app is open, protected pages check it. Sign out (Profile > Sign out) clears it and returns to Welcome.

**Authorization**: every user has a role (`student` or `moderator`) and each role has a set of permissions (`rolePermissions` in `auth_service.dart`). The dashboard and pages such as Upload, Book session and Manage skills are opened through `push(..., need: Permission.x)` and wrapped in `RequireAuth`, so they can't be opened without a valid session and permission. If the session ends, the app leaves the protected area automatically. New accounts are students; moderators can also delete any resource.

**Limits of this version**: the app uses no extra packages, so accounts are kept in memory (`_MemoryStore` in `auth_service.dart`) and are lost when the app is fully closed or the browser tab is refreshed. To keep them on the device, add the `shared_preferences` package and replace `_MemoryStore` with it (same method names). No email is really sent for verification or password reset. To move to Firebase later, keep the screens and replace the inside of `AuthService.signUp/signIn/signOut` with Firebase Auth calls.

## Prototype boundaries

There is no Firebase, REST API, database, real file selection, real PDF rendering, downloads, matching engine, persistence, points calculation or push notifications. Search boxes accept typing; tabs, dropdowns, password visibility, date/time pickers, and rating stars change their visual state only. Submit, download, save, delete and request buttons are preview actions. Sign in and sign up are real on-device logic (see above). Library, skills and session content is still sample data.

## Local checks

```powershell
dart format lib test
flutter analyze
flutter test
```

`test/auth_test.dart` tests the format checks and auth rules; `test/ui_smoke_test.dart` tests the sign-up → tabs → sign-out → sign-in flow. The Flutter SDK was not available in the authoring environment, so compilation, analyzer checks and tests have not been run there. A static delimiter check and source inventory check were performed. Visual rendering should be verified locally before presentation.

## Final photo UI revision
Uses bundled local JPEGs in assets/images. The original authentication service,
validators, SHA-256 helper and authorization guards are retained. No Firebase or
new backend is introduced. The UI is responsive and uses live Flutter widgets;
mockup proportions may differ by device. Flutter SDK was unavailable during this
revision, so compilation and visual comparison on a running device remain pending.
Run flutter pub get, flutter analyze, flutter test, then flutter run after generating
platform files if needed (see setup above).
