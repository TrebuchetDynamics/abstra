# Ergo 🧠

A scalable, offline-first mobile learning application built with Flutter.

**Learn anything, anywhere — no internet required.**

---

## ✨ Features

- **Quiz Engine** — Multiple-choice quizzes with 3 difficulty modes (Plot Armor, Almost Him, Canon Event) and 3 speed modes (Snail, Crunch Time, Panic)
- **Offline-First** — All data stored locally in SQLite. Internet only needed to download new quiz packs
- **DLC Store** — Browse and download quiz packs from a growing catalog
- **Analytics** — Activity heatmap, performance trends, category breakdowns, and streak tracking
- **Audio Feedback** — Sound effects for correct/incorrect answers, streaks, and level-ups
- **Onboarding** — Interactive first-launch walkthrough explaining quiz modes, analytics, and the DLC store
- **Dark Mode** — Follows system theme automatically

## 📦 Tech Stack

| Component | Technology |
|---|---|
| Framework | Flutter |
| State Management | Riverpod |
| Database | SQLite (sqflite) |
| Routing | GoRouter |
| Charts | FL Chart + Heatmap Calendar |
| Typography | Google Fonts (Inter) |

## 🏗️ Architecture

```
lib/
├── core/
│   ├── audio/          # Audio feedback service
│   ├── database/       # SQLite service + seed data
│   ├── models/         # Category, Subject, Question, QuizAttempt
│   ├── router/         # GoRouter configuration
│   ├── ui/             # Main layout with navigation bar
│   └── utils.dart      # Shared utilities (color parsing, icon mapping)
├── features/
│   ├── home/           # Category grid + streak display
│   ├── category/       # Subject listing
│   ├── quiz/           # Quiz engine + game modes
│   ├── history/        # Analytics dashboard
│   ├── onboarding/     # First-launch walkthrough
│   ├── settings/       # User preferences + About page
│   ├── splash/         # Animated splash screen
│   └── storefront/     # DLC store + download manager
└── main.dart
```

## 🚀 Getting Started

### Prerequisites
- Flutter SDK ≥ 3.2.0
- Android SDK (API 21+)

### Run

```bash
flutter pub get
flutter run
```

### Test

```bash
flutter test
```

## 🧪 Test Coverage

| Suite | Tests |
|---|---|
| Quiz Provider | 15 (init, config, scoring, game-over, timeout, overlapping submissions) |
| Streak Provider | 10 (gaps, consecutive days, best streak, 14-day activity window) |
| History Provider | 7 (accuracy, heatmap, category breakdown, selected-category filtering) |
| Category Provider | 6 (filtering, description, isolation, subject question counts) |
| Analytics Provider | 6 (aggregation, accuracy, time, zero-question attempts) |
| Database Service | 9 (schema, CRUD, DLC merge, upsert) |
| Core Utils | 17 (color parsing, icon mapping, case handling) |

## 📚 Project documents

- [Product requirements](PRD.md) — released scope and open product questions
- [Technical specification](spec.md) — current architecture and data behavior
- [Test plan](test-plan.md) — verification scope and known gaps
- [Local runbook](runbook.md) — setup and local operation
- [Release notes](RELEASE_NOTES.md) — v1.0.0 release record
- [TODO](TODO.md) — goal coverage and next tasks

## 📄 License

MIT License — see [LICENSE](LICENSE) for details.

## 🤝 Contributing

1. Fork the repo
2. Create a feature branch
3. Submit a PR

Quiz packs can be contributed to [ergo-db](https://github.com/dev-Aatif/ergo-db).
