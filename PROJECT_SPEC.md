# Project Specification: Offline-First Indoor & Veranda Houseplant Tracker

## 1. Project Overview & Goals
Build a tactile, animation-rich, **offline-first Android Flutter app** for tracking **potted indoor and veranda houseplants** (e.g., Monstera, Peace Lily, Calathea, Pothos, Spider Plant, ZZ Plant, Jade—strictly container houseplants, NOT outdoor trees or farm crops).

- **Phase 1 Priority:** Ship a rock-solid personal daily driver with zero login screens, zero cloud backend, and 100% local SQLite persistence.
- **Play Store Readiness:** Structure code, permissions, and local notifications cleanly so the app can later publish to Google Play without architectural rewrites.
- **Visual Reference:** Match the attached Google Stitch UI screenshots and `DESIGN.md` strictly for layout, spacing, color palette, typography, and component hierarchy.

---

## 2. Tech Stack & Architecture
- **Framework:** Flutter (Dart, Impeller renderer, Material 3 base overridden by custom theme tokens).
- **Local Persistence:** `drift` + `drift_flutter` (SQLite) with `drift_dev` and `build_runner`. Reactive streams (`watch*`) drive all UI lists.
- **State Management:** `flutter_riverpod` (prefer Riverpod `Notifier` / `AsyncNotifier` + `StreamProvider` over legacy `StateProvider`).
- **Navigation:** `go_router` using `StatefulShellRoute.indexedStack` for the 4 persistent bottom navigation tabs (`Today`, `My Plants`, `Propagate`, `Recipes`) plus detail/modal routes.
- **Notifications:** `flutter_local_notifications` + `timezone` + `flutter_timezone`.
  - **Play Store Constraint:** Use `AndroidScheduleMode.inexactAllowWhileIdle` (do NOT request `USE_EXACT_ALARM`). Register `RECEIVE_BOOT_COMPLETED` and scheduled notification boot receivers so reminders survive reboots. Request Android 13+ `POST_NOTIFICATIONS` permission only upon user interaction, never blindly on first frame.
- **Motion & UI:** `flutter_animate`, `rive` (with graceful vector/CustomPainter fallback until `.riv` files are supplied), `CustomPainter`, and `HapticFeedback`.
- **Media & Local Files:** `camera` (for ghost-overlay photo capture), `image_picker`, `path_provider`, and `flutter_image_compress` (store compressed JPEGs inside app documents directory; store relative file paths in SQLite).
- **Weather & Daylight Context (Optional + Offline-Safe):** Fetch local temperature, humidity, sunrise, and sunset from Open-Meteo (no API key required) using cached coordinates or manual city selection; cache locally in SQLite/SharedPreferences. Always fall back to local astronomical sunrise/sunset calculation (or default 6:00 AM – 6:00 PM) when offline so the daylight loader never breaks.

### Recommended Folder Structure (Feature-First)
```text
lib/
  app/
    router.dart
    theme.dart          # Tokens from DESIGN.md
  core/
    constants/
    services/
      notification_service.dart
      photo_storage_service.dart
      weather_daylight_service.dart
    widgets/
      hold_to_act_button.dart    # Press-and-hold liquid fill + 3D lip
      daylight_arc_widget.dart   # Sunrise-to-sunset CustomPainter
      plant_mood_avatar.dart     # Rive wrapper with animated fallback
      tactile_button.dart
  data/
    db/
      app_database.dart
      tables/
      daos/
    seed/
      starter_plants_library.dart
      demo_seed.dart             # Optional dev toggle to load sample data
  features/
    today/
    plants/
    plant_passport/
    propagate/
    recipes/
  main.dart
```

---

