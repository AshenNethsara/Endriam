## [3.5.0] - 2026-12-21
### Major Streamlining & Visual Overhaul
- **Today Tab Locked CTAs & Top-Bar Coins**: Replaced generic "Add Task" with tab-specific actions (`Add Habit`, `Add Daily`, `Add To-Do`), locked the creation drawer to the active tab's type, wired the missing `Notes` input field, and moved the live Coins counter with coin icon directly to the left of the Settings icon on the Today AppBar.
- **Lighter Architecture (Removals)**: Completely removed Quit Timer, Companion Tree (including all 15 PNG assets), 24-Hour Risk Radar, and the Support Recovery sub-tab.
- **Toolkit Tab**: Renamed Support to **Toolkit** with a dedicated lightning icon, surfacing Rescue Tasks and Wisdom Quotes directly.
- **Auto-Status Calendar & Day Breakdown**: Replaced the 3-button manual date override popup with automatic day classification computed from all Today positive/negative inputs (Habits, Dailies, To-Dos), with an informative Day Breakdown sheet on tap.
- **Live Heatmap Style Switching**: Mounted the Consistency Heatmap directly in Progress wired to live v3 Today completions so switching among all 4 styles updates immediately.
- **Redesigned Savings Calculator**: Added a clean hero total paired with a non-clipping `7 Days / 30 Days / 1 Year` projection strip and fixed deleted savings units resurrecting on restart.
- **Distinct 3D Enamel vs Crisp Duotone Badges**: Rebuilt `3D Enamel` as a raised glossy enamel pin (dome sheen, metallic rim, drop shadow, white glyph) vs flat borderless `Crisp Duotone`.
- **Clean Coin Activities**: Formatted all Recent Coin Activity reasons into human-readable labels with zero underscores.
- **Settings Descriptions & Full Backup/Restore**: Added concise descriptions to every Settings option and sub-option, and included all SharedPreferences settings and bookmarked quotes in JSON/Cloud Backup & Restore (Replace & Merge).
- **64-bit (`arm64-v8a`) Updater & Install Crash Fix**: Prioritized `arm64-v8a` over `universal` across multi-ABI arrays, validated exact cached APK filename/ABI, added Android 11+ installer `<queries>`, `ClipData`/`grantUriPermission`, `getPackageArchiveInfo` pre-validation, and flushed `.part` downloads.
- **Full SE Testing Pyramid**: Verified 66/66 automated tests across Unit, Integration, Widget/Visual, and System/E2E Acceptance suites.

## [3.4.3+39] - 2026-12-21

### Improved
- **New "Break the Loop" Pure OLED App Icon:** Replaced the launcher icon and splash screen emblem with a pure mathematical vector "Break the Loop" icon (bone-white broken habit loop `#F8FAFC` + forward emerald spear-arrow `#10B981` on a Pure OLED `#0B0E14 -> #07090D` canvas), including Android Adaptive foreground/background XML, Android 13+ Material You monochrome icon, and 4x-supersampled mipmap PNGs across all 5 densities (`mdpi` to `xxxhdpi`).

## [3.4.2+38] - 2026-12-21

### Improved
- **Today Tab Sub-Tabs & Tag Highlighting:** Separated Habits, Dailies, To-Dos, and Quit Timers into dedicated sub-tabs with live comma-separated `#tag` chip previews, case-insensitive tag deduplication, and empty-state quick-add CTA.
- **Companion Tree Presentation:** Retained the original 15 crisp vector tree PNGs, removed the dark circular backing disc, enlarged to `124dp`, added crisp Light-mode tinting (`#14532D`) for Line Art, and moved the Tree Style selector to Settings.
- **Milestone Coins UX:** Added lock icon, progress indicator, and tap feedback to locked Milestone tiles (orange SnackBar showing remaining time or Quit Timer prompt; green SnackBar on claim).
- **Unified Feedback SnackBars:** Added floating colored SnackBar feedback (`#D97706` orange for warnings/locked/insufficient coins/slips; `#15803D` green for earned/claimed/saved) across Today, Rewards, Patterns, Support, and Settings.
- **Multi-Unit Savings Calculator & Settings Organization:** Moved Coin Rules, Companion Tree Style, and Multi-Unit Savings Calculator (Add/Edit/Delete) to Settings; added read-only formatted Multi-Unit Savings Summary to Progress.
- **7-Day Risk Radar & Support Cleanup:** Computed 24-Hour Risk Radar strictly from the last 7 days of activity (removed manual Risk +/- and If-Then Counter-Moves); streamlined Support tab to SOS Breathing, midnight-safe Morning Pledge, and Focus/Quotes/Sparks/Guide.

### Fixed
- Prevented To-Do coin farming when toggling completion off and back on.
- Cleared orphaned `selectedTag` filter automatically when deleting the last task with that tag.
- Fixed 1.3x Rewards Shop header overflow on narrow `360dp` screens.
- Locked future months and future dates in the Monthly Dot Calendar with localized weekday headers.
- Fixed `SwitchListTile` `Material` ancestor assertion in Security Settings and bottom nav label ellipsis.

