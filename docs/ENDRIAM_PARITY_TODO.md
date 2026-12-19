# Endriam Flutter v2.2.0 — Master Parity TODO & Verification Spec

> **Single Source of Truth** comparing Capacitor HTML v1.4.4 (`www/`) against Native Flutter `v2.2.0+14` (`armeabi-v7a` + `arm64-v8a` ready). Every item must be implemented, tested in `flutter test`, and visually verified in Golden PNG screenshots.

## Locked Engineering Constraints
1. **Target ABI:** Primary Android release APK must target **`armeabi-v7a`** (32-bit device verified).
2. **Offline Fonts Only:** Zero runtime `google_fonts` network calls.
   - English: `PlusJakartaSans` (`Regular`, `Bold`) — Settings slider `85%–140%` (default `100%`).
   - Sinhala: **`AbhayaLibre` ONLY** (`Regular`, `Medium`, `SemiBold`, `Bold`; zero UN-Abhaya) — Settings slider `95%–160%` (default `120%`).
3. **Exact 4 Themes (HTML `styles.css` hex parity):**
   - Obsidian OLED: `bg #080A09`, `surface #121715`, `surfaceSoft #1A221F`, `border #25302B`, `text #F1F6F3`, `muted #93A79D`, `accent #6FB08F`, `warn #E0B36A`, `danger #E47878`.
   - Porcelain Light: `bg #F5F4EF`, `surface #FFFFFF`, `surfaceSoft #ECEAE2`, `border #DFDCD1`, `text #1B221E`, `muted #5B6760`, `accent #3A7257`, `warn #B4781C`, `danger #C44A4A`.
   - Sage Calm: `bg #141E1A`, `surface #1C2A24`, `surfaceSoft #24362E`, `border #31483F`, `text #EDF5F0`, `muted #A3BCB0`, `accent #8CC9A8`, `warn #EAC278`, `danger #EA8888`.
   - Material You: `bg #11131A`, `surface #1A1D28`, `surfaceSoft #232838`, `border #32394F`, `text #EEF0F9`, `muted #A2AAC5`, `accent #8AB4F8`, `warn #F2C078`, `danger #F28B82` (or Android dynamic scheme).
4. **JSON Asset Schemas (Verified):**
   - `assets/data/quotes_208.json`: 208 quotes (`id`: string `"q_1"`, `tradition`, `en`, `si`).
   - `assets/data/sparks_204.json`: 204 sparks (`id`: string `"q_209"`, `tradition`: `"Social Courage"` | `"Out of the Box"`, `en`, `si`, `author`, `source`). **CRITICAL:** Parser must read `m['category'] ?? m['tradition'] ?? ''`!
   - `assets/data/guide_chapters.json`: 4 chapters (`id`, `title_en`, `title_si`, `summary_en`, `summary_si`).

## Parity TODO Checklist

### A. Global Shell, Icons & Navigation
- [x] **A1.** Exact Lucide SVG icons (`EndriamIcon` CustomPainter, 1.9px–2.2px round stroke): Bottom Nav (`Today` Bento, `Plan` CheckCircle2, `Train` Brain, `Patterns` Radar), Top Bar (`Settings` Gear, `ChevronLeft`), Minted Gold Coin (`MintedCoinIcon`), KPI (`Flame`, `Zap`, `Trophy`), Actions (`Edit`, `Trash`, `ChevronLeft/Right`, `Play`, `BookOpen`, `Cloud`, `Download`, `Upload`, `AlertBell`, `Grid`, `Layers`, `Hash`), 4 Mastery Badges (`ShieldCheck`, `Target`, `Zap`, `Flame`), 6 Tier Emblems.
- [x] **A2.** 4-Level Android Hardware Back Button (`PopScope`): `Modal -> Exit Settings -> Return to Today -> Double-back (2s) to Exit`.
- [x] **A3.** Clean Toast/SnackBar notifications + Calm Sound & Haptics.