## 3. Visual Design System & UI Rules
Follow `DESIGN.md` and the Stitch exports strictly. Key tokens and rules:
- **Background:** Warm cream `#F7F6F1`.
- **Cards:** Pure white `#FFFFFF`, `20px–24px` border radius, subtle low-opacity soft shadow, no harsh black borders.
- **Color Roles:**
  - Deep Botanical Forest Green (`#2D5A43`): Brand primary, active pills, fertilize actions, thriving chips.
  - Warm Terracotta Clay (`#C86D51`, darkened ~10% on filled buttons for white-text contrast): Pot/soil tags, rotate pot actions, thirsty badges.
  - Sky Water-Blue (`#3B9ED8`, darkened ~10% on filled buttons for white-text contrast): Watering actions, liquid fill animations, task progress ring.
  - Soft Sage Tint: Batch action banner ("X plants in [Space] need care").
- **Typography:** `Plus Jakarta Sans` (or `Nunito`), bold high-contrast headings, `FontFeature.tabularFigures()` for dates, temperatures, and day counts.
- **Primary Action Buttons:** Pure white text and icons on all colored action buttons (`Hold to Water`, `Mark Rotated`, `Hold to Feed`, `Log Zone`), with a subtle `3px` darker bottom edge ("3D lip") that depresses flat on press with `HapticFeedback.lightImpact()`.
- **Top Header Bar:**
  - Left: `Day, Mon D • 22°C • 64%` (with subtle weather icon).
  - Right: Floating sunrise-to-sunset daylight progress arc directly on the cream background (no white pill box around it), solid warm amber sun dot, tiny sunrise/sunset line icons next to times.
  - Leave proper `SafeArea` top padding so the Android status bar never crowds the header.

---

## 4. Local SQLite Database Schema (Drift)

Implement the following relational tables with foreign keys enabled (`PRAGMA foreign_keys = ON`):

1. **`spaces`**
   - `id` (PK), `name` (e.g., "Shaded Veranda", "Living Room", "Study Desk")
   - `lightLevel` (enum: `low`, `mediumIndirect`, `brightIndirect`, `partialDirect`)
   - `airflowNote` (text, e.g., "High Airflow", "AC Room", "Humid Corner")
   - `sortOrder` (int), `createdAt` (DateTime)

2. **`soil_mixes`**
   - `id` (PK), `name` (e.g., "Chunky Aroid Mix"), `notes` (text?), `createdAt` (DateTime)

3. **`soil_mix_ingredients`**
   - `id` (PK), `mixId` (FK -> `soil_mixes.id` ON DELETE CASCADE)
   - `ingredientName` (e.g., "Coco Peat", "Vermicompost", "Wood Charcoal", "Coarse Sand", "Perlite")
   - `percentage` (int, ingredients per mix must validate to 100%)
   - `colorHex` (text, earthy palette hex for stacked ratio bar)

4. **`fertilizers`**
   - `id` (PK), `name` (e.g., "NPKS Granules", "Liquid Humus 15%"), `npkRatio` (text?, e.g., "12-16-22"), `defaultDilution` (text?, e.g., "2ml/L"), `notes` (text?), `createdAt` (DateTime)

5. **`plants`**
   - `id` (PK), `spaceId` (FK -> `spaces.id`), `soilMixId` (nullable FK -> `soil_mixes.id`)
   - `nickname` (text), `speciesName` (text), `coverPhotoPath` (text?)
   - `acquiredAt` (DateTime?)
   - `potMaterial` (enum: `terracotta`, `plastic`, `ceramic`, `selfWatering`, `nursery`, `glass`)
   - `potSizeInches` (real?, e.g., `6.0`)
   - `hasDrainage` (bool, default `true`)
   - `wateringMethod` (enum: `topWater`, `bottomWater`, `mistOnly`)
   - `mistingSensitive` (bool, default `false`)
   - `petSafe` (bool?)
   - `status` (enum: `thriving`, `thirsty`, `needsAttention`, `quarantined`, `dormant`)
   - `notes` (text?), `createdAt` (DateTime)

