# Leafia — Phase 2 Specification (`v0.2.0-beta`): Full-Fledged FloraLens Feature Parity

**Goal:** Evolve Leafia from the `v0.1.0-beta.1` MVP into a full-fledged personal daily-driver houseplant companion with near-complete **FloraLens** (`com.floralens.app`) feature parity—while preserving Leafia's core advantages: **100% offline-first architecture, zero login screens, zero subscriptions, and full local data ownership**.

> **Play Store Publishing Deferred to Phase 3 (`v1.0.0`):** Release signing, AAB builds, store listing assets, and privacy policy hosting are deferred until Phase 2 is built and battle-tested in daily personal use. Every PR merged to `main` during Phase 2 continues building sideloadable release APKs automatically via `.github/workflows/ci_cd.yml`.

---

## 1. Engineering Guardrails (Must Follow Across All Phase 2 Milestones)
- Follow `AGENTS.md` and `PROJECT_SPEC.md` strictly.
- **Flutter 3.50.1:** Always import `package:material_ui/material_ui.dart` (never `package:flutter/material.dart`).
- **Riverpod:** Use `Notifier`, `AsyncNotifier`, `StreamProvider`, and `Provider` (never legacy `StateProvider`).
- **Design System (`lib/app/theme.dart`):** Use `LeafiaColors`, `LeafiaTypography` (`.tabular(...)` on numbers/dates/Lux/percentages), `LeafiaSpacing`, `LeafiaRadii`, `LeafiaShadows`, `LeafiaMotion`. Never hardcode ad-hoc hex colors in feature widgets.
- **Accessibility & Motion:** Honor `MediaQuery.disableAnimationsOf(context)`, maintain >= 48dp touch targets, and guard destructive deletes/overwrites with confirmation dialogs.
- **Drift Testing Rule:** In `testWidgets`, construct `AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true))`, unmount `ProviderScope` before closing `db` in `finally`, and commit implementation and tests separately.
- **Never commit `Stitch UI/`:** `git ls-files "Stitch UI"` must remain empty.
- **Milestone Discipline:** Implement milestones strictly in order (`M6 -> M7 -> M8 -> M9 -> M10`). Never advance until `flutter analyze` (0 issues) and full `flutter test` pass cleanly.

---

## 2. FloraLens vs. Leafia Feature Map

| FloraLens Feature | Leafia `v0.1.0-beta.1` Status | Phase 2 (`v0.2.0-beta`) Plan |
| :--- | :--- | :--- |
| Room-by-Room Organization | **Done** (Spaces + microclimates + batch `Log Zone`) | Link Spaces directly to Light Meter Lux readings |
| Smart Watering & Care Reminders | **Done** (Adaptive `"Still Damp"` + inexact reminders) | Add **Seasonal Rhythm** multiplier + auto-sync reminders + tap-to-open `/today` |
| Growth Photo Timeline | **Done** (+ Ghost-Overlay camera & before/after slider) | Add full **Care History Timeline** alongside growth photos in Plant Passport |
| Propagation & Soil/Fertilizer Lab | **Done** *(Leafia advantage)* | Link Encyclopedia recommended soil mixes & propagation guides |
| **Smart Plant Identification (Photo → Species)** | Missing | **Add (M8):** Hybrid **OpenRouter BYOK (`openrouter/free` or custom `:free` vision slug)** + offline encyclopedia matcher → 1-tap Add to My Plants or Wishlist |
| **Sick Plant Doctor (Disease & Pest Diagnosis)** | Missing | **Add (M9):** Offline symptom decision tree (~25 indoor ailments) + optional **OpenRouter Vision** leaf-photo diagnosis + treatment checklist |
| **Health History Tracker** | Missing | **Add (M9):** New `health_diagnoses` Drift table attached to Plant Passport (`active` → `monitoring` → `recovered`) + 1-tap Quarantine / Treatment schedule |
| **Detailed Toxicity Checker (Cats / Dogs / Humans)** | Basic boolean `petSafe` only | **Add (M6):** Granular Cats/Dogs/Humans toxicity levels, toxin compounds, symptoms & safety tips |
| **Light Meter / Window Spot Evaluator** | Missing | **Add (M7):** Real Android ambient Lux sensor dial → auto-classifies into Leafia's 4 `LightLevel` tiers + "What Thrives Here?" matcher |
| **Plant Encyclopedia & Side-by-Side Compare** | 40 basic starter templates | **Add (M6):** Expand to 80+ detailed indoor/veranda species (taxonomy, temp/humidity, soil pH, Lux, difficulty, growth rate, toxicity) + 2-plant Compare view |
| **Wishlist & Recommendations** | Missing | **Add (M6):** New `wishlist_items` Drift table + "Fits My Space" recommendations + 1-tap "Adopted → My Plants" |
| **AI Botanist Q&A ("Dr. Flora")** | Missing | **Add (M9):** Optional **OpenRouter BYOK** chat pre-loaded with the plant's Passport specs, soil mix, and recent watering history |
| **Dark Mode** | Light theme only | **Add (M10):** *Dark Botanical* theme (`System` / `Light` / `Dark`) |
| **Multi-device Cloud Sync / Subscriptions** | Intentionally omitted | Keep 100% local + add **1-tap Share Backup (`.zip`)** (`share_plus`) |

