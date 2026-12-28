# Leafia

[![License](https://img.shields.io/badge/License-Apache_2.0-2D5A43.svg)](LICENSE)
[![Flutter](https://img.shields.io/badge/Flutter-3.50-3B9ED8.svg)](https://flutter.dev)
[![Storage](https://img.shields.io/badge/Storage-100%25_Local_SQLite-C86D51.svg)](lib/data/db/app_database.dart)
[![Tests](https://img.shields.io/badge/Tests-251_Passing-3A674F.svg)](test/)

**Leafia** is an offline-first Android Flutter companion for potted indoor and veranda houseplant keepers. Built with zero login screens, zero cloud backend, and 100% local SQLite storage, Leafia is designed for **real-world one-handed plant care** — standing on a sunlit veranda or walking room-to-room with a watering can in your other hand.

---

## Why Leafia Exists

Most plant tracker apps fail houseplants in the same two ways:

1. **Rigid calendar reminders cause root rot.** Watering every 7 days regardless of humidity, pot material, or season leads to overwatering. Leafia replaces blind timers with **Adaptive "Still Damp" Watering** — tap *Still Damp* when the soil is still moist to snooze 2 days, and after repeated damp cycles Leafia suggests extending the interval automatically. Pair it with **Seasonal Care Rhythm** (`Summer`, `Spring–Fall`, `Monsoon–Winter`) so schedules breathe with the weather.
2. **Simple care logs shouldn't require accounts, subscriptions, or Wi-Fi.** Every plant, care log, custom soil recipe, propagation cutting, and growth photo stays privately on your device in local SQLite, with portable **ZIP Backup & Restore** when you switch phones.

> **Scope:** Leafia is purpose-built for potted container houseplants (Monstera, Peace Lily, Calathea, Pothos, Spider Plant, ZZ Plant, Jade, etc.) across indoor and veranda microclimates — not outdoor lawns or agriculture.

---

## What You Can Do in Leafia

### 1. Today Dashboard — Clear Your Morning Queue in Under a Minute
- **Hold to Water / Feed:** Tactile `~850ms` press-and-hold liquid-fill pills with haptic feedback, smooth collapse exit animations, and instant one-tap **Undo** (plus keyboard & TalkBack activation).
- **Still Damp (`+2d` Adaptive Learning):** Defers watering by 2 days and tracks consecutive damp streaks to suggest smarter intervals.
- **Batch `Log Zone`:** Water or tend an entire room/veranda in a single atomic transaction when multiple plants in the same space are due.
- **Daylight Arc & Weather Context:** Floating sunrise-to-sunset arc with cached Open-Meteo weather (and seamless offline astronomical fallback).

### 2. My Plants & Plant Passport — Deep Potted-Container Modeling
- **Adaptive Layout:** Multi-column grid on phones and portrait tablets, transforming automatically into a **two-pane Master-Detail split view** (`My Plants` + live `Plant Passport`) on expanded tablets and unfolded foldables (`≥880dp`).
- **Microclimate Spaces:** Organize plants by room/veranda light level, airflow notes, and measured Lux.
- **Plant Passport Dossier:** Pot material, pot size, drainage, watering method, assigned soil mix, care cycles, care history timeline, and granular **Cats / Dogs / Humans toxicity breakdown**.
- **Ghost-Overlay Growth Camera & Timeline Scrubber:** Align new monthly photos over a semi-transparent previous snapshot (`0%–70%` opacity) and compare growth with a drag-to-scrub before/after slider.

### 3. Propagation Station
- Track cuttings across **Water**, **Sphagnum Moss**, **Perlite**, and **Coco Peat** through `Cutting → Rooting → Rooted → Potted`.
- Dedicated water-refresh reminders for glass tubes and one-tap **Graduate to My Plants** that prefills a new Plant Passport from the rooted cutting.

### 4. Mixes & Nutrition
- Build **100%-validated custom soil mix recipes** (with auto-balance helper and animated stacked ratio bars) and assign them across your collection.
- Track liquid/granular fertilizers, NPK ratios, dilution rates, and feeding logs.

### 5. Offline-First Botanical Tools Hub
- **Real-Time Lux Light Meter:** Uses Android's native `Sensor.TYPE_LIGHT` with a 3-second stability average, **Lux Band Guide**, manual slider fallback, and live plant recommendations for that exact spot.
- **90+ Offline Plant Encyclopedia:** Searchable care & toxicity guide with side-by-side species comparison and a **Wishlist** that converts directly into potted plants.
- **Sick Plant Doctor, Health History & AI Botanist / FloraLens Scanner:** Works completely offline via deterministic symptom triage and visual matching, with optional bring-your-own-key (**BYOK**) OpenRouter AI vision/chat (API keys are stored in secure storage and strictly excluded from ZIP backups).

### 6. Six Native Android Home-Screen Widgets
Styled in both **Light Botanical** and **Dark Botanical** (`values` / `values-night`) with live reactive syncing and direct deep-linking:

| Widget | Size | What It Shows | Tap Action |
|---|---|---|---|
| **Due Today** | `4×2` | Pending/overdue badge, next task preview, daily progress | `/today` |
| **Propagation Pulse** | `4×2` | Active cuttings, water-refresh alerts, rooted count | `/propagate` |
| **Spotlight Plant** | `2×2` | Next-due or spotlight plant status & watering countdown | `/plants/:id` |
| **Due Counter** | `2×2` | Minimalist due count / `✓ All Done` crest | `/today` |
| **Quick Tools** | `4×1` | 1-tap bar for **Today**, **Lux**, **Scan**, and **Plants** | Respective route |
| **Daylight & Rhythm** | `4×1` | Sunrise–sunset window, weather, active seasonal rhythm | `/today` |

### 7. Portable Local ZIP Backup & Restore
- Export your entire SQLite database + `leafia_photos/` into a single local ZIP archive, inspect backup metadata before restoring, share with one tap, and restore atomically with zip-slip and corruption guards.

---

## Design Philosophy (*Leafwise Botanical*)

- **Warm, tactile surfaces:** Warm cream paper (`#F7F6F1`) in Light Botanical and deep midnight-moss (`#141816`) with sage hairlines in Dark Botanical — no harsh `#000000` or decorative glassmorphism.
- **Strict domain color discipline:** Forest Green for brand/feeding/thriving, Terracotta Clay for pots/soil/rotation/thirsty cues, and Sky Water-Blue reserved exclusively for watering and progress rings.
- **Accessible by default:** Bundled `Plus Jakarta Sans` with tabular numerals (`FontFeature.tabularFigures()`), `≥48×48dp` touch targets, keyboard/Switch focus rings, RTL mirroring, `2.0×` font-scale safety, and `MediaQuery.disableAnimationsOf` reduced-motion paths.
- Full token & component specification lives in [DESIGN.md](DESIGN.md) and product strategy in [PRODUCT.md](PRODUCT.md).

---

## Tech Stack & Architecture

| Layer | Technology |
|---|---|
| **Framework** | Flutter `3.50` + `material_ui` (Material 3) |
| **Local Database** | Drift (`^2.36.0`) + SQLite (`PRAGMA foreign_keys = ON`, reactive `watch*` DAO streams) |
| **State Management** | Riverpod `3.5` (`Notifier`, `AsyncNotifier`, `StreamProvider`, `Provider`) |
| **Navigation** | GoRouter `18.2` (`StatefulShellRoute.indexedStack` 4-tab shell + modal/detail routes) |
| **Native Android Bridges** | Kotlin `MethodChannel` / `EventChannel` (`Sensor.TYPE_LIGHT` Lux meter, 6 `AppWidgetProvider`s) |
| **Notifications** | `flutter_local_notifications` using strictly `AndroidScheduleMode.inexactAllowWhileIdle` (Play Store compliant, no `USE_EXACT_ALARM`, permission requested only on explicit user interaction) |

```text
lib/
  app/             # router.dart, shell_scaffold.dart, theme.dart (LeafiaPalette)
  core/
    constants/     # app_version.dart
    services/      # adaptive_watering_scheduler, backup_service, home_widget_service,
                   # light_meter_service, notification_service, soil_mix_validator, ...
    widgets/       # hold_to_act_button, tactile_button, plant_mood_avatar,
                   # botanical_empty_medallion, leafia_circle_icon_button, daylight_arc_widget
  data/
    db/            # app_database.dart, enums.dart, tables/, daos/
    providers/     # database_providers.dart, settings_providers.dart, tools_providers.dart
    seed/          # plant_encyclopedia.dart (90+ species), demo_seed.dart
  features/
    today/         # Today Dashboard & batch Log Zone
    plants/        # My Plants grid + tablet master-detail + Add/Edit sheets
    plant_passport/# Plant Passport, Care Cycles, Growth Journal, Ghost Camera
    propagate/     # Propagation Station & cutting graduation
    recipes/       # Soil Mixes & Fertilizers
    explore/       # Offline Encyclopedia, Compare & Wishlist
    tools/         # Light Meter, FloraLens Scanner, Sick Plant Doctor, AI Botanist
    settings/      # Reminders, Weather, Theme/Rhythm, OpenRouter BYOK, ZIP Backup
```

---

## Download & Test on Android (APK)

You can test Leafia on any Android device without building from source:

1. Open the [**GitHub Releases**](https://github.com/Dr-Lepic/Leafia/releases) page and expand the latest release's **Assets** section.
2. Download the `leafia-v*-release.apk` file onto your Android phone or tablet (automatically built via GitHub Actions on each release).
3. Open the downloaded `.apk` file. If prompted by Android, enable **Install unknown apps** for your browser or file manager, then tap **Install**.
4. Launch **Leafia** — tap **Load Sample Garden** on the empty Today screen to explore adaptive watering, growth photos, propagation, and tools immediately (no account required).

---

## Build from Source

### Prerequisites
- Flutter SDK `3.50+` (Dart `3.14+`)
- Android Studio / Android SDK (for Android builds & home-screen widgets)
- `libsqlite3-dev` on Linux if running Drift tests headless

### Setup & Run
```bash
git clone https://github.com/Dr-Lepic/Leafia.git
cd Leafia
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run
```

### Static Analysis & Tests
```bash
flutter analyze
flutter test
```

---

## Contributing

Leafia is a personal project and is not accepting external contributions at this time. See [CONTRIBUTING.md](CONTRIBUTING.md) for details.

## License

Licensed under the [Apache License, Version 2.0](LICENSE). Copyright 2027 Dr-Lepic(Mohammod Mahbub).