6. **`care_schedules`**
   - `id` (PK), `plantId` (FK -> `plants.id` ON DELETE CASCADE)
   - `taskType` (enum: `water`, `fertilize`, `rotate`, `mist`, `wipeLeaves`, `repot`, `treatment`)
   - `intervalDays` (int)
   - `adaptiveEnabled` (bool, default `true` for watering)
   - `nextDueAt` (DateTime)
   - `lastCompletedAt` (DateTime?)
   - `snoozeCountCurrentCycle` (int, default `0`)
   - `consecutiveSnoozeCycles` (int, default `0`)
   - `fertilizerId` (nullable FK -> `fertilizers.id`)
   - `customNote` (text?), `isActive` (bool, default `true`)

7. **`care_logs`**
   - `id` (PK), `plantId` (FK -> `plants.id` ON DELETE CASCADE), `scheduleId` (nullable FK -> `care_schedules.id`)
   - `taskType` (enum), `action` (enum: `completed`, `stillDampSnoozed`, `snoozed`, `skipped`)
   - `loggedAt` (DateTime), `fertilizerId` (nullable FK), `dilutionUsed` (text?), `notes` (text?)

8. **`growth_photos`**
   - `id` (PK), `plantId` (FK -> `plants.id` ON DELETE CASCADE)
   - `filePath` (text), `takenAt` (DateTime), `note` (text?)

9. **`propagations`**
   - `id` (PK), `parentPlantId` (nullable FK -> `plants.id`)
   - `name` (text), `speciesName` (text?)
   - `medium` (enum: `water`, `sphagnumMoss`, `perlite`, `cocoPeat`, `soil`)
   - `containerNote` (text?, e.g., "Glass Tube")
   - `stage` (enum: `cutting`, `rooting`, `rooted`, `potted`)
   - `startedAt` (DateTime)
   - `waterRefreshIntervalDays` (int?, e.g., `5` when `medium == water`)
   - `nextWaterRefreshAt` (DateTime?)
   - `photoPath` (text?), `notes` (text?)

---

## 5. Core Features & Business Logic

### Tab 1: Today Dashboard (`/today`)
- **Greeting Header:** Dynamic greeting (`Good Morning` / `Good Afternoon` / `Good Evening`), circular progress ring (`X of Y tasks done` for today), and quick-add `+` button (opens quick sheet: Add Plant / Add Cutting / Log Ad-hoc Care).
- **Space Filter Pills:** Horizontal scrollable pills (`All Spaces` + every user `Space`). Filters both the batch banner and task cards.
- **Batch Zone Banner:** Appears when >=2 tasks are due in a single space (e.g., `"3 plants in Shaded Veranda need care"` with a `Log Zone` button). Tapping `Log Zone` logs all due tasks in that space in one DB transaction and shows an `Undo` snackbar.
- **Dynamic Task Cards:**
  - Thumbnail with corner plant mood badge (`thriving`/`thirsty`), plant name, space + light label, task + pot chip (`Water • Terracotta 6 in`, `Rotate Pot • Ceramic 8 in`, `Fertilize NPK • Nursery 5 in`).
  - **Dynamic Action Buttons by `taskType`:**
    - `water`: Sky-blue `Hold to Water` (press-and-hold ~850ms liquid fill) + secondary `Still Damp` button.
    - `fertilize`: Forest-green `Hold to Feed` (press-and-hold) + secondary `Snooze` button.
    - `rotate`: Terracotta `Mark Rotated` (single tactile tap) + secondary `Snooze` button.
    - `mist` / `wipeLeaves` / `repot` / `treatment`: Task-appropriate label (`Mark Misted`, `Mark Wiped`, `Mark Repotted`, `Log Treatment`) + `Snooze`.
- **Adaptive "Still Damp" Logic:**
  - Tapping `Still Damp` inserts a `stillDampSnoozed` row in `care_logs`, delays `nextDueAt` by **+2 days** (from today), and increments `snoozeCountCurrentCycle`.
  - When a plant is watered after `snoozeCountCurrentCycle >= 1` for **2 consecutive cycles** (or snoozed >=2 times in one cycle) and `adaptiveEnabled == true`, display a gentle dismissible prompt/snackbar: *"Still damp often — extend [Plant]'s watering interval from X to X+1 days?"* with `Update` / `Keep`.
