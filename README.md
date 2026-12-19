# Endriam

[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-00BFA5.svg)](LICENSE)
[![Version](https://img.shields.io/badge/Version-v2.5.0%2B20-0F766E.svg)](CHANGELOG.md)
[![Platform](https://img.shields.io/badge/Platform-Android%20(Flutter)-14B8A6.svg)](https://endriam.learnaid.org.lk/)

**Endriam** (`com.endriam.app`) is a 100% free, open-source, offline-first Android discipline, habit-tracking, distraction-rescue, and 24-hour pattern-analysis app built with Flutter.

- **Website:** https://endriam.learnaid.org.lk/
- **Privacy Policy:** https://endriam.learnaid.org.lk/privacy.html
- **Terms of Service:** https://endriam.learnaid.org.lk/terms.html

## Key Features

- **Minimal OLED Splash & Zero-Scroll Today Home:** Instant cold start with a clean Hero Rank/XP/Coins card, adaptive Streak & Pace KPIs, the 4-Week Consistency Heatmap, and a one-tap Focus Rescue shortcut.
- **Plan:** Daily habits with interactive sub-steps, milestone goals, quick to-dos, and a real-life reward shop powered by minted coins.
- **Focus Rescue & Cognitive Training:** Distraction-rescue bento tabs with category-free Do-Instead tasks, 1,591 bilingual wisdom quotes (`EN | සිං`), 204 Mindset Sparks, and 4 cognitive drills (`Schulte 5x5`, `Go / No-Go`, `Visual 3x3 N-Back`, `Adaptive Digit-Span`).
- **Patterns & 24-Hour Risk Radar:** Interactive direct-touch 24-Hour Radial Risk Radar (`Risk −` / `Risk +`, `Log Slip`), If-Then Counter-Moves, and configurable Slip Rules (`Awareness` / `Reset` / `HP`).
- **Privacy-First Sync & Backup:** Optional one-tap Google Drive Cloud Sync using the sandboxed `drive.appdata` scope (Endriam cannot access any other files in your Drive), plus offline JSON export/import.
- **Customization & Performance:** 4 themes (`Obsidian OLED`, `Porcelain Light`, `Sage Calm`, `Material You`), independent English (`PlusJakartaSans`) and Sinhala (`AbhayaLibre`) typography controls, and hardware-accelerated Skia 60fps rendering tuned for `armeabi-v7a` Android devices.

## Privacy & Data Architecture

Endriam is **offline-first** and has no backend server or tracking telemetry. All habits, logs, and patterns live locally in SQLite on your device. If you opt in to Google Drive Cloud Sync, backups are stored strictly inside your own private Google Drive `appDataFolder`.

## Building from Source

### Prerequisites
- Flutter SDK `>= 3.3.0`
- Android SDK & JDK 17

### Run & Test
```bash
flutter pub get
flutter test
```

### Build Release APK
```bash
flutter build apk --release --target-platform android-arm
```

## Documentation
- Release history: [CHANGELOG.md](CHANGELOG.md)
- Google Drive `appDataFolder` OAuth setup guide: [docs/GOOGLE_DRIVE_SYNC_SETUP.md](docs/GOOGLE_DRIVE_SYNC_SETUP.md)
- Parity checklist & audit log: [docs/ENDRIAM_PARITY_TODO.md](docs/ENDRIAM_PARITY_TODO.md)

## License

This project is licensed under the **GNU General Public License v3.0 (GPL-3.0)** — see the [LICENSE](LICENSE) file for full details.