---

## 3. Architecture Strategy: Offline-First + Optional OpenRouter BYOK

1. **100% Offline Core:**
   - 80+ Plant Encyclopedia, Side-by-Side Compare, Granular Toxicity Checker, Wishlist, Real Ambient Lux Light Meter, Offline Symptom Doctor (~25 common indoor houseplant diseases/pests), Health History, Care History, Seasonal Rhythm, and Dark Botanical Theme work with **zero internet and zero API keys**.
2. **Optional BYOK AI via OpenRouter (`openrouter/free` + Custom `:free` Slugs):**
   - Lightweight OpenAI-compatible client (`OpenRouterService` over existing `package:http`) calling `https://openrouter.ai/api/v1/chat/completions` with base64-encoded compressed JPEGs (`data:image/jpeg;base64,...`).
   - **Default Model Slug:** `openrouter/free` — OpenRouter's free auto-router dynamically detects image attachments and routes to an available free vision model, preventing breakage when individual `:free` endpoints rotate.
   - **Custom Slug + Live Free-Model Picker in Settings:** Users can enter any `:free` vision slug (e.g., `nvidia/nemotron-3.5-super-vl:free`) or refresh a live filtered list of currently active free vision models from `GET https://openrouter.ai/api/v1/models` (`pricing.prompt == "0"` + `image` input modality). Requests automatically pass `models: [customSlug, 'openrouter/free']` + `route: 'fallback'` so rate limits (`429`) fail over cleanly.
   - **Security & Privacy:** The OpenRouter API key is stored locally in `flutter_secure_storage` (never in SQLite and **strictly excluded** from exported `.zip` backups), with a 1-tap **"Test Connection"** button in Settings.
   - If offline, unconfigured, or rate-limited, every AI screen degrades cleanly to the built-in offline encyclopedia & symptom engine.
3. **Clean Navigation (Zero Bottom-Bar Bloat):**
   - Keep the 4 persistent bottom tabs (`Today`, `My Plants`, `Propagate`, `Recipes`).
   - Add a **Botanical Tools / Lens Hub** (`/tools`) launched from the Today `+` quick sheet and a prominent Lens/Tools icon on `My Plants` giving 1-tap access to **Identify Plant**, **Sick Plant Doctor**, **Light Meter**, **Encyclopedia**, and **Wishlist**.

---

## 4. Phase 2 Milestones (`v0.2.0-beta`)