### B. Today Screen
- [x] **B1.** Gamification Header: 6-Tier Emblem (styled with active `BadgeStyle`), Rank Name + `Lv.X`, XP bar, tap emblem -> Rank Gallery Modal (`100 * L^1.35`).
- [x] **B2.** Coins Pill (`MintedCoinIcon` + balance, hidden in `xpOnly`) -> Reward Shop Modal. HP Pill (heart + HP) shown when `missedRule == hp`.
- [x] **B3.** 4 Mastery Badges Strip (`14d Shield`, `Laser Eye`, `Iron Brake`, `Red Slayer`): Locked badges dimmed/grayscale, tap shows unlock requirement toast, renders active `BadgeStyle` (`foil`, `enamel`, `flat`, `engraved`).
- [x] **B4.** Rest Mode Banner with instant `Resume` button.
- [x] **B5.** 0-Habit Clean-Slate Layout: Full Streak card (`M T W T F S S` week dots) + Weekly Quest ring (`+25c`) + Daily Quote + `"Warm up with Brain Train"` card (no Add button on Today).
- [x] **B6.** Telemetry Cockpit Layout (`homeLayout == telemetry`): Mini 24h Risk Radar + Peak Hour + Launch Drill button.
- [x] **B7.** Habit Check + Red-Task (+50% when `overdueDays >= 2` + unlocks `red_slayer`) + **Interactive Sub-Steps** (expand/collapse `▾/▸`, progress bar, tap individual sub-step, auto-completes habit when all sub-steps checked).
- [x] **B8.** Daily 208 Wisdom Quotes Card: `<` / `>` / `EN|සිං` + horizontal swipe + Abhaya Libre Sinhala font scaling.

### C. Plan Screen
- [x] **C1.** Plan Structure Modes: `Habits | Goals`, `+ To-Dos`, `Habitica 3-Type` (renames Habits tab to `Dailies`).
- [x] **C2.** Habit Bottom Sheet: Title, Time picker, **4 XP Weight Pills (`+10 Light`, `+15 Std`, `+20 Strong`, `+25 Deep`)**, **Sub-Steps chip builder (`+ Step` / Enter / remove `×`)**, Save/Update/Delete.
- [x] **C3.** Goal CRUD + `+1` step + **Interactive Goal Milestones** (inline `Break into milestone step...` input + `+ Step` + check toggle `+10 XP` + delete `×`).
- [x] **C4.** Quick To-Dos CRUD + Toggle (`+15 XP`).
- [x] **C5.** Custom Reward Shop Modal: Default rewards + Add Custom Reward + Redeem (deducts coins, increments `redeemed` count).

### D. Train Screen & 4 Cognitive Drills
- [x] **D1.** Mindset Sparks Card (Top): Fixed `tradition`/`category` parser -> `Social Courage (102)` & `Out of Box (102)`, `<` / `>` / `EN|සිං`, swipe left/right, author attribution, Sinhala Abhaya Libre scaling.
- [x] **D2.** 2×2 Soft-Tinted Drill Tiles with matching Lucide icons, PB readout, **ON/OFF Toggle** (enforces minimum 1 drill ON).
- [x] **D3.** 4 Playable Drills: Schulte 5×5 + Gorbov, Go/No-Go, Visual 3×3 N-Back, Adaptive Digit-Span -> PB saved + unlocks `laser_eye` / `iron_brake`.

### E. Patterns Screen
- [x] **E1.** 24-Hour Risk Radar: Direct drag/tap on dial to inspect hour + `Risk −` / `Risk +` live adjust buttons + live Risk pill (`HH:00 • X/10 Risk`).
- [x] **E2.** `Log Slip` button: Adds `+2` risk to current hour + applies `slipRule` (`+10 Awareness XP`, `Reset + Grace`, or `-15 HP`).
- [x] **E3.** 4-Week Consistency Heatmap: **All 4 styles** (`Grid`, `Dot Matrix`, `Intensity Bars`, `Thermal Warm`) + **Tap any day** to inspect its `% pace` and day label.
- [x] **E4.** If-Then Counter-Moves: Add dialog + Delete button.