## [3.0.0] - 2026-12-20

### Added
- **Data Foundation & Migration (v3 -> v4):** Lossless SQLite migration adding 9 `v3_*` tables while preserving all 11 v2.5.0 tables and 1,591 bilingual quotes. Pure Dart domain calculators for schedules, streaks, clean ratios, coin rules, avatar stages, savings, insights, and salted PIN hashing.
- **4-Tab Navigation + Settings Drawer:** Dedicated Today, Progress, Rewards, and Support tabs with Dark OLED and Light themes and Flutter `gen-l10n` ARB localization (`lib/l10n/app_en.arb`).
- **Today Tab:** Habits (`+`/`-`), flexible Dailies (daily, weekdays, every N days), Checklist To-Dos, Quit Timers (Minor Lapse vs. Full Reset), tag filters, and discreet local reminders (`NotificationVisibility.private`; removed `SCHEDULE_EXACT_ALARM`).
- **Rewards Tab (Gentle Gamification):** Original Flutter-drawn 5-stage non-regressing companion avatar, custom real-life reward shop, configurable coin rules (`+10` earn, `-3` miss, floored at `0`, penalty configurable to `0`), and one-time milestone coin bonuses (`24h`..`1y`).
- **Support Tab (Offline Recovery):** 1-tap offline SOS flow (60s `4-4-4-4` box breathing -> Do-Instead task -> urge log), press-and-hold Morning Pledge showing top 3 reasons, Evening Review, Personal Reasons reorder manager, and untouched `FocusScreen` with all 1,591 bilingual quotes.
- **Progress Tab (Insights):** Monthly Dot Calendar with tap-to-edit (`Clean`, `Lapse`, `Reset`, `Clear`), Clean Streak & 30-day Clean Ratio cards, Simple Statistics with calm empty/sparse states, custom-unit Savings Calculator, and embedded 24-Hour Risk Radar.
- **Privacy, App Lock & Home-Screen Widget:** Salted SHA-256 PIN lock (`flutter_secure_storage`), optional Biometric unlock (`local_auth` + `FlutterFragmentActivity`), Hide in Recent Apps (`FLAG_SECURE`), and discreet Android Home-Screen Widget.
- **Backup & Open-Source Release:** Versioned JSON export/import with safe Merge-or-Replace choice, updated Google Drive `appDataFolder` sync including `v3_*` tables, `CONTRIBUTING.md`, Third-Party Licenses screen (GPL v3.0), and updated GitHub Actions release workflow.

# Endriam Changelog

## [2.3.2+18] — 2026-12-18 (Refined App Icon — Minimal Flat Pro Adaptive & Legacy Set)
### Improved
- **Fine-Tuned Folded-Paper "E" Launcher Icon:** Refined the existing Folded-Paper E monogram into a crisp Material-You vector (`Minimal Flat Pro`) with clean 45° mitered folds, removed jagged inner spine notches, smooth radial deep-teal backdrop (`#103337` → `#07191B`), optical horizontal centering, and reduced 44dp height inside Android's 66dp circular safe zone for generous breathing room.
- **Full Android Adaptive, Monochrome & Legacy Densities:** Updated `assets/icons/endriam_logo.svg`, `ic_launcher_foreground.xml`, `ic_launcher_background.xml`, added Android 13+ `ic_launcher_monochrome.xml`, and generated crisp `mipmap-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}` `ic_launcher.png` & `ic_launcher_round.png` assets.

## [2.3.1+17] — 2026-12-18 (Cognitive Drills Visual Redesign & Alignment Polish)
### Improved
- **Unified Endriam Drill UI (`lib/features/train/drills/drill_ui_kit.dart`):** Redesigned all 4 cognitive drill screens (`Schulte 5×5`, `Go / No-Go`, `Visual 3×3 N-Back`, `Adaptive Digit-Span`) with matching color-coded Lucide headers, rounded back buttons, 3-metric HUD telemetry cards with progress bars, segmented mode switchers, centered interactive arenas, and full-width bottom action buttons.
- **Zero Missing Material Glyphs:** Replaced remaining `Icons.play_arrow_rounded` / `Icons.refresh_rounded` (which rendered as missing squares `□` on release builds) with crisp Lucide `EndriamIcon` glyphs.
- **Built-In Digit-Span Numeric Keypad:** Replaced the raw text field with an on-screen 3×4 tactile numeric keypad (`0–9`, `CLR`, `⌫`) + digit slot boxes so the Android system keyboard never blocks the UI.
- **Zero-`shrinkWrap` Drill Grids:** Converted Schulte 5×5 and N-Back 3×3 from `GridView.builder` to lightweight `Column`/`Row` layouts for 60fps smoothness.

