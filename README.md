<div align="center">

# 🕌 SAYYAF OS

### Your Personal Life Operating System

**Tasks · Study · Money · Creator · Deen · Notes · Journal · Focus · AI — one offline app.**

[![Android](https://img.shields.io/badge/Android-ARM64-green?logo=android)](../../releases)
[![Flutter](https://img.shields.io/badge/Flutter-3.47-blue?logo=flutter)](https://flutter.dev)
[![Offline-first](https://img.shields.io/badge/Network-Offline--first-0E7C66)](#-privacy--offline-guarantees)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Made by Sayyaf](https://img.shields.io/badge/Made%20by-Sayyaf-C9A227)](#)

**[⬇ Download the APK](../../releases/latest)** · [Features](#-features--modules) · [Privacy](#-privacy--offline-guarantees) · [Build](#-building-from-source) · [Roadmap](#-roadmap)

</div>

---

> **SAYYAF OS** is a complete, **offline-first personal life operating system** for Android.
> Instead of juggling 14 separate apps, you get one fast, private, beautiful app that
> organises your **tasks, studies, money, content creation, Islamic lifestyle, notes,
> journal, focus and goals** — with every record stored **only on your device**.

**Made by Sayyaf** · Open source under the MIT License

---

## ✨ Highlights

- 🔒 **100% offline by default** — no accounts, no cloud sync, no telemetry, no ads, no tracking
- ⚡ **Local SQLite database** — everything works without internet, instantly
- 🎯 **365-Day Savings Challenge** — LKR 100,000 guaranteed exactly, LKR 50–500/day, mathematically constrained
- 🕌 **Deen OS built in** — calculated prayer times, Hijri calendar, Dhikr counter, Ramadan countdown
- 🤖 **Honest local AI assistant** — summarises *your real records*, proposes actions, executes **only after your confirmation**
- 📊 **Real insights only** — statistics computed from your stored data; nothing is fabricated or estimated
- 💾 **Local backup & restore** — atomic JSON export/import, with overwrite confirmation
- 🎨 **Premium minimal design system** — centralised design tokens, light & dark themes, 5-tab navigation

---

## 🚀 Features & Modules

| # | Module | What it does |
|---|--------|--------------|
| 1 | **Home OS** | Personal command centre — greeting, today's priorities, open/due tasks, study %, focus minutes, savings progress, next prayer, daily summary. Every number comes from real database rows. |
| 2 | **Study OS** | Subjects (ICT, Engineering Technology, Science for Technology pre-seeded), topics with completion + confidence (0–3), exam dates, overall progress %. Custom subjects welcome. |
| 3 | **Creator OS** | Full content pipeline: `IDEA → RESEARCH → SCRIPT → VOICEOVER → ASSETS → EDITING → THUMBNAIL → QUALITY CHECK → SCHEDULED → PUBLISHED` with one-tap stage advance, deadlines and notes. |
| 4 | **Skill OS** | Learning roadmaps for programming, web/app development, AI, English… tracked with the same subject/topic engine. |
| 5 | **Money OS** | Income/expense tracking (LKR default, configurable currency), balance, categories — plus the **365-Day Savings Challenge**: `generateSavingsPlan()` guarantees every day is LKR 50–500 and the total is **exactly LKR 100,000**; `rebalancePlan()` preserves the total after edits. Money is marked saved **only when you tap it** — never automatically. |
| 6 | **Life OS** | Tasks with priority, due dates and completion; habits with daily check-in and streak calculation. |
| 7 | **Deen OS** | Offline prayer-time calculation (NOAA solar approximation), next-prayer countdown, prayer check-off per day, Dhikr counter (SubḥānAllāh / Alḥamdulillāh / Allāhu Akbar), tabular Hijri calendar + Ramadan countdown. Location & Asr method are editable. *Calculated times may differ by a few minutes from your local mosque — the app says so and always defers to your mosque timetable.* |
| 8 | **Knowledge OS** | Notes with body, tags, favourites and instant local search. |
| 9 | **Focus OS** | Pomodoro timer (15/25/50/90 min) driven by wall-clock end time — survives app suspension better than tick-counting — with session history and daily totals. |
| 10 | **Wellness OS** | Water, sleep, mood and walking logs. Wellness tracking only — **no medical diagnosis**. |
| 11 | **File OS** | Local document records with category/path/notes (system picker + PDF indexing in the roadmap). |
| 12 | **Journal OS** | Private daily journal with mood & tags, stored only on-device and never sent to any AI/cloud service. |
| 13 | **AI Command Centre** | Rule-based offline assistant over your real records ("today's plan", "savings", "study"…), **propose → confirm → save** action flow for tasks/notes/journal, editable local AI memory, and a GGUF model registry (native llama.cpp/MLC inference is on the roadmap — the app never fakes inference). |
| 14 | **System Settings** | Profile, theme (system/light/dark), currency, prayer location & method, backup/restore, about. |

### Global systems

- 🔎 **Universal search** — one search box across tasks, notes, topics, transactions, journal, projects and files
- ➕ **Quick capture** — the `+` button creates tasks, notes, journal entries and expenses from anywhere
- 📈 **Insights** — last-7-days focus/prayer/habit stats and money totals from stored rows only; empty data is shown honestly as empty

---

## 🔐 Privacy & offline guarantees

- **Default network mode: OFFLINE.** No automatic sync, no telemetry, no analytics.
- **No mandatory account or remote authentication.**
- **No data ever leaves the device** unless you explicitly export a backup yourself.
- Online mode is an explicit, confirmed toggle in Settings — and core features never depend on it.
- Journal, prayer tracking and all personal data stay in the local SQLite database.

---

## 🧱 Architecture

```
lib/
├── main.dart                  # App shell: 5-tab navigation, quick capture
├── core/
│   ├── design_tokens.dart     # Central design system (colours, spacing, radius, themes, module registry)
│   ├── savings_algorithm.dart # Constrained 365-day allocation (exact total, range-safe rebalance)
│   ├── prayer_times.dart      # Offline prayer calculation + tabular Hijri calendar
│   └── rule_ai.dart           # Rule-based assistant + local model registry (honest, no fake inference)
├── data/
│   ├── app_database.dart      # SQLite schema v1 (18 tables), backup export/import
│   └── app_state.dart         # App state, real-record aggregates, universal search
└── features/                  # One presentation layer per module
    ├── home_screen.dart  life_screen.dart  study_screen.dart  money_screen.dart
    ├── creator_screen.dart  deen_screen.dart  knowledge_screen.dart
    ├── focus_screen.dart  journal_screen.dart  files_screen.dart
    ├── ai_screen.dart  insights_screen.dart  modules_screen.dart
    ├── search_screen.dart  settings_screen.dart  shared_widgets.dart
```

- **State:** a single `AppState` (ChangeNotifier) backed by SQLite — screens rebuild from real rows.
- **Design tokens first:** widgets reference `AppTokens`, never scattered literals.
- **Pure-logic cores** (`savings_algorithm`, `prayer_times`, `rule_ai`) have no Flutter dependencies and are fully unit-tested.

### Database

One SQLite file (`sayyaf_os.db`) with tables for tasks, subjects, study topics,
transactions, savings days, notes, journal, creator projects, habits, focus
sessions, files, AI memories/models, prayer & dhikr logs, and wellness logs.
Backup = atomic JSON export (temp file → rename); restore asks for confirmation.

---

## 📲 Installation

1. Download `app-release.apk` from the [latest release](../../releases/latest).
2. On Android, allow installation from your browser/files app if prompted.
3. Install and open **SAYYAF OS** — no account, no internet needed.

> The release APK in this repository is built for 64-bit ARM (`arm64-v8a`) devices
> and signed with the local debug key for easy sideloading. For production use,
> build from source and sign with your own keystore (see below).

---

## 🛠️ Building from source

**Requirements:** Flutter 3.47+ (Dart 3.13+), Android SDK 36, NDK r27c, Java 17.

```bash
git clone https://github.com/sayyxf/sayyaf-os.git
cd sayyaf-os
flutter pub get
flutter analyze
flutter test
flutter build apk --debug                                   # debug APK (all ABIs)
flutter build apk --release --target-platform android-arm64 # smaller release APK
```

### Termux / ARM64 notes (this project was built on-device)

- `android/gradlew` shebang points to the Termux bash path (no `/usr/bin/env` in Termux).
- `android.aapt2FromMavenOverride` in `android/gradle.properties` points aapt2 to the Termux build.
- `dependency_overrides` in `pubspec.yaml` pin `path_provider_android`/`path_provider_foundation`
  to versions that predate the JNI/native-assets rewrite — the x86-64 SDK CMake cannot run on
  ARM64 Termux. On a regular Linux/macOS/Windows machine you can remove those overrides and
  run `flutter pub upgrade`.

### Release signing (production)

1. Create a keystore: `keytool -genkey -v -keystore ~/sayyaf.keystore -alias sayyaf -keyalg RSA -keysize 2048 -validity 10000`
2. Add a `signingConfigs.release` block in `android/app/build.gradle.kts` reading credentials
   from `android/key.properties` (keep both **out of git**).
3. `flutter build apk --release`

---

## 🧪 Testing

```bash
flutter test
```

`test/core_logic_test.dart` covers: savings-plan exactness (Σ = 100,000), range
50–500, determinism, rebalance invariants, unreachable-target rejection,
prayer-time ordering and Colombo plausibility (Fajr ≈ 05:06, Maghrib ≈ 18:04 on
2026-12-31), Hijri conversion (2024-03-11 = 1 Ramadan 1445), and rule-AI behaviour
(propose-don't-execute, summaries from real numbers, no fabricated answers).
`test/widget_test.dart` covers design tokens and themes.

---

## 🗺️ Roadmap

- [ ] Native local LLM inference (llama.cpp / MLC) behind the existing model-adapter registry
- [ ] Quran packs: verified Arabic text, Tamil + English translations, bookmarks, offline audio (downloadable, integrity-checked)
- [ ] Adhan notifications scheduled from calculated prayer times
- [ ] Qibla compass (offline calculation + sensor calibration guidance)
- [ ] System document picker + PDF text extraction/indexing (SQLite FTS5 via Drift migration)
- [ ] Biometric app lock + encrypted journal storage
- [ ] Scheduled local backups, home-screen widgets, dashboard customisation (pin/reorder/hide)
- [ ] Spaced repetition & flashcards for Study OS

---

## 🤝 Contributing

Issues and pull requests are welcome. Please:

1. Fork the repo and create a feature branch.
2. Keep the offline-first rule: **no feature may require network or an account.**
3. Run `flutter analyze` and `flutter test` before submitting.
4. Describe *why* in your PR, not just *what*.

---

## 📄 License

Released under the **MIT License** — see [LICENSE](LICENSE).

---

<div align="center">

**SAYYAF OS — Your Personal Life Operating System**

*Made by Sayyaf* 🕌

Offline-first · Privacy-focused · Open source

</div>

---

### Keywords

`flutter` `dart` `android` `offline-first` `personal-life-os` `productivity` `task-manager` `habit-tracker`
`study-tracker` `student-app` `money-tracker` `finance-tracker` `savings-challenge` `365-day-savings`
`islamic-app` `prayer-times` `hijri-calendar` `dhikr` `quran` `deen` `journal-app` `notes-app`
`knowledge-management` `pomodoro` `focus-timer` `creator-tools` `content-pipeline` `local-ai`
`privacy-first` `no-cloud` `sqlite` `material-design` `open-source` `made-by-sayyaf`
