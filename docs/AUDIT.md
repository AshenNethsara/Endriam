# Endriam v2.5.0 Technical Audit and v3.0 Baseline

**Audit Date:** December 19, 2026  
**Baseline Commit:** `1f1d80e` (`version: 2.5.0+20`, `applicationId: com.endriam.app`)  
**Flutter / Dart SDK Tested:** Flutter `3.50.3` (stable), Dart `3.14.3`  
**Code Changes Made in Phase 0:** None (`lib/` untouched; read-only audit and baseline test run)

---

## Executive Summary (Plain Language)

Endriam v2.5.0 is already a clean, working, offline-first Flutter Android app (`9,598` lines of Dart across `21` app files and `4` test files). Several major v3.0 building blocks already exist and work well:

- **SQLite local database (`sqflite`)** with 11 tables and JSON backup/restore.
- **Google Drive `appDataFolder` backup** already implemented and tested with zero external servers.
- **1,591 bilingual quotes** (`quotes_master.json`), **Focus Rescue** ("Do-Instead" tasks), **24-Hour Risk Radar**, **4-Week Consistency Heatmap**, **Custom Reward Shop**, **To-Dos**, **Dark OLED & Light themes**, and **local notifications**.
- **23 of 24 automated tests pass** (the single failure is a `0.07%` pixel difference in an older v2.2.0 screenshot test caused by the newer Flutter 3.50.3 text renderer).

To reach **Endriam v3.0** safely without losing user data or breaking existing features (including the 1,591 quotes library), we need to:
1. Separate business rules (streaks, 30-day clean ratio, schedules, coin rules) out of the large state file into small, unit-tested pure Dart calculators.
2. Extend the existing SQLite database from **version 3 to version 4** with a tested migration path from v2.5.0.
3. Reorganize the 4 bottom tabs into **Today, Progress, Rewards, Support** (plus a Settings drawer) while keeping every working v2.5.0 feature accessible.
4. Add Flutter `gen-l10n` (ARB localization files) so all user-facing text is cleanly separated from widget code.
5. Resolve **5 concrete conflicts** between v2.5.0 and the v3.0 plan (listed in Section 4) before writing Phase 1 code.

---

## 1. Folder Structure and State Management

### 1.1 Current Directory Layout (`9,598` Dart Lines)

```text
lib/
├── main.dart                                (52 lines)   App entry, Riverpod ProviderScope, OLED splash gate
├── core/
│   ├── gamification/
│   │   └── level_engine.dart                (118 lines)  Pure Dart XP curve & Red-Task +50% XP logic
│   ├── services/
│   │   ├── gist_sync_service.dart           (196 lines)  Optional GitHub Gist backup service
│   │   ├── google_drive_sync_service.dart   (255 lines)  Google Drive appDataFolder backup/restore
│   │   ├── notification_service.dart        (75 lines)   Local daily & pre-risk reminder notifications
│   │   └── sensory_service.dart             (21 lines)   Haptic feedback & sound toggles
│   ├── theme/
│   │   └── endriam_theme.dart               (365 lines)  4 themes: obsidian (OLED), porcelain (Light), sage, materialYou
│   └── widgets/
│       ├── consistency_heatmap_card.dart    (247 lines)  4-week consistency heatmap widget
│       ├── endriam_emblems.dart             (372 lines)  Custom-drawn Flutter emblem/badge artwork
│       └── endriam_icons.dart               (433 lines)  Custom-drawn Flutter icon set
├── data/
│   ├── db/
│   │   └── app_database.dart                (380 lines)  sqflite database (endriam_v1.db, schema v3, 11 tables)
│   ├── models/
│   │   └── models.dart                      (658 lines)  All data classes & enums in one file
│   └── repositories/
│       └── backup_repository.dart           (43 lines)   JSON snapshot export/import wrapper
├── features/
│   ├── focus/focus_screen.dart              (1,168 lines) Do-Instead rescue tasks + 1,591 bilingual quotes browser
│   ├── patterns/patterns_screen.dart        (423 lines)  24-Hour Risk Radar + Slip logging + heatmaps
│   ├── plan/plan_screen.dart                (1,080 lines) Habits/Dailies, Goals, To-Dos, Custom Reward Shop sheet
│   ├── settings/settings_screen.dart        (908 lines)  App settings, backup/restore, font sliders, Practice Guide
│   ├── shell/app_shell.dart                 (279 lines)  4-tab bottom nav shell (Today, Plan, Focus, Patterns)
│   ├── splash/minimal_splash_screen.dart    (162 lines)  Minimal OLED fade-in splash screen
│   └── today/today_screen.dart              (479 lines)  Zero-scroll Today home + 4-week heatmap + Rescue shortcut
└── state/
    └── app_providers.dart                   (1,096 lines) All Riverpod providers, SettingsNotifier & EndriamNotifier

test/
├── golden_audit_test.dart                   (194 lines)  6 visual screenshot comparison tests (v2.2.0 baseline)
├── level_engine_test.dart                   (30 lines)   3 unit tests for XP curve and Red-Task bonus
├── parity_input_audit_test.dart             (516 lines)  19 asset, state, Drive payload, and widget tests
└── quotes_shuffle_test.dart                 (48 lines)   1 unit test for quote shuffle history navigation
```

