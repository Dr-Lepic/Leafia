# Leafia — Agent Instructions

## Project Identity
**Leafia** (design system: *Leafwise Botanical*) is an offline-first Android Flutter tracker for potted indoor and veranda houseplants. Zero login screens, zero cloud backend, 100% local SQLite persistence.

## Authoritative Specs & Repo Rules
- **Specifications:** Follow `PROJECT_SPEC.md` and local reference `Stitch UI/DESIGN.md` + `Stitch UI/*/code.html`.
- **Never commit `Stitch UI/`:** `Stitch UI/` is gitignored and must **never** be staged or committed to git.
- **Milestone Discipline:** Implement the 5 milestones in `PROJECT_SPEC.md` strictly in order. Never begin the next milestone until `flutter analyze` and `flutter test` pass cleanly.
- **Commit as you go:** Keep commits small, logical, and atomic.

## Architecture & Directory Layout (Feature-First)
```text
lib/
  app/             # router.dart, shell_scaffold.dart, theme.dart
  core/
    constants/
    services/      # adaptive_watering_scheduler.dart, soil_mix_validator.dart, etc.
    widgets/
  data/
    db/            # app_database.dart, enums.dart, tables/, daos/
    providers/     # database_providers.dart
    seed/
  features/
    today/
    plants/
    plant_passport/
    propagate/
    recipes/
  main.dart
```

## Engineering Rules
1. **Database (Drift + SQLite):**
   - Keep `PRAGMA foreign_keys = ON` in `AppDatabase.migration.beforeOpen`.
   - Drive UI lists with reactive `watch*` streams exposed via DAOs.
   - Keep generated `*.g.dart` files committed; run `dart run build_runner build --delete-conflicting-outputs` after any table or DAO change.
2. **State Management (Riverpod):**
   - Use `Notifier`, `AsyncNotifier`, `StreamProvider`, and `Provider` with plain `Ref`.
   - Never use legacy `StateProvider`.
3. **Navigation (GoRouter):**
   - Use `StatefulShellRoute.indexedStack` for the 4 persistent tabs (`/today`, `/plants`, `/propagate`, `/recipes`) plus top-level detail/modal routes such as `/plants/:id`.
4. **Design Tokens (`lib/app/theme.dart`):**
   - Always use `LeafiaColors`, `LeafiaTypography`, `LeafiaSpacing`, `LeafiaRadii`, `LeafiaShadows`, and `LeafiaMotion`.
   - Import `package:material_ui/material_ui.dart` instead of deprecated `package:flutter/material.dart` (Flutter 3.50+).
   - Never hardcode ad-hoc hex colors in feature widgets.
   - Apply `LeafiaTypography.tabular(...)` (`FontFeature.tabularFigures()`) to dates, temperatures, task counts, day counters, and pot sizes.
5. **Play Store & Offline Constraints:**
   - Notifications must use `AndroidScheduleMode.inexactAllowWhileIdle`; never request `USE_EXACT_ALARM`.
   - Never request `POST_NOTIFICATIONS` on first frame—only on explicit user interaction.
   - Bundle fonts and starter data locally so the app works completely offline.