### Milestone 6 — Drift Schema v2, 80+ Plant Encyclopedia, Toxicity Checker & Wishlist
- **Database Migration (`schemaVersion: 1 → 2`):**
  - Add `wishlist_items` table (`id`, `speciesKey`, `commonName`, `speciesName`, `targetSpaceId`, `notes`, `photoPath`, `priority`, `createdAt`).
  - Add `health_diagnoses` table (`id`, `plantId`, `photoPath`, `symptomSummary`, `diagnosisTitle`, `causeCategory`, `severity`, `treatmentPlan`, `status` [`active`, `monitoring`, `recovered`], `diagnosedAt`, `resolvedAt`).
  - Add `measuredLux` (nullable `int`) column on `spaces`.
  - Add **Migration Safety Test** verifying v1 databases and v1 `.zip` backups upgrade seamlessly to v2 with zero data loss.
- **Expanded 80+ Houseplant Encyclopedia (`lib/data/seed/plant_encyclopedia.dart`):**
  - Enrich every plant with taxonomy (`family`, `genus`), `origin`, `difficulty`, `growthRate`, `tempRangeC`, `humidityRangePercent`, `soilPhRange`, `luxRange`, `recommendedSoilMixType`, `propagationMethods`, and granular **Toxicity Profile** (`cats`, `dogs`, `humans`: `safe` / `mildIrritant` / `toxic`, `toxinCompound`, `symptoms`, `safetyTip`).
- **UI Screens:**
  - **Encyclopedia Browser (`/explore`):** Search + filter by Light Level, Pet-Safe, Difficulty, or **"Fits My Space"**.
  - **Species Detail View:** Full FloraLens-style care profile + Toxicity breakdown + `"Add to My Plants"` + `"Save to Wishlist"`.
  - **Side-by-Side Compare View:** Compare any 2 species across light, water, humidity, temperature, difficulty, and pet safety.
  - **Wishlist Section (inside `My Plants`):** Manage desired plants with target Space and 1-tap **"Adopted! Move to My Plants"** (launches pre-filled `AddEditPlantSheet`).
  - **Toxicity Card in Plant Passport:** Upgrade pet-safety badge to a tappable Cats / Dogs / Humans safety breakdown.

### Milestone 7 — Real-Time Lux Light Meter & Window Spot Evaluator
- **Sensor Service (`lib/core/services/light_meter_service.dart`):**
  - Uses Android ambient light sensor with an injectable stream interface for deterministic tests, plus manual Lux slider fallback on devices/simulators without a sensor.
  - Converts Lux ↔ Foot-Candles (`1 fc ≈ 10.764 lux`) and classifies readings into Leafia's 4 `LightLevel` bands:
    - `< 500 lux` → **Low Light**
    - `500 – 2,500 lux` → **Medium Indirect**
    - `2,500 – 10,000 lux` → **Bright Indirect**
    - `> 10,000 lux` → **Partial Direct**
- **Light Meter Screen (`/tools/light-meter`):**
  - Animated `CustomPainter` botanical solar-lux dial (honoring `disableAnimations`, tabular Lux & FC numbers) + 3-second stability averaging hold.
  - **"Save Reading to Space"** button (updates `spaces.measuredLux` and optionally `lightLevel`).
  - **"Best Plants for This Spot"** live list matching your collection and the 80+ Encyclopedia.

### Milestone 8 — Smart Plant Identification (`FloraLens` Camera Scanner via OpenRouter)
- **OpenRouter Client & Settings (`lib/core/services/openrouter_service.dart`):**
  - OpenAI-compatible `/api/v1/chat/completions` client with compressed base64 JPEG image input (`image_url` data URI), `models: [selectedSlug, 'openrouter/free']` + `route: 'fallback'`, `HTTP-Referer` / `X-Title: Leafia` headers, clean `401`/`429`/timeout error handling, and live free-vision model discovery (`GET /api/v1/models`).
  - **Settings → AI & Scanner (OpenRouter):** Secure API key field (`flutter_secure_storage`, excluded from ZIP backups), editable model slug defaulting to `openrouter/free`, live `"Browse Free Vision Models"` picker, and `"Test Connection"` button.