**Bundled Offline Assets (`assets/`):**
- `assets/data/quotes_master.json`: **1,591** bilingual (English + Sinhala) quotes across 8 Knowledge Systems x 4 Life Focuses. **(Must be preserved intact.)**
- `assets/data/quotes_208.json`: 208 bilingual quotes.
- `assets/data/sparks_204.json`: 204 action sparks (102 social courage + 102 out-of-the-box).
- `assets/data/guide_chapters.json`: 4 bilingual practice guide chapters.
- `assets/images/endriam_logo.svg` and bundled fonts `PlusJakartaSans` (EN) + `AbhayaLibre` (SI).

### 1.2 State Management in Use

- **Library:** `flutter_riverpod: ^2.6.1` (Riverpod v2, using `StateNotifierProvider`, `StateProvider`, `FutureProvider`, and `Provider`).
- **How it works today:** Almost all app data and logic live inside one large class, `EndriamNotifier` (over 540 lines inside `lib/state/app_providers.dart`). It directly calls `AppDatabase`, runs daily rollover date math, awards XP/coins, deducts HP, updates streaks, and writes to SQLite.
- **Assessment:** Riverpod is already the right state library (matching Section 5 of the v3.0 plan). However, `EndriamNotifier` should be split into focused feature controllers that delegate all calculations to pure Dart classes in `lib/domain/`.

---

## 2. Current Database Schema and Local Storage

### 2.1 SQLite Database (`lib/data/db/app_database.dart`)

- **Engine:** `sqflite: ^2.4.1` (resolved `2.4.7`)
- **Database File:** `endriam_v1.db`
- **Current Schema Version:** `3` (`onUpgrade` handles `v1 -> v2 -> v3`)
- **Backup Format:** JSON snapshot tagged `schema: "endriam_backup_v1"` (currently replace-only on restore).

| Table Name | Columns | Purpose in v2.5.0 |
| --- | --- | --- |
| `habits` | `id`, `title`, `scheduled_time`, `base_xp`, `completed_today`, `overdue_days`, `subtasks` (JSON) | Daily habits with optional sub-steps and overdue tracking |
| `daily_completion_logs` | `date_key` (PK), `ratio` | Stores daily completion ratio (`0.0` to `1.0`) for the 4-week heatmap |
| `goals` | `id`, `title`, `current_step`, `target_step`, `unit`, `milestones` (JSON) | Multi-step progress goals (legacy v2.5.0 feature) |
| `todos` | `id`, `title`, `done` | Simple one-off To-Do items (no checklist or due date yet) |
| `slips` | `id`, `hour_of_day`, `trigger_note`, `timestamp_ms` | Logged slips/urges tied to hour of day for Risk Radar |
| `if_then_rules` | `id`, `if_trigger`, `then_action` | Implementation-intention ("If X, then Y") recovery rules |
| `drill_records` | `id`, `drill_type`, `score`, `label`, `timestamp_ms` | Cognitive drill score history (legacy v2.5.0 feature) |
| `shop_items` | `id`, `title`, `coin_cost`, `redeemed` | Custom real-life rewards bought with coins (3 default items seeded) |
| `user_progress` | `id`, `level`, `xp`, `coins`, `streak_days`, `hp`, `quest_progress`, `quest_target`, `unlocked_badges` (JSON) | Single-row (`id = 1`) summary of user level, XP, coins, streak, HP, quests, badges |
| `hourly_risk` | `hour` (PK, `0..23`), `risk` (`0..10`) | 24-Hour Risk Radar scores |
| `rescue_tasks` | `id`, `title`, `duration`, `done_count`, `created_at_ms` | Focus Rescue "Do-Instead" activities |