## [2.3.0+16] — 2026-12-18 (Google Drive One-Tap Cloud Backup & Release Internet Permission)
### Added
- **Google Drive `appDataFolder` Cloud Sync (`lib/core/services/google_drive_sync_service.dart`):** Native Android **Sign in with Google** (`google_sign_in` 6.3.0) + zero-bloat `dart:io` `HttpClient` Google Drive v3 REST API (`Backup to Drive` / `Restore` in hidden private `appDataFolder`).
- **Dual-Provider Cloud Sync Modal (`Settings → Cloud Sync`):** Clean segmented switcher between **Google Drive** (default) and **GitHub Gist**.
- **Setup Documentation:** Added `docs/GOOGLE_DRIVE_SYNC_SETUP.md` with exact package name (`com.endriam.app`) and release keystore SHA-1 fingerprint.

### Fixed
- **Release APK `INTERNET` Permission:** Explicitly declared `<uses-permission android:name="android.permission.INTERNET" />` in `AndroidManifest.xml` so both Google Drive Sync and GitHub Secret Gist Sync work reliably in signed release APKs.

## [2.2.1+15] — 2026-12-18 (60fps Smoothness & 32-bit GPU Optimization Patch)
### Performance
- **Disabled Impeller OpenGLES Fallback (`EnableImpeller=false`):** Switched 32-bit `armeabi-v7a` rendering from Impeller OpenGL ES to hardware-accelerated Skia for dramatically lighter, smoother scrolling and gesture latency.
- **Selective `MaterialApp` Rebuilds (`lib/main.dart`):** Scoped `settingsProvider.select((s) => (s.themePreset, s.englishFontScale))` and skipped `DynamicColorBuilder` unless Material You is active — eliminating full-app theme rebuilds on routine taps/toggles.
- **Active-Tab-Only Shell (`lib/features/shell/app_shell.dart`):** Replaced `IndexedStack` (which kept all 4 screens rebuilding in the background) with active-tab rendering + `PageStorageKey` scroll preservation (~75% less UI thread work per tap).
- **GPU Texture Caching (`RepaintBoundary`):** Wrapped `FoldedPaperELogo`, `TierEmblem`, `MintedCoinIcon`, `_MiniRadarPainter`, and the 4-Week Heatmap in `RepaintBoundary` so vector emblems/charts don't repaint on scroll.
- **Zero-`shrinkWrap` 4-Week Heatmap & `ClampingScrollPhysics`:** Replaced `GridView.builder(shrinkWrap: true)` in `PatternsScreen` with a lightweight 4×7 `Column`/`Row` layout and added `ClampingScrollPhysics` + `cacheExtent: 600` across all 5 screens.

## [2.2.0+14] — 2026-12-18 (Full HTML v1.4.4 Parity & Zero-Hallucination Audit Release)
### Fixed
- **Train Mindset Sparks (204 Cards):** Fixed JSON category mapping (`tradition` -> `category`) so all **102 Social Courage** and **102 Out of the Box** bilingual cards render immediately on top of the Train tab with category switching, `<`/`>` navigation, and `EN | සිං` toggle.
- **Exact Lucide SVG Iconography:** Replaced generic Material `Icons.*` with a zero-dependency `CustomPainter` Lucide 1.9px–2.2px icon set (`lib/core/widgets/endriam_icons.dart`) plus the custom **Minted Golden Coin SVG** across Bottom Nav, Top Bar, Train 2×2 tiles, Plan actions, and Today KPI cards.
- **32-bit `armeabi-v7a` ABI Hygiene:** Stripped stray `arm64-v8a` / `x86_64` `libdatastore_shared_counter.so` files before `zipalign` & `apksigner` so 64-bit devices launch the 32-bit APK cleanly without native-library crashes.
- **Habit Sub-Steps Red-Task Parity:** Completing all sub-steps of an overdue habit now awards Red-Task (+50% XP), unlocks `red_slayer`, and triggers the 100% Day Bonus (+25 XP).

### Added
- **Offline Typography & Independent Font Scaling:** Bundled `PlusJakartaSans` (EN, `85%–140%`, default `100%`) and **`AbhayaLibre` ONLY** (Sinhala, 4 weights, `95%–160%`, default `120%`, zero UN-Abhaya) with independent Settings sliders, live bilingual preview, and `Reset Defaults`.
- **4 Badge Visual Styles + Live Preview:** Metallic Foil, 3D Enamel, Crisp Duotone, and Engraved Coin across `TierEmblem`, `MasteryBadgeWidget`, and Settings Live Preview.
- **Inline 4-Chapter Bilingual Practice Guide:** Accessible directly from Settings (`EN • සිංහල`).
- **GitHub Secret Gist Cloud Sync:** Zero-dependency `dart:io` `HttpClient` sync (`testConnection`, `backupSnapshot`, `restoreSnapshot`).
- **Automated Parity & Visual Audit Suites:** `test/parity_input_audit_test.dart` (19 passing tests) and `test/golden_audit_test.dart` (6 rendered screens).
- **Project Documentation:** `docs/ENDRIAM_PARITY_TODO.md`, `CHANGELOG.md`, and `README.md`.
