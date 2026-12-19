<div align="center">
  <img src="assets/icons/endriam_logo.svg" alt="Endriam Logo" width="84" height="84" />
  <h1>Endriam</h1>
  <p><strong>100% Free, Open-Source, Offline-First Android Discipline, Habit-Tracking &amp; Pattern-Analysis App</strong></p>

  <p>
    <a href="https://github.com/AshenNethsara/Endriam/releases/latest">
      <img src="https://img.shields.io/badge/Release-v2.5.0%2B20-0F766E?style=flat-square" alt="Release v2.5.0+20" />
    </a>
    <a href="LICENSE">
      <img src="https://img.shields.io/badge/License-GPL--3.0-00897B?style=flat-square" alt="License GPL-3.0" />
    </a>
    <img src="https://img.shields.io/badge/Flutter-3.3%2B-02569B?style=flat-square" alt="Flutter" />
    <img src="https://img.shields.io/badge/Platform-Android%20(armeabi--v7a)-1B5E20?style=flat-square" alt="Android" />
  </p>

  <p>
    <a href="https://endriam.learnaid.org.lk/">Website</a> &middot;
    <a href="https://github.com/AshenNethsara/Endriam/releases/latest">Download APK</a> &middot;
    <a href="https://endriam.learnaid.org.lk/privacy.html">Privacy Policy</a> &middot;
    <a href="https://endriam.learnaid.org.lk/terms.html">Terms of Service</a> &middot;
    <a href="CHANGELOG.md">Changelog</a>
  </p>
</div>

## Overview

Endriam (`com.endriam.app`) is built for distraction-free daily discipline without subscriptions, ads, telemetry, or mandatory cloud accounts. Every habit, streak, slip log, and 24-hour risk pattern is stored locally in SQLite on your device, with optional one-tap encrypted backup to your own private Google Drive `appDataFolder`.

## Screenshots

| Today | Plan | Focus | Patterns |
| :---: | :---: | :---: | :---: |
| <img src="test/goldens/01_today.png" alt="Today Screen" width="200" /> | <img src="test/goldens/02_plan.png" alt="Plan Screen" width="200" /> | <img src="test/goldens/03_focus.png" alt="Focus Screen" width="200" /> | <img src="test/goldens/04_patterns.png" alt="Patterns Screen" width="200" /> |

## Key Features

- **Minimal OLED Splash & Zero-Scroll Today Home:** Fast cold start (`#071113` native launch surface) into a single-screen overview with Hero Rank, XP, Minted Coins, 4 unlockable badges, adaptive Streak and Pace KPIs, the 4-Week Consistency Heatmap, and a one-tap Focus Rescue shortcut.
- **Plan:** Daily habits with interactive sub-steps, milestone goals, quick to-dos, and a real-life Reward Shop backed by earned coins.
- **Focus Rescue & Cognitive Training:** Distraction-rescue bento tabs with category-free Do-Instead tasks, 1,591 bilingual wisdom quotes (`EN | සිං`), 204 Mindset Sparks (`Social Courage` and `Out of the Box`), and 4 cognitive drills (`Schulte 5x5`, `Go / No-Go`, `Visual 3x3 N-Back`, and `Adaptive Digit-Span`).
- **Patterns & 24-Hour Risk Radar:** Interactive direct-touch 24-Hour Radial Risk Radar (`Risk -` / `Risk +`, `Log Slip`), If-Then Counter-Moves, and configurable Slip Rules (`Awareness`, `Reset`, or `HP`).
- **Privacy-First Cloud Sync & Backup:** Optional Google Drive Cloud Sync using only the sandboxed `drive.appdata` scope (Endriam cannot view or modify any other files in your Drive), plus offline JSON export and import.
- **Themes, Typography & Performance:** 4 themes (`Obsidian OLED`, `Porcelain Light`, `Sage Calm`, `Material You`), independent English (`PlusJakartaSans`) and Sinhala (`AbhayaLibre`) font size controls, and hardware-accelerated Skia 60fps rendering tuned for `armeabi-v7a` Android devices.

## Tech Stack

| Layer | Technology |
| :--- | :--- |
| Framework | Flutter (Dart `>=3.3.0 <4.0.0`) |
| State Management | Riverpod (`flutter_riverpod`) |
| Local Storage | SQLite (`sqflite`) & `shared_preferences` |
| Cloud Sync | Google Sign-In & Google Drive REST API (`drive.appdata`) |
| Notifications | `flutter_local_notifications` & `timezone` |
| Typography | `PlusJakartaSans` (English) & `AbhayaLibre` (Sinhala) |
| Rendering | Hardware-accelerated Skia (`EnableImpeller=false`) |

## Installation

### Option 1: Download Prebuilt APK
Download the latest signed release APK directly from [GitHub Releases](https://github.com/AshenNethsara/Endriam/releases/latest) and verify its checksum against `SHA256SUMS.txt`.

### Option 2: Build from Source

**Prerequisites:**
- Flutter SDK `>= 3.3.0`
- Android SDK & JDK 17

```bash
git clone https://github.com/AshenNethsara/Endriam.git
cd Endriam
flutter pub get
flutter test
flutter build apk --release --target-platform android-arm
```

## Project Structure

```text
lib/
  core/
    gamification/   # XP, levels, ranks, and badge rules
    services/       # Google Drive sync, Gist sync, notifications, haptics
    theme/          # 4 themes and bilingual typography scales
    widgets/        # Heatmap, emblems, and custom vector icons
  data/
    db/             # SQLite schema and migrations
    models/         # Immutable data models
    repositories/   # Local backup/restore serialization
  features/
    splash/         # Minimal OLED splash gate
    shell/          # Active-tab navigation shell
    today/          # Zero-scroll Today dashboard
    plan/           # Habits, goals, to-dos, and reward shop
    focus/          # Rescue tasks, bilingual quotes, sparks, and drills
    patterns/       # 24-hour radial risk radar and If-Then rules
    settings/       # Themes, fonts, guide, sync, and backups
  state/            # Riverpod providers
test/               # Unit, parity, and golden visual tests (24 tests)
docs/               # OAuth setup guide and parity audit logs
```

## Privacy & Data Handling

Endriam operates with zero backend servers and zero analytics SDKs. All application data stays on your device unless you explicitly connect Google Drive Cloud Sync, which stores a single backup file inside your private Google Drive `appDataFolder`. Full details are published at [endriam.learnaid.org.lk/privacy.html](https://endriam.learnaid.org.lk/privacy.html).

## Documentation

- [CHANGELOG.md](CHANGELOG.md) — Release history through `v2.5.0+20`
- [docs/GOOGLE_DRIVE_SYNC_SETUP.md](docs/GOOGLE_DRIVE_SYNC_SETUP.md) — Google Drive `appDataFolder` OAuth configuration guide
- [docs/ENDRIAM_PARITY_TODO.md](docs/ENDRIAM_PARITY_TODO.md) — Feature parity checklist and audit log

## Contributing

Bug reports, pull requests, and translations are welcome. Before opening a pull request, run `flutter test` and ensure all tests pass.

## License

Endriam is free software licensed under the **GNU General Public License v3.0 (GPL-3.0)**. See [LICENSE](LICENSE) for the full license text.
