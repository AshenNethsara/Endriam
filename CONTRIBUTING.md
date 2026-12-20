# Contributing to Endriam

Thank you for your interest in contributing to **Endriam**, a 100% free, open-source (GNU GPL v3.0), offline-first habit and recovery Android app built with Flutter.

## Non-Negotiable Project Principles

1. **Offline-First and Solo:** Never add analytics, telemetry, crash trackers, ads, accounts, servers, or social features. The only optional network feature is user-initiated Google Drive backup (`appDataFolder` scope).
2. **Gentle Game Design:** Progress is encouraging, never shaming. A missed Daily may deduct a small configurable coin amount (floored at 0, configurable to 0), never avatar stages, lifetime progress, or levels.
3. **Keep It Simple:** Do not add RPG classes, pets, mounts, equipment shops, guilds, parties, quests, gems, or subscriptions.
4. **Discreet by Default:** Notifications, lock screens, and home-screen widgets must never reveal the specific habit being tracked or quit.
5. **Preserve Existing Data:** Any SQLite schema change requires a versioned migration in `lib/data/db/migrations/` and a dedicated migration test proving zero data loss from prior versions.
6. **Separate Logic from UI:** All calculators (schedules, streaks, clean ratios, coin rules, avatar stages, savings, insights, PIN hashing) must live as pure Dart classes under `lib/domain/calculators/` with unit tests.
7. **Localization Ready:** Put all new user-facing UI strings in `lib/l10n/app_en.arb` and regenerate with `flutter gen-l10n`. Keep the existing bilingual (English / Sinhala) quote and practice guide assets intact.
8. **Original Art Only:** Use Flutter-drawn shapes and original icons. Never copy third-party code or artwork.
9. **Never Commit Secrets:** Never commit `.jks`, `.keystore`, `key.properties`, API keys, or OAuth tokens.

## Local Development Setup

```bash
flutter pub get
flutter gen-l10n
```

### Running Tests

```bash
flutter test test/v3_calculators_test.dart test/v4_migration_test.dart test/v3_today_screen_test.dart test/v3_rewards_screen_test.dart test/v3_support_screen_test.dart test/v3_insights_and_security_test.dart test/v3_backup_restore_test.dart test/level_engine_test.dart test/parity_input_audit_test.dart test/quotes_shuffle_test.dart
```

### Pull Request Checklist

- Unit tests cover all new pure Dart domain logic.
- Widget tests cover new screens or user flows.
- `flutter analyze` reports zero errors.
- No hard-coded user-facing strings outside `lib/l10n/app_en.arb`.
- No secrets, keystores, or analytics dependencies added.

## License

By contributing to Endriam, you agree that your contributions will be licensed under the GNU General Public License v3.0 (GPL-3.0). See `LICENSE` for details.