### 2.2 SharedPreferences Storage (`shared_preferences: ^2.3.3`)

Used for lightweight preferences and sync metadata (no sensitive credentials stored in plain text):
- **UI & Theme:** `themePreset`, `homeLayout`, `rankVibe`, `badgeStyle`, `heatmapStyle`, `showHeatmap`, `showQuotes`, `sinhalaQuotes`, `sparkSinhala`, `quotePersist`, EN/SI font sizes.
- **Game & Behavior Rules:** `rewardMode`, `shopMode`, `missedRule`, `slipRule`, `planStructure`, `weeklyQuests`, `redTaskEnabled`, `restMode`, `soundEnabled`, `hapticsEnabled`.
- **Notifications:** `preRiskNotif`, `habitNotif`.
- **Bookmarks & Sync State:** Bookmarked quote IDs, `endriam_gdrive_*` sync timestamps/metadata.

### 2.3 Android Manifest & Platform Configuration

- `applicationId`: `com.endriam.app`, `minSdk`: `24`, `targetSdk`: `35`, `compileSdk`: `36`.
- `android:allowBackup="false"` is already set in `AndroidManifest.xml` (protects local data from unencrypted Android Auto Backup).
- `MainActivity.kt` currently extends `FlutterActivity` (will need to change to `FlutterFragmentActivity` in Phase 5 for biometric `local_auth` support).
- `EnableImpeller = false` (uses Skia renderer for smooth 60fps performance on mid/low-end Android devices).

---

## 3. Target Feature Status Matrix (v2.5.0 vs v3.0 Plan)

