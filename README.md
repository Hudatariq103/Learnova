<div align="center">

# 🌿 Learnova

### Learn together. Share knowledge. Grow together.

A university learning space where students can find academic resources, exchange skills and turn classmates into study partners.

![Flutter](https://img.shields.io/badge/Flutter-397451?style=for-the-badge&logo=flutter&logoColor=D9F1DF)
![Dart](https://img.shields.io/badge/Dart-346C88?style=for-the-badge&logo=dart&logoColor=D2E9F2)
![Firebase](https://img.shields.io/badge/Firebase-856600?style=for-the-badge&logo=firebase&logoColor=FFF1BF)
![Google Calendar](https://img.shields.io/badge/Google_Calendar-8F4B68?style=for-the-badge&logo=googlecalendar&logoColor=F7D5E4)

![Academic Library](https://img.shields.io/badge/Academic%20Library-397451?style=flat-square)
![Skill Swap](https://img.shields.io/badge/Skill%20Swap-856600?style=flat-square)
![15 Screens](https://img.shields.io/badge/Screens-15-397451?style=flat-square)
![Dark and Light Mode](https://img.shields.io/badge/Theme-Dark%20%2B%20Light-202824?style=flat-square)

**Mobile Computing Lab · Air University Islamabad**

</div>

---

## 💡 Why Learnova?

We wanted to solve two problems that we face as university students: finding the right study material and finding someone who can help us understand a difficult topic.

Instead of searching through endless class groups, students can use Learnova to find notes, share past papers, discover new skills and arrange learning sessions in one place.

## ✨ What can you do with Learnova?

| Feature | What it does |
|---|---|
| 📚 **Academic Library** | Browse past papers, notes, lab material and assignments. Search by subject and filter by program or semester. |
| 📤 **Resource Sharing** | Upload, view, download, edit or delete your own PDFs. Bookmark helpful material for later. |
| 🤝 **Skill Swap** | Discover registered students, list what you can teach or want to learn, and send connection requests. |
| 🗓️ **Study Sessions** | Request, accept, reschedule, cancel or complete learning sessions. |
| 🎥 **Online Learning** | Generate a Google Meet link using the Google Calendar API. |
| ⭐ **Feedback & Achievements** | Review completed sessions and earn contribution points based on actual activity. |
| 🔐 **Student Accounts** | Sign up, log in, reset your password, edit your profile and manage your learning preferences. |
| 🌗 **Personalized Theme** | Switch between dark and light mode, with a responsive layout for smaller and wider screens. |

## 🎨 A little glimpse of Learnova

Our interface uses a charcoal background, soft green, warm yellow and playful pastel accents to make studying feel a little less boring.

<div align="center">
  <img src="assets/images/library.jpg" width="30%" alt="Study resources illustration" />
  <img src="assets/images/swap.jpg" width="30%" alt="Peer learning illustration" />
  <img src="assets/images/session.jpg" width="30%" alt="Learning session illustration" />
</div>

## 📱 Our 15 screens

| Account & onboarding | Academic library | Peer learning & profile |
|---|---|---|
| Splash | Academic Library | Discover Skills |
| Welcome | Upload / Edit Resource | Student Details |
| Sign In | PDF Viewer | Manage My Skills |
| Sign Up | Home Dashboard | My Sessions |
| My Profile | | Book / Edit Session |
| | | Achievements |

## 🛠️ Behind the scenes

| Technology | What we used it for |
|---|---|
| **Flutter + Dart** | Responsive UI, navigation, themes and application logic |
| **Firebase Authentication** | Student registration, sign-in, password reset and session restoration |
| **Cloud Firestore** | Profiles, skills, resources, connections, study sessions and feedback |
| **Google Calendar API** | Creating Google Calendar events with Google Meet links |
| **file_picker + pdfrx** | Selecting and displaying PDF documents |
| **HTTP + Google Sign-In + URL Launcher** | Google authorization, API requests and opening meeting links |

### 🔄 CRUD in action

- **Create:** Upload a PDF, add a skill or request a session.
- **Read:** Retrieve academic resources, student profiles and sessions.
- **Update:** Edit a profile, change resource details or reschedule a session.
- **Delete:** Remove an owned resource or an unwanted skill.

CRUD operations use the Firebase Flutter SDK. The external Google Calendar integration uses an authorized HTTP POST request to create an event and retrieve its meeting link.

### 🏆 Small contributions count!

| Activity | Points |
|---|---:|
| Upload a resource | +20 |
| Complete a shared learning session | +50 |
| Receive a helpful mark from another student | +5 |

New accounts begin with zero points and no artificial rating or achievement history.

## 📂 Project structure

```text
Learnova/
├── assets/
│   ├── images/
│   └── papers/
├── lib/
│   ├── main.dart
│   ├── firebase_options.dart
│   ├── auth_service.dart
│   ├── app_data.dart
│   ├── meet_service.dart
│   └── *_screens.dart
├── test/
├── firestore.rules
├── pubspec.yaml
└── README.md
```

## 🚀 Getting started

Make sure Flutter is installed, then clone the repository and install the dependencies.

```bash
git clone https://github.com/Hudatariq103/Learnova.git
cd Learnova
flutter pub get
```

If the web platform folder is missing, generate it:

```bash
flutter create --platforms=web .
```

Run Learnova in Chrome:

```bash
flutter run -d chrome --web-port 8124
```

**Firebase setup:** Connect the app to your Firebase project, enable Email/Password authentication, and configure Cloud Firestore. Review and publish the included `firestore.rules` in the intended project. Google Calendar meeting creation also requires valid OAuth configuration and user consent.

## 🧪 Testing

```bash
flutter analyze
flutter test
```

Tests are included for authentication, UI navigation, validation, resource filtering and shared data operations. Live connection requests, session synchronization and Google Calendar authorization should also be checked using real accounts.

> **Note:** Learnova includes 10 unique bundled exam PDFs. New PDF uploads currently have a 900 KB limit. Live synchronization depends on the deployed Firestore rules and a working internet connection.

---

## 👩‍💻 Meet the team

- Huda Tariq
- Hadia Aziz

- **Class:** BSIT-3B
- **Course:** Mobile Computing Lab
- **Instructor:** Ms. Roomana Maroof
- **University:** Air University Islamabad

<div align="center">

🌱 **Made by students, for students.**

Because learning is better when we do it together. 💚

</div>