- **Completed Today Accordion:** Collapsible card at the bottom listing tasks completed today with green checkmarks and an undo option on long-press/tap.

### Tab 2: My Plants (`/plants`)
- **Header:** `"My Plants"`, total potted count badge, live search bar toggle (filters by nickname, species, space, or soil mix), and `+ Add Plant` button.
- **Space / Microclimate Section:** Filter chips or expandable headers displaying each space's light level, airflow note, and plant count; ability to create/edit/reorder Spaces.
- **2-Column Plant Grid:**
  - Rounded top photo with subtle bottom scrim and status chip (`Thriving`, `Thirsty`, `Quarantined`).
  - Plant name, micro-label (`Terracotta • Chunky Aroid`), and compact countdown bar (`Water in 2 days` / `Due today`).
  - Tapping a card uses a `Hero` photo transition into **Plant Passport**.
- **Add / Edit Plant Flow:** Clean multi-section bottom sheet or form with quick pickers from a bundled offline starter JSON of ~40 popular houseplants (autofills species + sensible default watering/light values while keeping every field editable).

### Detail Route: Plant Passport (`/plants/:id`)
- **Hero Header:** Full-width plant photo (`Hero`), back & edit icons, and a floating rounded card showing the `PlantMoodAvatar` + status summary (`Thriving • Next water in 3 days`).
- **Identity Row:** Nickname, species, space + light pill, and pet-safety badge.
- **3-Column Potted Specs Strip:** Soft-tinted stat cards for **Pot** (`Terracotta 6 in • Drainage`), **Mix** (`Chunky Aroid Blend` — tappable to jump to recipe), and **Watering** (`Top Water • ~5d Adaptive`).
- **Care Cycles List:** All active schedules for this plant (Watering, Fertilizing, Pot Rotation, Leaf Wipe, Repotting, plus Quarantine/Treatment toggle) with inline quick-log, `Still Damp` snooze on watering, and edit/add schedule controls.
- **Growth Journal:** Horizontal dated photo timeline (`Oct`, `Nov`, `Dec`) + prominent `Add Ghost-Overlay Photo` button.
  - **Ghost-Overlay Camera Screen:** Opens live camera preview with the plant's most recent growth photo rendered on top at adjustable opacity (`0%–70%` slider, default `35%`) so the user can align framing before snapping. Tapping the timeline opens a scrubbable before/after growth slider view.
- **Sticky Bottom Action Bar:** Primary tactile action button for the next due care task (defaults to `Hold to Water`).

### Tab 3: Propagation Station (`/propagate`)
- **Header:** `"Propagation Station"`, active cutting count badge, `+ New Cutting` button.
- **Stage Filter Pills:** `All`, `In Water`, `In Moss/Perlite`, `Rooted`.
- **Cutting Cards:**
  - Photo thumbnail, cutting name, medium/container pill (`Glass Tube • Water`), 4-step visual progress stepper (`Cutting -> Rooting -> Rooted -> Potted`), elapsed day counter (`Day 11`), and latest root note.
  - If `medium == water` and refresh is due: water-blue `Refresh Water` button (logs refresh & advances `nextWaterRefreshAt`).
  - If `stage == rooted`: prominent forest-green `Move to My Plants` button that launches the pre-filled Add Plant screen and marks the cutting as `potted` upon save.

### Tab 4: Recipes & Nutrition (`/recipes`)
- **Header:** `"Mixes & Nutrition"` with a 2-option segmented switch: `Soil Mixes` | `Fertilizers`.
- **Soil Mixes View:**
  - `+ New Soil Recipe` button (dynamic ingredient rows with sliders/numeric inputs enforcing a 100% total).
  - Recipe cards showing mix name, `"Used by X plants"` badge, an **animated horizontal stacked proportional ratio bar** (earthy color-coded segments), and a clean color-dot legend underneath (e.g., `40% Coco Peat • 25% Vermicompost • 20% Charcoal • 15% Coarse Sand`).