| Target Feature | Status | Existing File Paths | What Exists vs. What Is Needed for v3.0 |
| --- | --- | --- | --- |
| **Habits (+ / -)** | Partial | `lib/data/models/models.dart`, `lib/features/plan/plan_screen.dart`, `lib/state/app_providers.dart` | Only positive daily habits exist. Need dedicated positive (`+`), negative (`-`), or both (`+/-`) tap counters with coin rules. |
| **Dailies with flexible schedule** | Partial | `lib/data/models/models.dart`, `lib/features/plan/plan_screen.dart` | Habits act as every-day Dailies. Need weekday picker (e.g., Mon/Wed/Fri) and "every N days" schedule engine. |
| **To-Dos with checklist** | Partial | `lib/data/db/app_database.dart` (`todos`), `lib/features/plan/plan_screen.dart` | Basic title + done flag exists. Need sub-item checklists, optional due date, and tags. |
| **Quit Timers** | Missing | None | Need dedicated Quit Timer model (start timestamp, Minor Lapse vs full reset, live elapsed counter, savings link). |
| **Coins & Custom Rewards** | Exists (Partial rules) | `lib/data/db/app_database.dart` (`shop_items`, `user_progress`), `lib/features/plan/plan_screen.dart` | Coins and custom reward shop already work inside Plan. Need dedicated **Rewards** tab, coin ledger history, configurable `+10 / -3` (0..N) settings, and non-negative floor. |
| **Simple 5-Stage Avatar** | Missing | `lib/core/widgets/endriam_emblems.dart` (emblems only) | Need Flutter-drawn 5-stage growing companion (seed -> sprout -> sapling -> young tree -> strong tree) that never regresses. |
| **Milestone Coins** | Missing | `lib/core/gamification/level_engine.dart` | Need automatic one-time coin awards at `24h, 3d, 1w, 2w, 1m, 90d, 1y` backed by the coin ledger. |
| **Press-and-Hold Pledge** | Missing | None | Need daily morning press-and-hold pledge card displaying the user's top 3 personal reasons. |
| **Evening Review** | Missing | None | Need short evening check-in (`Clean / Lapse`, `Easy / Hard`, optional note) persisted to SQLite. |
| **60s SOS Breathing** | Missing | `lib/features/focus/focus_screen.dart` (Focus Rescue only) | Need 1-tap SOS button launching a 60s `4-4-4-4` box-breathing timer that flows directly into a Do-Instead task and logs an urge timestamp. |
| **Do-Instead Tasks** | Exists | `lib/data/db/app_database.dart` (`rescue_tasks`), `lib/features/focus/focus_screen.dart` | Category-free Focus Rescue tasks already exist with add, complete, edit, delete. Move/surface cleanly in **Support** tab and post-SOS flow. |
| **1,591 Bilingual Quotes (Preserved)** | Exists | `assets/data/quotes_master.json`, `lib/features/focus/focus_screen.dart` | **Must keep intact.** Move into **Support** tab with existing 8 Knowledge Systems x 4 Life Focuses browsing, bookmarks, and EN/SI toggle. |
| **Personal Reasons** | Missing | None | Need dedicated `reasons` table with add, edit, and drag-to-reorder UI (top 3 shown in Pledge and SOS). |
| **Urgent Help / Safety Entry** | Missing | None | Need visible "Need urgent help?" card in **Support** tab with user's own emergency contact + local helpline info and non-medical self-help note. |
| **Dot Calendar (Clean / Lapse / Reset)** | Partial | `lib/core/widgets/consistency_heatmap_card.dart` | 4-week consistency heatmap exists. Need full monthly dot calendar distinguishing Clean, Minor Lapse, and Reset days with tap-to-edit. |
| **Streak & 30-Day Clean Ratio (Anti-AVE)** | Partial | `lib/state/app_providers.dart`, `lib/data/db/app_database.dart` | Basic streak integer exists. Need pure Dart calculator for current streak, best streak, and 30-day clean ratio (`cleanDays / 30`) so a single lapse does not erase total progress. |
| **Simple Statistics (+ 24h Risk Radar)** | Partial | `lib/features/patterns/patterns_screen.dart` | 24-Hour Risk Radar and Slip log exist and stay intact. Add simple completion rates, clean days, and urge trends in **Progress** tab. |
| **Savings Calculator** | Missing | None | Need user-defined daily rate + custom unit label (no fixed currency) calculated from quit-timer elapsed days. |
| **Home-Screen Widgets** | Missing | None | Need `home_widget` integration + Android native `AppWidgetProvider` for discreet Today / Quit Timer summary. |
| **Discreet Reminders** | Partial | `lib/core/services/notification_service.dart` | Local notifications exist using `inexactAllowWhileIdle`. Need generic non-revealing wording, `VISIBILITY_PRIVATE` on lock screen, and per-task reminder scheduling. |
| **Tags** | Missing | None | Need tag list/column on tasks and filter chips on the Today tab. |
| **Dark OLED & Light Themes** | Exists | `lib/core/theme/endriam_theme.dart` | `obsidian` (pure OLED black) and `porcelain` (light) themes already exist, plus `sage` and `materialYou`. |
| **PIN & Biometric Lock + Recent-Apps Hide** | Missing | `android/app/src/main/kotlin/.../MainActivity.kt` | Need `local_auth`, salted PIN hash in `flutter_secure_storage`, `FlutterFragmentActivity`, and `FLAG_SECURE` toggle to hide content in Android recent apps. |
| **JSON Backup (Export/Import)** | Partial | `lib/data/repositories/backup_repository.dart`, `lib/data/db/app_database.dart` | JSON export/import works via `file_picker` / `share_plus`, but restore is replace-only. Need versioned v3 schema export and a safe **Merge or Replace** prompt. |
| **Google Drive `appDataFolder` Backup** | Exists | `lib/core/services/google_drive_sync_service.dart`, `lib/features/settings/settings_screen.dart` | Already uses `google_sign_in` + `drive.appdata` scope only, off by default and user-triggered. Update payload to include v3.0 tables in Phase 6. |

