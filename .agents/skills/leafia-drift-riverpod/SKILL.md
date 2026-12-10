---
name: leafia-drift-riverpod
description: >-
  Use this skill when modifying Drift SQLite tables, enums, DAOs, adaptive
  watering logic, soil mix validation, or Riverpod providers in Leafia.
---

# Leafia Drift & Riverpod Conventions

## Drift Database Rules
1. All tables reside in `lib/data/db/tables/`, enums in `lib/data/db/enums.dart`, and DAOs in `lib/data/db/daos/`.
2. Always enable foreign keys in `AppDatabase.migration.beforeOpen` via `await customStatement('PRAGMA foreign_keys = ON');`.
3. Use `.clientDefault(() => EnumValue.defaultVal.name)` for `textEnum` defaults instead of `withDefault(Constant(...))`.
4. After editing any table, DAO, or `app_database.dart`, regenerate code with:
   `dart run build_runner build --delete-conflicting-outputs`
5. Keep `*.g.dart` files committed.

## Adaptive "Still Damp" Watering Rules (`AdaptiveWateringScheduler`)
- Tapping **Still Damp** logs `CareLogAction.stillDampSnoozed`, sets `nextDueAt` to `dateOnly(now) + 2 days`, and increments `snoozeCountCurrentCycle`.
- Completing a watering task resets `snoozeCountCurrentCycle` to `0` and sets `nextDueAt` to `dateOnly(now) + intervalDays`.
- If `snoozeCountCurrentCycle >= 1`, `consecutiveSnoozeCycles` increments by 1; otherwise it resets to `0`.
- Suggest extending `intervalDays` to `intervalDays + 1` when `taskType == CareTaskType.water`, `adaptiveEnabled == true`, and (`consecutiveSnoozeCycles >= 2` OR `snoozeCountCurrentCycle >= 2`).
- Accepting (`Update`) increments `intervalDays` by 1, advances `nextDueAt` by 1 day, and resets `consecutiveSnoozeCycles` to `0`. Declining (`Keep`) preserves `intervalDays` and resets `consecutiveSnoozeCycles` to `0`.

## Soil Mix 100% Validation (`SoilMixValidator`)
- Mix name must be non-blank; ingredients list must be non-empty.
- Ingredient names must be non-blank and case-insensitively unique per mix.
- Every ingredient percentage must be `1..100` and total percentage must equal `100`.
- Always enforce validation inside `RecipesDao.createSoilMix` and `RecipesDao.updateSoilMix` transactions.

## Riverpod & Testing
- Use `Notifier`, `AsyncNotifier`, `StreamProvider`, and `Provider` with plain `Ref`. Never use `StateProvider`.
- In unit tests, instantiate `AppDatabase(NativeDatabase.memory())` and always close it in `tearDown` / `addTearDown`.
- In Flutter widget tests (`testWidgets`), pass `DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true)` to `AppDatabase`, unmount `ProviderScope`, and call `await db.close()` so Drift does not leave pending `Timer.run` handles in `FakeAsync`.