- **Hybrid Identification Service (`lib/core/services/plant_identification_service.dart`):**
  - Structured JSON response via OpenRouter returning top-3 candidates with common name, scientific name, family, origin, confidence %, full care profile, and Cats/Dogs/Humans toxicity (enriched against the local 80+ Encyclopedia).
  - **Offline / No-Key Fallback:** Guided visual attribute filter (leaf shape, variegation, growth habit, trailing vs. upright) + search against the 80+ Encyclopedia.
- **Plant Scanner Screen (`/tools/identify`):**
  - Camera capture or gallery pick, botanical scanning animation (honoring `disableAnimations`), confidence-ranked results, toxicity warning banner, and 1-tap **"Add to My Plants"** (pre-filled `AddEditPlantSheet` with snapped photo + care defaults) or **"Save to Wishlist"**.

### Milestone 9 — Sick Plant Doctor, Health History & Context-Aware AI Botanist
- **Hybrid Diagnostic Engine (`lib/core/services/plant_doctor_service.dart`):**
  - **Built-in Offline Diagnostic Library (~25 indoor houseplant issues):** Overwatering / root rot, underwatering, spider mites, fungus gnats, mealybugs, thrips, scale, powdery mildew, bacterial/fungal leaf spot, low humidity brown tips, sunburn, etiolation, cold draft shock, rootbound stress, fertilizer burn, chlorosis, edema, repot shock, etc.
  - **Guided Symptom Checker (100% Offline):** Pick affected part (Leaves, Stems, Soil/Roots, Pests Visible) + symptoms → ranked likely causes with step-by-step treatment checklist & prevention advice.
  - **AI Visual Leaf Diagnosis (Optional OpenRouter Vision):** Sends compressed leaf close-up + the selected plant's real Drift context (species, pot material/size, soil mix, recent watering/Still Damp history, Space light level) through `OpenRouterService`.
- **Health History in Plant Passport:**
  - Dedicated **Health & Diagnostics** card in `PlantPassportScreen` listing past & active diagnoses, recovery status toggle (`Active` → `Monitoring` → `Recovered`), and 1-tap **"Start Treatment Schedule"** / **"Quarantine Plant"** actions.
- **Context-Aware AI Botanist Chat (`/tools/botanist` & Plant Passport button):**
  - Optional OpenRouter Q&A chat scoped to a specific plant (injects its Passport + recent logs) or general indoor gardening questions, with offline fallback tips when disconnected or rate-limited.

### Milestone 10 — Daily-Driver Polish, Seasonal Rhythm, Dark Theme & Brand Identity (`v0.2.0-beta.1`)
- **Care History Timeline in Plant Passport:** Filterable chronological feed of all `care_logs` per plant.
- **Seasonal Care Rhythm:** Optional Summer / Spring-Fall / Monsoon-Winter cadence setting in Settings (adjusts adaptive watering suggestions cleanly).
- **One-Tap Backup Sharing (`share_plus`):** Share any exported `.zip` backup directly from Settings via Android Share Sheet.
- **Smart Notification Auto-Sync & Polish:**
  - Auto-resync scheduled daily reminder counts when tasks change.
  - Tap notification → deep-link directly to `/today`.
  - Add monochrome Android status-bar icon (`drawable/ic_stat_leafia`).
- **Dark Botanical Theme (`LeafiaTheme.dark()`):** Deep charcoal-moss surfaces + warm cream text + accessible forest/terracotta/water accents (`System` / `Light` / `Dark` toggle in Settings).
- **Custom Leafia App Icon & Splash Screen:** Botanical adaptive icon + Android 12+ native splash screen.
- **Release Bump:** Update `pubspec.yaml` & `lib/core/constants/app_version.dart` to `0.2.0-beta.1+<nextBuild>` once Phase 2 milestones land.
