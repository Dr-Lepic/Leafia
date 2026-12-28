# Leafia

[![License](https://img.shields.io/badge/License-Apache_2.0-2D5A43.svg)](LICENSE)
[![Flutter](https://img.shields.io/badge/Flutter-3.50-3B9ED8.svg)](https://flutter.dev)
[![Offline-First](https://img.shields.io/badge/Storage-100%25_Local_SQLite-C86D51.svg)](lib/data/db/app_database.dart)

**Leafia** is an offline-first Android Flutter tracker for potted indoor and veranda houseplants, crafted with the **Leafwise Botanical** design system (Light & Dark Botanical themes). Zero login screens, zero cloud backend, and 100% local SQLite persistence.

## Key Features

- **Today Dashboard:** Press-and-hold liquid-fill watering (`~850ms` tactile interaction), **Still Damp** adaptive `+2d` snoozing (learns longer intervals after 2 damp cycles), batch **Log Zone**, optional seasonal watering rhythms (`Summer`, `Spring–Fall`, `Monsoon–Winter`), one-tap **Undo**, and a floating daylight arc.
- **My Plants & Plant Passport:** Responsive grid on phones/portrait tablets and a two-pane **master-detail** split view on expanded tablets (`≥880dp`), microclimate space filters, potted specs strip, care cycles, growth journal with ghost-overlay camera & before/after comparison scrubber, care history timeline, and pet/human toxicity breakdown.
- **Propagation Station:** Track water tubes, sphagnum moss, perlite, and coco peat cuttings through `Cutting → Rooting → Rooted → Potted`, with water-refresh reminders and one-tap graduation into My Plants.
- **Mixes & Nutrition:** 100%-validated custom soil mix recipes with animated ratio bars, fertilizer inventory, and feeding logs.
- **Botanical Tools (Offline-First):**
  - **Light Meter:** Native Android `Sensor.TYPE_LIGHT` live Lux dial with 3s stability average, Lux Band Guide, manual slider fallback, and plant recommendations.
  - **90+ Offline Plant Encyclopedia & Side-by-Side Compare**
  - **Sick Plant Doctor, Health History & AI Botanist / FloraLens Scanner:** Works offline with local symptom & visual matchers, plus optional user-supplied OpenRouter API key.
- **6 Native Android Home-Screen Widgets (Light & Dark Botanical):**
  - **Due Today (`4×2`)** · **Propagation Pulse (`4×2`)** · **Spotlight Plant (`2×2`)** · **Due Counter (`2×2`)** · **Quick Tools (`4×1`)** · **Daylight & Rhythm (`4×1`)**
- **Local ZIP Backup & Restore:** Full SQLite + photo export, inspection preview, one-tap system share, and atomic restore.

## Architecture

- **Database:** Drift + SQLite (`PRAGMA foreign_keys = ON`) with reactive `watch*` DAO streams
- **State Management:** Riverpod 3 (`Notifier`, `AsyncNotifier`, `StreamProvider`, `Provider`)
- **Navigation:** GoRouter 18 (`StatefulShellRoute.indexedStack` 4-tab shell + top-level detail/tool routes)
- **Design System:** `LeafiaPalette` (`ThemeExtension`), bundled `Plus Jakarta Sans` with tabular numerals, `≥48×48dp` touch targets, keyboard focus rings, RTL support, and `disableAnimations` fallbacks (documented in [DESIGN.md](DESIGN.md))
- **Play Store Ready:** Strictly inexact local reminders (`AndroidScheduleMode.inexactAllowWhileIdle`), on-interaction notification permissions, and Android 14+ predictive back support

## Getting Started

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run
```

## Verification

```bash
flutter analyze
flutter test
```

## License

Licensed under the [Apache License, Version 2.0](LICENSE). Copyright 2027 Dr-Lepic(Mohammod Mahbub).
