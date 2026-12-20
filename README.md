# Endriam (v3.0)

**Endriam** is a 100% free, open-source (**GNU GPL v3.0**), offline-first Android habit, discipline, and recovery app built with Flutter.

No ads. No analytics. No accounts. No subscriptions. All data stays on your device in local SQLite storage, with optional, user-started encrypted-scope Google Drive (`appDataFolder`) backup or offline JSON export/import.

## Screenshots (v3.0)

| Today | Progress & Calendar | Rewards & Companion |
| :---: | :---: | :---: |
| ![Today Tab](docs/screenshots/01_today.png) | ![Progress Tab](docs/screenshots/02_progress.png) | ![Rewards Tab](docs/screenshots/03_rewards.png) |

| Rescue Tasks & 1,591 Quotes | Privacy, Backup & Settings |
| :---: | :---: |
| ![Support and Quotes Tab](docs/screenshots/04_support_quotes.png) | ![Settings Drawer](docs/screenshots/05_settings.png) |

## Key Features (v3.0)

### 1. Today Tab (Tasks & Quit Timers)
- **Habits (`+` / `-`):** Positive, negative, or dual-direction habits with instant tap tracking.
- **Dailies:** Flexible schedules (every day, selected weekdays, or every N days) with DST-safe streak calculation.
- **To-Dos:** One-off tasks with checklists and due dates.
- **Quit Timers:** Calm recovery timers with **Minor Lapse** (Anti-AVE, keeps timer running without shaming) vs. **Full Reset** (preserves lifetime clean days).
- **Tags & Discreet Reminders:** Filter tasks by tag; local reminders use `NotificationVisibility.private` and generic copy so lock screens never reveal the habit being quit.

### 2. Progress Tab (Insights & Risk Radar)
- **Monthly Dot Calendar:** Tap any date to log or edit `Clean`, `Lapse`, `Reset`, or clear the day.
- **Streaks, 30-Day Clean Ratio & Simple Statistics:** Friendly empty and sparse states with zero visual noise.
- **Custom-Unit Savings Calculator:** Type any unit label you care about (`LKR`, `hours`, `coffees`, etc.) with no fixed currency.
- **24-Hour Risk Radar & 4-Week Consistency Heatmap:** Preserved from v2.5.0 under the Risk Radar sub-tab.

### 3. Rewards Tab (Gentle Gamification)
- **Original 5-Stage Companion Avatar:** Flutter-drawn companion (`Seed -> Sprout -> Sapling -> Young Tree -> Strong Tree`) that never regresses.
- **Custom Real-Life Reward Shop:** Create your own rewards and redeem them with earned coins.
- **Configurable Coin Rules & Milestones:** Default `+10` earn, `-3` miss (floored at `0`, penalty configurable to `0`), plus one-time milestone coin bonuses (`24h`, `3d`, `1w`, `2w`, `1m`, `90d`, `1y`).

### 4. Support Tab (Rescue Tasks, 1,591 Bilingual Quotes & Optional Recovery Tools)
- **Optional Recovery Tools Toggle (OFF by default):** Enable Recovery Tools (SOS, Quit Timers, Morning Pledge, Evening Review) in Settings only when you need them. When OFF, the Support tab opens directly to Rescue Tasks and the categorized 1,591 bilingual quotes.
- **1-Tap Offline SOS Flow:** Reachable from the top bar on any screen — 60-second `4-4-4-4` box breathing, top 3 personal reasons, Rescue Task selection, and offline urge logging.
- **Press-and-Hold Morning Pledge & Evening Review:** Calm daily check-ins where logging a lapse never lowers lifetime progress or coins.
- **Personal Reasons Manager:** Add, edit, delete, and reorder your reasons.
- **Rescue Tasks & 1,591 Bilingual Quotes:** All 1,591 English/Sinhala quotes across 8 Knowledge Systems and 4 Life Focuses preserved untouched.

### 5. Privacy, Security & Backup (Settings Drawer)
- **PIN & Biometric App Lock:** 4–6 digit PIN stored as an iterated salted SHA-256 hash in Android EncryptedSharedPreferences, with optional fingerprint/face unlock.
- **Hide in Recent Apps (`FLAG_SECURE`):** Blanks Endriam in Android's recent-apps switcher and blocks screenshots when enabled.
- **Discreet Android Home-Screen Widget:** Shows generic daily progress and streak count only — never habit names.
- **Offline JSON Backup (Merge or Replace) & Optional Google Drive `appDataFolder` Sync:** Transfer or restore all data across phones safely.

## Building & Testing from Source

### Prerequisites
- Flutter SDK (stable 3.x)
- Android SDK (`minSdk 24`, `targetSdk 35`, `compileSdk 36`)
- JDK 17

### Run Locally
```bash
flutter pub get
flutter gen-l10n
flutter run
```

### Run Automated Test Suite
```bash
flutter test test/v3_calculators_test.dart test/v4_migration_test.dart test/v3_today_screen_test.dart test/v3_rewards_screen_test.dart test/v3_support_screen_test.dart test/v3_insights_and_security_test.dart test/v3_backup_restore_test.dart test/level_engine_test.dart test/parity_input_audit_test.dart test/quotes_shuffle_test.dart
```

### Build Release APKs
```bash
flutter build apk --release --split-per-abi
```

## License

Endriam is free software licensed under the **GNU General Public License v3.0 (GPL-3.0)**. See [LICENSE](LICENSE) for full terms.
