# 📚 Learnova — Student Learning & Skill Exchange Platform

**Learnova** is a Flutter-based student learning platform designed to help university students share academic resources, discover new skills, connect with other students, and manage learning sessions.

The project focuses on providing students with a simple and organized environment for collaborative learning.

---

## ✨ Features

- **User Authentication** – Student registration, login, validation, and session management.
- **Home Dashboard** – A central dashboard with navigation to the main features.
- **Academic Library** – Browse, upload, edit, and explore academic resources.
- **PDF Viewer** – Preview resource documents.
- **Skill Exchange** – Discover students and explore skills they can share.
- **Student Profiles** – View student details and connect with other learners.
- **Session Management** – Request, accept, reschedule, cancel, and complete learning sessions.
- **Bookmarks** – Save library resources and find them in the Saved tab.
- **Local Storage** – Accounts, skills, sessions, and bookmarks stay saved after a refresh or restart.
- **Achievements** – View contributions and achievements.
- **Profile Management** – Manage account information and skills.

## 🛠️ Technologies Used

- Flutter
- Dart
- Material Design 3
- Custom Authentication Logic
- SHA-256 / PBKDF2 Password Hashing
- shared_preferences (local storage)

## 📱 Application Screens

The application includes 15 screens:

| # | Screen |
|---|---|
| 1 | Splash Screen |
| 2 | Welcome Screen |
| 3 | Login |
| 4 | Sign Up |
| 5 | Home Dashboard |
| 6 | Academic Library |
| 7 | Upload / Edit Resource |
| 8 | PDF Viewer |
| 9 | Discover Skills |
| 10 | Student Details |
| 11 | Manage My Skills |
| 12 | My Sessions |
| 13 | Book / Edit Session |
| 14 | Achievements & Contributions |
| 15 | My Profile |

## 📂 Project Structure

```text
Learnova/
│
├── assets/
│   └── images/
│
├── lib/
│   ├── main.dart
│   ├── components.dart
│   ├── auth_service.dart
│   ├── app_data.dart
│   ├── auth_screens.dart
│   ├── main_screens.dart
│   ├── library_screens.dart
│   ├── skill_screens.dart
│   ├── session_screens.dart
│   ├── profile_screens.dart
│   ├── validators.dart
│   └── sha256.dart
│
├── test/
│   ├── auth_test.dart
│   └── ui_smoke_test.dart
│
├── pubspec.yaml
└── README.md
```

## 🚀 Getting Started

### Requirements

- Flutter SDK
- Dart SDK
- Android Studio or VS Code
- Android Emulator or Google Chrome

### Installation

1. Clone the repository:

```bash
git clone https://github.com/Hudatariq103/Learnova.git
```

2. Open the project folder:

```bash
cd Learnova
```

3. Generate the Flutter platform files if they are not already present:

```bash
flutter create --platforms=android,web,windows --project-name learnova .
```

4. Install dependencies:

```bash
flutter pub get
```

5. Run the application:

```bash
flutter run
```

To run specifically in Chrome:

```bash
flutter run -d chrome --web-port 8124
```

Use the same port every time, because the browser saves data separately for each port.

## 🔐 Authentication

Learnova includes custom authentication logic with:

- Student registration and login.
- Email and registration number validation.
- Password strength validation.
- Duplicate account prevention.
- Salted PBKDF2-SHA256 password hashing.
- Login attempt restrictions.
- Session handling.
- Student and moderator roles with permission checks.

## 🧪 Testing

The project includes tests for authentication and application navigation.

Run the tests using:

```bash
flutter test
```

To analyze the project:

```bash
flutter analyze
```

## ⚠️ Project Limitations

This version is a Flutter UI prototype with locally implemented authentication.

- Accounts, skills, sessions and bookmarks are saved only on the device or browser in use.
- No Firebase or external database is connected.
- Academic resources and other students are sample data, so session requests are not sent to real users.
- PDF viewing, uploads, downloads, and other backend-dependent actions are prototype implementations.
- Email verification and password reset are not connected to an email service.

## 🎯 Project Objective

The main objective of Learnova is to encourage collaborative learning among university students by bringing academic resource sharing, skill exchange, and peer-to-peer learning sessions together in one application.

---

**Developed as a Mobile Computing Lab Project**  
**Air University Islamabad | BSIT-3B**