---

## 4. Baseline Test Results, Tech Debt, Risks, and Conflicts

### 4.1 Baseline Verification Results (Run on Dec 19, 2026)

- **`flutter test`:** **23 passed, 1 failed** (out of 24 tests in 7 seconds).
  - Passed: `level_engine_test.dart` (3/3), `parity_input_audit_test.dart` (19/19), `quotes_shuffle_test.dart` (1/1).
  - Failed: `golden_audit_test.dart` (`goldens/01_today.png` had a `0.07%` / `975px` diff). Cause: baseline golden images were generated for v2.2.0 on an older Flutter engine; Flutter `3.50.3` anti-aliasing differs slightly. No functional regression.
- **`flutter analyze`:** **0 errors, 1 warning, 24 infos.**
  - 1 warning: unused import in `test/golden_audit_test.dart:6`.
  - 24 infos: Flutter `3.47+` `material.dart` deprecation notices, 3 `cacheExtent` deprecation notices, and minor `const`/curly-brace lints.

### 4.2 Tech Debt and Risks

1. **Zero Localization (`l10n`) Setup:** Every screen (`today_screen.dart`, `plan_screen.dart`, `focus_screen.dart`, `patterns_screen.dart`, `settings_screen.dart`) contains hard-coded English and Sinhala text. Adding `l10n.yaml` + `app_en.arb` early (Phase 1/2) is essential to avoid rewriting strings twice.
2. **Monolithic State & Large Screens:** `app_providers.dart` (`1,096` lines), `focus_screen.dart` (`1,168` lines), `plan_screen.dart` (`1,080` lines), and `settings_screen.dart` (`908` lines) combine UI layout, DB writes, and date/reward math.
3. **No Automated DB Migration Tests:** `app_database.dart` has `v1 -> v2 -> v3` SQL upgrades, but zero automated tests proving a real v2.5.0 database upgrades cleanly without data loss. Adding `sqflite_common_ffi` in `dev_dependencies` enables fast, real SQLite migration tests on Linux/CI.
4. **Notification Privacy & Exact Alarm Permission:**
   - `NotificationService.schedulePreRiskShield` currently displays `"Peak vulnerability window begins in 30 minutes. Review your If-Then counter-move."` and does not set `NotificationVisibility.private` — this could reveal recovery intent on a lock screen.
   - `AndroidManifest.xml` declares `SCHEDULE_EXACT_ALARM` even though `NotificationService` already uses `AndroidScheduleMode.inexactAllowWhileIdle`. Removing unnecessary exact-alarm permissions prevents Android 14+ security prompts.
5. **Package Version Constraints to Watch:**
   - `flutter_secure_storage` v11+ requires `compileSdk 37` (project currently uses `compileSdk 36`). Use v10.x (or bump `compileSdk` deliberately in Phase 5).
   - `flutter_riverpod` (`^2.6.1`) and `google_sign_in` (`^6.2.2`) both have major breaking versions (`3.x` and `7.x`). Keep the working current major versions unless a feature strictly requires upgrading.

### 4.3 Explicit Conflicts Between v2.5.0 and the v3.0 Plan (Rule 11 — Decisions Needed)

Per Master Rule 11 (*"If something in the existing code conflicts with this plan, stop and ask instead of guessing"*), please confirm these 5 architectural decisions before Phase 1 begins:

1. **Conflict 1 — Database Library (`sqflite` vs. `Drift`):**
   - *Conflict:* Section 5 of the build plan recommends Drift, while v2.5.0 already runs `sqflite ^2.4.1` (`endriam_v1.db`, v3, 11 tables). Section 5 also states: *"If v2.5.0 already uses different packages, keep what exists and only add what is missing."*
   - *Recommendation:* **Keep `sqflite`** and organize clean typed repository/DAO classes + `sqflite_common_ffi` migration tests (`v3 -> v4`). This avoids a risky rewrite and heavy code-generation overhead while guaranteeing 100% continuity for existing v2.5.0 databases.
2. **Conflict 2 — Legacy v2.5.0 Features vs. Rule 5 (Keep It Simple):**
   - *Conflict:* v2.5.0 includes `hp` loss (`MissedDayRule.hp`, `SlipRule.hp`), `weeklyQuests`, `goals`, `drill_records`, and `gist_sync_service.dart`. Rules 4 and 5 explicitly forbid HP loss and quests.
   - *Recommendation:* **Keep all existing SQLite tables intact** (zero data loss on upgrade), **retire HP loss and weekly quests from the v3.0 UI**, and keep `goals` / `drill_records` data untouched in backup snapshots (or tucked out of the main 4 tabs) so nothing is silently deleted.
3. **Conflict 3 — Bottom Tab Restructure:**
   - *Conflict:* v2.5.0 has tabs `Today / Plan / Focus / Patterns`; v3.0 specifies `Today / Progress / Rewards / Support` (+ Settings drawer).
   - *Recommendation:* Map existing features cleanly with zero loss:
     - **Today:** Habits (`+/-`), Dailies, To-Dos, Quit Timers, Morning Pledge prompt.
     - **Progress:** Dot Calendar, Streaks & 30-Day Clean Ratio, Statistics, Savings Calculator, and existing **24-Hour Risk Radar**.
     - **Rewards:** Coin balance, Custom Reward Shop (moved from Plan), 5-Stage Growing Avatar, Milestone Coins.
     - **Support:** 1-Tap SOS (60s Breathing -> Do-Instead), Personal Reasons, **1,591 Bilingual Quotes Library** (moved from Focus), Urgent Help card.
     - **Settings Drawer:** Themes, Coin rules (`+10 / -3`), Discreet reminders, PIN/Biometric lock, JSON & Google Drive backup, Practice Guide.
4. **Conflict 4 — Language & Existing Sinhala Quotes:**
   - *Conflict:* Rule 8 specifies English-only UI at launch via ARB files, while v2.5.0 already has bilingual English + Sinhala toggles for the 1,591 quotes and Practice Guide.
   - *Recommendation:* Move all app UI text to `lib/l10n/app_en.arb` (ready for `app_si.arb` later), while **keeping the existing EN/SI toggle for the 1,591 quotes library and Practice Guide untouched** so nothing in the quotes experience is lost.
5. **Conflict 5 — Existing `golden_audit_test.dart` Failure:**
   - *Conflict:* One v2.2.0 screenshot test fails by `0.07%` on Flutter 3.50.3 and tests the old 4-tab layout.
   - *Recommendation:* Refresh golden baselines after the Phase 2 tab layout settles, while keeping all 23 functional logic/widget tests green after every single commit.

---

## 5. Proposed Target Architecture and Order of Work

### 5.1 Proposed Target Architecture (Clean Extension of v2.5.0)

Keep the proven `sqflite` + `flutter_riverpod ^2.6.1` + `google_sign_in ^6.2.2` foundation and introduce a strict **Domain / Data / Presentation** split:

```text
lib/
├── l10n/
│   ├── app_en.arb                       All English UI strings (non-synthetic gen-l10n)
│   └── generated/                       Generated AppLocalizations classes
├── domain/                              PURE DART ONLY (zero Flutter/SQLite imports, 100% unit-tested)
│   ├── calculators/
│   │   ├── schedule_engine.dart         Daily schedules (weekdays, every N days, due-today check)
│   │   ├── streak_calculator.dart       Current/best streak, 30-day clean ratio (Anti-AVE), Minor Lapse vs Reset
│   │   ├── coin_rules_engine.dart       +10 earn, -3 miss (0..N configurable), floor at 0, milestone coins
│   │   ├── avatar_stage_calculator.dart 5 non-regressing stages (seed -> strong tree)
│   │   └── savings_calculator.dart      Custom unit label & daily rate math
│   └── entities/                        Clean immutable domain models
├── data/
│   ├── db/
│   │   ├── app_database.dart            sqflite DB with versioned migrations (v3 -> v4)
│   │   └── migrations/                  Isolated, tested SQL migration scripts
│   ├── repositories/                    Typed DAOs: TaskRepo, CoinLedgerRepo, RecoveryRepo, BackupRepo
│   └── services/                        NotificationService (discreet), DriveSyncService, SecurityService
├── state/                               Focused Riverpod controllers (tasks, rewards, recovery, progress, settings)
└── features/
    ├── shell/                           4-tab shell (Today, Progress, Rewards, Support) + Settings Drawer
    ├── today/                           Habits (+/-), Dailies, To-Dos, Quit Timers, Pledge banner
    ├── progress/                        Dot Calendar, Clean Ratio, Stats, Savings, 24h Risk Radar
    ├── rewards/                         Coin balance, Custom Shop, 5-Stage Avatar, Milestones
    ├── support/                         1-Tap SOS 60s Breathing, Do-Instead, Reasons, 1,591 Quotes, Urgent Help
    └── settings/                        Drawer/screens for Themes, Rules, Privacy/PIN, Backup
```

### 5.2 Recommended Phase-by-Phase Order of Work

| Phase | Milestone | Key Deliverables | Why This Order |
| --- | --- | --- | --- |
| **Phase 1** | Data Foundation & Pure Rules | Set up `l10n.yaml` + `app_en.arb`; DB migration `v3 -> v4` (unified tasks, completions, coin ledger, reasons, evening reviews, urge logs, quit timers) + `sqflite_common_ffi` migration test from a real v2.5.0 DB; pure Dart calculators with edge-case unit tests. | Protects all v2.5.0 data first and locks in every math rule before touching any UI screen. |
| **Phase 2** | Task Screens & New Shell (Alpha Part 1) | 4-tab shell (`Today / Progress / Rewards / Support`) + Settings drawer; Today tab with Habits (`+/-`), flexible Dailies, To-Dos with checklist, Quit Timers, tags, and discreet reminders. | Delivers the core daily loop offline while preserving all existing data and moving Quotes/Radar into their new homes. |
| **Phase 3** | Game Layer (Alpha Complete) | Rewards tab: coin balance & ledger, Custom Reward Shop, Flutter-drawn 5-stage non-regressing avatar, milestone coins (`24h` to `1y`), configurable `+10 / -3` settings. | Connects tested coin/avatar rules directly to completed tasks from Phase 2. |
| **Phase 4** | Recovery Tools (Beta Part 1) | Support tab: 1-tap SOS (`4-4-4-4` 60s breathing -> Do-Instead + urge log), press-and-hold Morning Pledge with top 3 reasons, Evening Review, Reasons manager, 1,591 Quotes browser, Urgent Help card. | Completes the offline recovery workflow and guarantees Anti-AVE protection. |
| **Phase 5** | Insights, Widgets & Security (Beta Complete) | Progress tab: Monthly Dot Calendar (tap-to-edit), 30-day clean ratio, simple stats, custom-unit Savings Calculator, 24h Risk Radar; Android Home-Screen Widget (`home_widget`); PIN + Biometric lock (`local_auth` + `flutter_secure_storage`) + `FLAG_SECURE`. | Adds high-value insights and privacy hardening once all data sources exist. |
| **Phase 6** | Backup & Open-Source Release (`v3.0`) | Versioned JSON export/import with Merge-or-Replace; updated Google Drive `appDataFolder` sync; GPL v3 LICENSE, README, CONTRIBUTING, third-party licenses screen, GitHub Actions signed APK build, full QA & secrets scan. | Finalizes portability, open-source compliance, and release quality. |