- **Fertilizers View:**
  - `+ New Fertilizer` button (name, NPK ratio, default dilution).
  - Saved fertilizer cards + `"Recent Feeding Log"` feed pulled from `care_logs` where `taskType == fertilize`.
- **Settings / Backup Entry Point (gear icon on Recipes or My Plants header):**
  - Daily reminder time preference (single clean morning digest notification + optional evening check).
  - Local ZIP Export & Restore (bundles SQLite DB + `growth_photos` / plant images so data is never lost when changing phones).

---

## 6. Signature Animations & Motion Requirements
Build smooth 60–120fps animations that feel organic and responsive:
1. **`HoldToActButton` (`CustomPainter` + `AnimationController`):** While held (~850ms), an animated sine-wave liquid fills left-to-right or bottom-to-top inside the pill button with light periodic haptic pulses, ending in a crisp `HapticFeedback.mediumImpact()` + checkmark morph on completion. Releasing early springs the fill smoothly back to 0.
2. **Tactile 3D Button Lip:** Primary buttons depress `3px` downward on pointer-down with spring rebound on release.
3. **`DaylightArcWidget` (`CustomPainter`):** Draws a gentle dotted arc from sunrise to sunset with a solid terracotta/amber progress path and glowing sun dot smoothly animated on load to the current solar fraction.
4. **Hero & List Motion:** `Hero` photo transitions from grid to Plant Passport; subtle staggered card entrance (`flutter_animate`) and smooth collapse/expand when a task moves into `Completed Today`.
5. **Queue Complete Celebration:** When today's pending task count transitions from `1 -> 0`, play a lightweight leaf/water-droplet particle burst (`CustomPainter` or Lottie/Rive) and animate the progress ring to 100%.
6. **`PlantMoodAvatar`:** Build a clean widget interface accepting `PlantMood` (`thriving`, `thirsty`, `fed`, `quarantined`) that loads a `.riv` state machine when present and falls back cleanly to a cute animated vector leaf illustration so every screen works out of the box.
7. **Animated Ratio Bars:** Soil mix stacked bars animate smoothly from 0% to their target proportions on view.

---

## 7. Implementation Milestones (Build in Order)
Do NOT build everything in one unstructured pass. Implement and verify sequentially:
1. **Milestone 1 — Foundation:** Initialize Flutter project, configure `theme.dart` from `DESIGN.md`, set up Drift database tables/DAOs + codegen (`build_runner`), Riverpod providers, and `go_router` 4-tab shell. Add unit tests for adaptive `"Still Damp"` scheduling and soil-mix 100% validation.
2. **Milestone 2 — Today Dashboard & Motion Primitives:** Build `DaylightArcWidget`, `HoldToActButton`, `TactileButton`, space filter pills, batch `Log Zone`, dynamic task cards, adaptive snooze prompt, and `Completed Today` accordion.
3. **Milestone 3 — My Plants & Plant Passport:** Build spaces manager, 2-column grid with search, Add/Edit Plant with bundled starter houseplant library, Plant Passport detail view with `Hero` transition, care cycle editor, and Ghost-Overlay camera + growth timeline slider.
4. **Milestone 4 — Propagation Station & Recipes:** Build cutting cards, 4-step progress pipeline, water refresh reminders, `Move to My Plants` graduation flow, custom soil mix creator + animated stacked ratio bars, and fertilizer log.
5. **Milestone 5 — Polish & Reliability:** Wire `flutter_local_notifications` (inexact morning digest + boot receiver), Open-Meteo cached weather with offline daylight fallback, local ZIP backup/restore, empty states, and run `flutter analyze` + `flutter test`.