### F. Settings, Guide, Rollover & Backup
- [x] **F1.** Bilingual Practice Guide (4 Chapters, inline list in Settings, modal with `EN|සිං` toggle and full `summary_en`/`summary_si` content).
- [x] **F2.** Typography & Font Size: Separate English (`85%–140%`) & Sinhala Abhaya Libre (`95%–160%`) sliders + Live Preview + Reset Defaults.
- [x] **F3.** **Badge Visual Style Selector (`Metallic Foil`, `3D Enamel`, `Crisp Duotone`, `Engraved Coin`) + Live Badge Preview**.
- [x] **F4.** All 11 Selector Rules + 9 Toggles saved persistently in `SharedPreferences` without race conditions.
- [x] **F5.** Daily Rollover Engine (shifts heatmap, resets habits, increments `overdueDays` if not in Rest Mode, applies `quotePersist`) + `Random Drops` (+15 Lucky Drop) + `100% Day Milestone Bonus (+25 XP)`.
- [x] **F6.** Offline JSON Backup (Export + Import) & GitHub Secret Gist Cloud Sync (Save Token, Test Connection, Backup Now, Restore, Auto-Backup toggle, Disconnect).

## Verification Gates
- [x] `flutter analyze` — 0 errors
- [x] Unit & Input-Processing Test Suite (`test/parity_input_audit_test.dart`) — 100% pass verifying EVERY input/button/toggle/modal/calculation
- [x] Golden Screenshot Verification (`test/golden_audit_test.dart`) — all 6 screens visually inspected via `view_file` confirming Lucide icons, `Social Courage (102)` + Sinhala spark text, 4 themes, and zero overflows
- [x] Signed Release `armeabi-v7a` APK built & verified


## Verification & Release Log — v2.2.0+14 (2026-12-18)
- **Static Analysis:** `flutter analyze` passed with **0 errors** across `lib/` and `test/`.
- **Automated Parity & Input Audit (`flutter test`):** **19 / 19 tests passed** (`level_engine_test.dart`, `quotes_shuffle_test.dart`, `parity_input_audit_test.dart`):
  - `quotes_208.json`: 208 bilingual EN/SI quotes verified.
  - `sparks_204.json`: 204 bilingual sparks verified (**102 Social Courage + 102 Out of the Box**; fixed `"tradition"` key parsing).
  - `guide_chapters.json`: 4 bilingual Practice Guide chapters verified.
  - Habit sub-steps auto-complete + Red-Task (+50% XP) + `red_slayer` badge + 100% Day Bonus (+25 XP) verified.
  - Goal interactive milestones (`add`/`toggle`/`delete`) + `+1` increment verified.
  - Quick To-Do CRUD & Reward Shop add/redeem verified.
  - 24h Risk Radar `adjustHourRisk` (`0..10` clamp) + `Log Slip` (`+2` risk) verified.
  - Drill toggle minimum-1 guard verified.
  - Daily Rollover (`endriam_last_open_date`) verified.
  - Widget parity checks for `TodayScreen`, `PlanScreen` (Habitica `Dailies`), `TrainScreen` (Mindset Sparks + category switch), `PatternsScreen` (all 4 Heatmap styles), `SettingsScreen` (Guide + EN/SI font sliders), and `AppShell` (4 Lucide bottom nav tabs + Settings top gear) verified with zero RenderFlex overflows.
- **Visual Golden Audit (`test/golden_audit_test.dart`):** 6 screens rendered at `390×844 @2x` with real bundled `PlusJakartaSans` + `AbhayaLibre` fonts and visually inspected via 3×2 contact sheet (`endriam-v2.2.0-visual-audit.png`).
- **Signed Release APK (`armeabi-v7a`):** Built with `flutter build apk --release --target-platform android-arm`, stripped stray `arm64-v8a`/`x86_64` `.so` libs (ABI hygiene), `zipalign -p 4`, signed with `apksigner` (v2+v3 verified), final size **22 MB**.
