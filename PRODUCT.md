# Product

<!-- impeccable:product-schema 1 -->

## Platform

adaptive

## Users

- **Primary users:** Daily indoor and veranda potted houseplant keepers tending container plants (e.g., Monstera, Peace Lily, Calathea, Pothos, Spider Plant, ZZ Plant, Jade) across home microclimates (shaded verandas, windowsills, AC rooms, desks).
- **Primary job:** Complete daily care routines one-handed without overwatering—logging watering, feeding, rotation, misting, leaf wipes, repotting, and treatments—while tracking each potted plant's soil mix, pot specs, growth photos, and propagation cuttings.
- **Explicit non-scope:** Outdoor trees, lawns, and agricultural/farm crops are out of scope; Leafia is strictly for potted container houseplants.

## Product Purpose

Leafia starts as a rock-solid personal daily driver for indoor/veranda plant care and is structured for clean public release on Google Play (and iOS App Store as an adaptive app) without architectural rewrites. Success means a keeper can clear a morning watering queue in under a minute one-handed, adapt watering intervals when soil is still damp, graduate rooted cuttings into their collection, and keep every photo and record intact across device changes.

## Positioning

- **Adaptive "Still Damp" watering + seasonal cadence:** Instead of rigid calendar reminders that cause root rot, deferring a plant with *Still Damp* delays watering by 2 days, tracks snooze streaks, suggests extending the interval when soil stays wet repeatedly, and scales next due dates by local Seasonal Care Rhythm (`Summer`, `Spring–Fall`, `Monsoon–Winter`).
- **True offline-first, zero-account daily driver:** 100% local SQLite (Drift) persistence, bundled fonts, offline 90+ species encyclopedia with Cats/Dogs/Humans toxicity breakdowns, offline Lux light meter, offline symptom triage, and local ZIP backup/restore (SQLite + photos) with no forced login or cloud lock-in.
- **Potted-container depth:** First-class modeling of pot material, pot size, drainage, watering method, 100%-validated custom soil mix recipes, fertilizer NPK/dilution logs, Ghost-Overlay aligned growth photography, and a 4-stage propagation pipeline.

## Operating Context

- **Physical environment:** Used one-handed on a phone while standing on a veranda or walking between rooms holding a watering can—often in bright daylight or dim evening light, and frequently without reliable internet.
- **Daily rituals:** Morning and optional evening digest check-ins, space-by-space batch logging (`Log Zone`), checking soil moisture (`Still Damp`), refreshing propagation water tubes, and monthly Ghost-Overlay growth photo alignment.
- **Optional connected tools:** Open-Meteo weather & astronomical daylight context (with offline astronomical/default fallback) and bring-your-own-key (BYOK) OpenRouter Vision/Doctor/Botanist Q&A (with deterministic offline fallbacks and strict API-key exclusion from ZIP backups).

## Capabilities and Constraints

- **Confirmed core surfaces:** 4-tab shell (`Today`, `My Plants`, `Propagate`, `Recipes`) plus `Plant Passport` (`/plants/:id`), `Ghost-Overlay Camera`, `Botanical Tools Hub` (`/tools` — FloraLens Identify, Sick Plant Doctor, AI Botanist Q&A, Lux Light Meter), `Plant Encyclopedia` (`/explore` + side-by-side compare + Wishlist), and `Settings & Backup` (`/settings`).
- **Store & OS compliance constraints:**
  - Android reminders must strictly use `AndroidScheduleMode.inexactAllowWhileIdle` (never request `USE_EXACT_ALARM`), survive reboots via boot receivers, and request Android 13+ `POST_NOTIFICATIONS` only upon explicit user interaction.
  - Adaptive Android & iOS platform conventions (Material 3 / Android predictive back + safe areas / HIG touch, gesture, and appearance respect).
  - Never track or commit local reference exports under `Stitch UI/`.
- **Terminology:** `Spaces` (microclimate rooms/verandas), `Still Damp` (2-day adaptive moisture snooze), `Log Zone` (single-transaction batch space completion), `Plant Passport` (per-plant dossier), `Propagation Station` (`Cutting -> Rooting -> Rooted -> Potted`), `Mixes & Nutrition` (100%-validated soil recipes & fertilizers), `Seasonal Care Rhythm`.
- **Explicitly undecided future options:** Optional cloud sync and managed AI subscriptions may be explored in a later phase, but must never compromise the 100% offline-first, zero-account core experience.

## Brand Commitments

- **Product name:** Leafia (design system: *Leafwise Botanical*).
- **Voice:** Warm, encouraging, practical, and calm—never preachy, clinical, or jargon-heavy. Title Case for plant names, spaces, and primary actions (`Hold to Water`, `Still Damp`, `Log Zone`); Sentence case for helper copy; crisp tabular numerals for counts, dates, temperatures, Lux readings, and pot sizes.
- **Bundled local assets:** `Plus Jakarta Sans` font family (`assets/fonts/`), offline 90+ species encyclopedia & starter library (`lib/data/seed/`), Android adaptive launcher and monochrome status-bar icons (`ic_stat_leafia`).

## Evidence on Hand

- `PROJECT_SPEC.md` — Authoritative feature, schema, and milestone specification.
- `lib/data/seed/plant_encyclopedia.dart` & `lib/data/seed/starter_plants_library.dart` — Bundled 90+ species care & toxicity catalog and starter presets.
- `lib/data/seed/demo_seed.dart` — Sample indoor & veranda conservatory dataset for first-run exploration.
- `test/` — 225 automated unit and widget tests covering scheduling, soil mix validation, dark mode, accessibility, backups, and UI flows.
- **Absences not to fabricate:** No live user testimonials, App Store / Play Store reviews, external clinical/veterinary endorsements, or user telemetry benchmarks exist yet.

## Product Principles

1. **One-handed speed over ceremony:** Clearing a care queue, snoozing a damp pot, or logging a zone must take a single thumb gesture with instant, reversible Undo.
2. **Offline is the default, not a degraded fallback:** Every core care workflow, encyclopedia lookup, light check, and backup must work reliably with airplane mode on.
3. **Soil reality beats rigid timers:** Adaptive *Still Damp* learning and Seasonal Care Rhythm honor actual moisture and microclimate conditions over blind calendar nagging.
4. **Private by architecture:** Plants, care history, and photos live locally on device, with portable ZIP backups that never leak user API keys.
5. **Respectful platform citizenship:** Request OS permissions only on explicit user intent, honor reduced motion and font scaling, and adapt cleanly across Android, iOS, and tablet widths.

## Accessibility & Inclusion

- Minimum `48×48dp` Android / `44×44pt` iOS touch targets across interactive controls.
- Full TalkBack / VoiceOver semantics and keyboard/Switch Access activation (`FocusableActionDetector` + visible focus rings) on all primary controls, including press-and-hold alternatives.
- Honor `MediaQuery.disableAnimationsOf` (OS Reduce Motion / Remove animations) with instant completion or zero-duration transitions.
- Support up to `2.0×` system font scaling without clipping or RenderFlex overflow, and WCAG AA (≥4.5:1 body, ≥3:1 large text) contrast in both Light and Dark Botanical themes.
