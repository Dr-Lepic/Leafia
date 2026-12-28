---
name: "Leafia — Leafwise Botanical"
description: "Warm sunlit-paper and midnight-moss botanical design system for an offline-first adaptive houseplant care tracker."
colors:
  forest-green: "#2D5A43"
  on-forest-green: "#FFFFFF"
  forest-green-lip: "#1D3C2C"
  sage-tint: "#EBF3EB"
  on-sage-tint: "#224F39"
  sage-border: "#C0C9C1"
  terracotta-clay: "#C86D51"
  on-terracotta-clay: "#3A0A00"
  terracotta-deep: "#A64B31"
  on-terracotta-deep: "#FFFFFF"
  terracotta-lip: "#7D341E"
  terracotta-tint: "#FFEDE8"
  on-terracotta-tint: "#793019"
  water-blue: "#3B9ED8"
  on-water-blue: "#001E2F"
  water-blue-deep: "#1E7CB5"
  on-water-blue-deep: "#FFFFFF"
  water-blue-lip: "#155882"
  water-tint: "#E5F2FF"
  on-water-tint: "#004C6E"
  sun-amber: "#E09624"
  success-leaf: "#3A674F"
  on-success-leaf: "#FFFFFF"
  cream-canvas: "#F7F6F1"
  on-cream-canvas: "#1B1C19"
  surface-card: "#FFFFFF"
  on-surface-card: "#1B1C19"
  surface-subtle: "#F2F1EC"
  on-surface-subtle: "#414943"
  text-muted: "#58605A"
  outline-subtle: "#E3E3DE"
  dark-canvas: "#141816"
  dark-on-canvas: "#F2F1EC"
  dark-surface-card: "#1C221F"
  dark-on-surface-card: "#F2F1EC"
  dark-surface-subtle: "#252D29"
  dark-on-surface-subtle: "#D5DDD8"
  dark-text-muted: "#A8B3AC"
  dark-outline-subtle: "#313B35"
  dark-sage-border: "#3E4D45"
  dark-forest-green: "#68B48B"
  dark-on-forest-green: "#0A2418"
  dark-forest-green-lip: "#458262"
  dark-sage-tint: "#213B2E"
  dark-on-sage-tint: "#D5EFE0"
  dark-terracotta-clay: "#E08A6E"
  dark-on-terracotta-clay: "#331108"
  dark-terracotta-lip: "#B0634A"
  dark-terracotta-tint: "#45261D"
  dark-on-terracotta-tint: "#FAD8CC"
  dark-water-blue: "#62B8EA"
  dark-on-water-blue: "#062030"
  dark-water-blue-lip: "#3E8BB8"
  dark-water-tint: "#19364A"
  dark-on-water-tint: "#D0ECFC"
  dark-sun-amber: "#F0AC42"
typography:
  headline-lg:
    fontFamily: "Plus Jakarta Sans"
    fontSize: "34px"
    fontWeight: 800
    lineHeight: 1.176
    letterSpacing: "-0.5px"
  headline-lg-mobile:
    fontFamily: "Plus Jakarta Sans"
    fontSize: "26px"
    fontWeight: 800
    lineHeight: 1.231
    letterSpacing: "-0.4px"
  headline-md:
    fontFamily: "Plus Jakarta Sans"
    fontSize: "20px"
    fontWeight: 700
    lineHeight: 1.3
    letterSpacing: "-0.2px"
  title-md:
    fontFamily: "Plus Jakarta Sans"
    fontSize: "16px"
    fontWeight: 700
    lineHeight: 1.375
    letterSpacing: "-0.1px"
  body-md:
    fontFamily: "Plus Jakarta Sans"
    fontSize: "14px"
    fontWeight: 500
    lineHeight: 1.429
    letterSpacing: "0px"
  body-sm:
    fontFamily: "Plus Jakarta Sans"
    fontSize: "12px"
    fontWeight: 500
    lineHeight: 1.333
    letterSpacing: "0px"
  label-lg:
    fontFamily: "Plus Jakarta Sans"
    fontSize: "14px"
    fontWeight: 700
    lineHeight: 1.286
    letterSpacing: "0.1px"
  label-sm:
    fontFamily: "Plus Jakarta Sans"
    fontSize: "12px"
    fontWeight: 600
    lineHeight: 1.333
    letterSpacing: "0.1px"
  species-italic:
    fontFamily: "Plus Jakarta Sans"
    fontSize: "14px"
    fontWeight: 500
    fontStyle: "italic"
    lineHeight: 1.429
    letterSpacing: "0.1px"
rounded:
  sm: "8px"
  base: "12px"
  md: "16px"
  lg: "20px"
  xl: "24px"
  full: "9999px"
spacing:
  gutter-xs: "4px"
  gutter-sm: "8px"
  gutter-md: "12px"
  gutter-lg: "16px"
  gutter-xl: "20px"
  section: "24px"
  page-margin: "16px"
  max-content-width: "760px"
  max-empty-prose-width: "380px"
components:
  button-primary:
    backgroundColor: "{colors.forest-green}"
    textColor: "{colors.on-forest-green}"
    typography: "label-lg"
    rounded: "{rounded.full}"
    padding: "12px 16px"
    height: "48px"
  button-water:
    backgroundColor: "{colors.water-blue-deep}"
    textColor: "{colors.on-water-blue-deep}"
    typography: "label-lg"
    rounded: "{rounded.full}"
    padding: "12px 16px"
    height: "48px"
  button-terracotta:
    backgroundColor: "{colors.terracotta-deep}"
    textColor: "{colors.on-terracotta-deep}"
    typography: "label-lg"
    rounded: "{rounded.full}"
    padding: "12px 16px"
    height: "48px"
  button-subtle:
    backgroundColor: "{colors.surface-subtle}"
    textColor: "{colors.on-surface-subtle}"
    typography: "label-lg"
    rounded: "{rounded.full}"
    padding: "12px 16px"
    height: "48px"
  chip-filter:
    backgroundColor: "{colors.surface-card}"
    textColor: "{colors.on-surface-subtle}"
    typography: "label-lg"
    rounded: "{rounded.full}"
    padding: "8px 16px"
    height: "48px"
  chip-filter-active:
    backgroundColor: "{colors.forest-green}"
    textColor: "{colors.on-forest-green}"
    typography: "label-lg"
    rounded: "{rounded.full}"
    padding: "8px 16px"
    height: "48px"
  card-surface:
    backgroundColor: "{colors.surface-card}"
    textColor: "{colors.on-surface-card}"
    rounded: "{rounded.xl}"
    padding: "16px"
  input-field:
    backgroundColor: "{colors.surface-card}"
    textColor: "{colors.on-surface-card}"
    typography: "body-md"
    rounded: "{rounded.md}"
    padding: "12px 16px"
  nav-floating-bar:
    backgroundColor: "{colors.surface-card}"
    textColor: "{colors.text-muted}"
    rounded: "{rounded.xl}"
    padding: "8px"
---

# Design System: Leafia (Leafwise Botanical)

## Overview

**Creative North Star: "The Sunlit Conservatory Notebook"**

Leafwise Botanical pairs the warmth of a sunlit conservatory notebook in daylight with the calm hush of a midnight-moss greenhouse after dusk. Built for one-handed houseplant care on indoor sills and shaded verandas, every screen favors physical legibility and tactile feedback over sterile white clinical dashboards or frosted glass overlays.

Light Botanical and Dark Botanical are first-class siblings resolved through `LeafiaPalette` (`ThemeExtension<LeafiaPalette>` via `context.leafia` in `lib/app/theme.dart`). In daylight, crisp pure white cards float softly over warm cream paper; at night, stepped deep-moss surfaces separate cleanly through subtle tonal borders rather than murky drop shadows. Color is semantic and restrained—each botanical hue signals a specific plant-care domain so a keeper can scan a watering queue in seconds.

**Key Characteristics:**
- Warm cream paper ground (`#F7F6F1`) in Light Botanical and deep midnight-moss canvas (`#141816`) in Dark Botanical—never harsh `#000000` black or clinical pure-gray chrome.
- Tactile 3px physical button lips (`TactileButton`, `HoldToActButton`) that depress flat on touch with light haptics and spring back on release.
- Strict domain color coding: Forest Green for brand/feeding/thriving, Terracotta Clay for pots/soil/rotation/thirsty alerts, and Sky Water-Blue reserved exclusively for watering and progress rings.
- Friendly geometric `Plus Jakarta Sans` typography with mandatory tabular figures (`FontFeature.tabularFigures()`) on every date, temperature, Lux reading, task counter, and pot measurement.
- Adaptive native ergonomics: `≥48×48dp` touch targets, `NavigationRail` at `≥600dp`, full keyboard/Switch focus rings, and instant reduced-motion fallbacks.

## Colors

An earthy conservatory palette anchored in botanical forest green, kiln-fired terracotta clay, and clear watering-can sky blue, paired with warm paper neutrals in daylight and stepped midnight-moss surfaces at night.

### Primary
- **Botanical Forest Green** (`#2D5A43`, dark `#68B48B`): Brand primary, active navigation and filter pills, fertilizing actions, leaf wipes, and thriving indicators. Pairs with crisp white (`#FFFFFF`) in light mode and deep pine ink (`#0A2418`) in dark mode, grounded by a darker 3D lip (`#1D3C2C`, dark `#458262`).
- **Soft Sage Tint** (`#EBF3EB`, dark `#213B2E`): Batch zone banners (`Log Zone`), active bottom-nav pill fill, pet-safe badges, and seasonal rhythm pills, paired with deep sage ink (`#224F39`, dark `#D5EFE0`) and sage outline (`#C0C9C1`, dark `#3E4D45`).
- **Success Leaf** (`#3A674F`, dark `#68B48B`): Completed-today checkmarks and graduated propagation badges.

### Secondary
- **Terracotta Clay** (`#C86D51`, dark `#E08A6E`): Decorative pot, soil, and thirsty-mood leaf accents. Filled interactive buttons use darkened **Terracotta Deep** (`#A64B31` with `#FFFFFF`, lip `#7D341E`; dark mode uses `#E08A6E` with `#331108`, lip `#B0634A`) for WCAG AA/AAA text contrast.
- **Terracotta Tint** (`#FFEDE8`, dark `#45261D`): Task/pot summary chips, overdue/water-today warnings, toxic-to-pets badges, and error cards, paired with `#793019` (dark `#FAD8CC`).

### Tertiary
- **Sky Water-Blue** (`#3B9ED8`, dark `#62B8EA`): Watering progress ring arc and droplet accents. Filled watering and misting buttons use darkened **Water-Blue Deep** (`#1E7CB5` with `#FFFFFF`, lip `#155882`; dark mode uses `#62B8EA` with `#062030`, lip `#3E8BB8`).
- **Water Tint** (`#E5F2FF`, dark `#19364A`): Watering countdown chips, adaptive "Still Damp" suggestion banners, and water-propagation badges, paired with `#004C6E` (dark `#D0ECFC`).
- **Sun Amber** (`#E09624`, dark `#F0AC42`): Floating daylight arc elapsed path, sun orb, weather icon, and quarantined plant outline accents.

### Neutral
- **Light Botanical Neutrals:** Warm Cream Canvas (`#F7F6F1`) with rich charcoal ink (`#1B1C19`), Pure White Cards (`#FFFFFF`), Subtle Paper Fill (`#F2F1EC` with `#414943` ink) for secondary buttons and segmented tracks, Muted Leaf Gray (`#58605A`) for secondary metadata, and Subtle Outline (`#E3E3DE`).
- **Dark Botanical Neutrals:** Deep Moss Canvas (`#141816`) with warm off-white ink (`#F2F1EC`), Elevated Moss Card (`#1C221F`), Subtle Moss Surface (`#252D29` with `#D5DDD8` ink), Muted Sage Gray (`#A8B3AC`), and Tonal Moss Outline (`#313B35`).

### Named Rules
**The Water-Blue Discipline Rule.** Sky Water-Blue and Water Tint are reserved exclusively for watering, misting, water propagation refreshes, and daily progress rings. Never use blue for generic brand buttons, navigation active states, or informational cards; a keeper glancing at the queue must immediately recognize blue as "grab the watering can."

**The Tonal Dark Layering Rule.** In Dark Botanical mode, never invert light colors or rely on dark drop shadows to lift cards. Resolve every surface through `context.leafia` so stepped moss surfaces (`#141816` → `#1C221F` → `#252D29`) carry `1px` `outlineSubtle` (`#313B35`) borders and zero card drop shadows.

## Typography

**Display / Body / Label Fonts:** `Plus Jakarta Sans` (bundled locally in `assets/fonts/` across weights 400–800 for 100% offline rendering). Base `LeafiaTypography` styles omit hardcoded colors so text automatically inherits theme-appropriate light or dark foregrounds unless explicitly tinted via `context.leafia`.

### Hierarchy
- **Headline Large** (800 ExtraBold, `34px`, line-height `40px`, tracking `-0.5px`): Hero metrics such as the Lux dial readout and wide-screen display moments.
- **Headline Large Mobile** (800 ExtraBold, `26px`, line-height `32px`, tracking `-0.4px`): Top-level screen titles (`Good Morning`, `My Plants`, `Propagation Station`, `Mixes & Nutrition`, and Plant Passport nickname).
- **Headline Medium** (700 Bold, `20px`, line-height `26px`, tracking `-0.2px`): Secondary page headers (`Settings & Backup`, `Botanical Tools`), bottom-sheet titles, and section headings (`Care History`, `Growth Journal`).
- **Title Medium** (700 Bold, `16px`, line-height `22px`, tracking `-0.1px`): Plant nicknames on task and grid cards, card headers, and list row titles.
- **Body Medium** (500 Medium, `14px`, line-height `20px`, tracking `0px`): Primary copy, care notes, guidance banners, and form inputs.
- **Body Small** (500 Medium, `12px`, line-height `16px`, tracking `0px`): Space/light subtitles, timestamps, and helper captions (paired with `textMuted`).
- **Label Large** (700 Bold, `14px`, line-height `18px`, tracking `+0.1px`): Primary CTA button text, filter pills, segmented controls, and accordion titles.
- **Label Small** (600 SemiBold, `12px`, line-height `16px`, tracking `+0.1px`): Compact buttons, badges, status chips, and bottom navigation labels.

All dynamic numbers—task counts (`3 of 5 tasks done`), dates, temperatures, Lux readings, day counters (`Day 11`), ingredient percentages, and pot sizes (`6 in`)—must wrap their style in `LeafiaTypography.tabular(...)` (`FontFeature.tabularFigures()`) to prevent jitter as values animate or update.

## Layout

Leafia is designed mobile-first around a `390dp` one-handed phone frame with `16px` (`pageMargin`) outer gutters, `12px` (`gutterMd`) between peer cards, `16px`–`20px` internal card padding, and `24px` (`section`) spacing between distinct sections.

- **Responsive Breakpoints:**
  - **Compact (`<600dp`):** Single-column scrollable feeds, 2-column `My Plants` grid, and floating rounded bottom navigation bar inside `SafeArea`.
  - **Medium (`600dp–899dp`):** Persistent left `NavigationRail` with `1px` `VerticalDivider` and 3-column `My Plants` grid.
  - **Expanded (`≥900dp`):** `NavigationRail` with 4-column `My Plants` grid.
- **Touch & Scaling Invariants:** Every interactive control guarantees at least a `48×48dp` (Android) / `44×44pt` (iOS) tap hit area, and headers/grid cards dynamically wrap or expand up to `2.0×` system font scaling without `RenderFlex` overflow.

## Elevation & Depth

Light Botanical lifts pure white cards above the warm cream ground with soft, low-opacity warm ambient shadows (`#1B1C19` at 4%–10% opacity) rather than heavy gray elevation. Dark Botanical swaps ambient card shadows for crisp `1px` tonal borders (`#313B35`) on `#1C221F` surfaces, keeping only a deep grounding shadow under floating navigation bars.

**Shadow Vocabulary:**
- **Card (`LeafiaShadows.card`):** `0 6px 20px -4px rgba(27, 28, 25, 0.06), 0 2px 6px -1px rgba(27, 28, 25, 0.04)` — primary content cards in light mode (`none` in dark mode, paired with `1px` `outlineSubtle` border).
- **Pill (`LeafiaShadows.pill`):** `0 4px 12px -2px rgba(27, 28, 25, 0.05)` — header icon circles, progress pill, inactive filter pills, and active segmented toggle thumb in light mode (`none` in dark mode).
- **Floating Nav Bar (`LeafiaShadows.navBar` / `navBarDark`):** `0 8px 24px -4px rgba(27, 28, 25, 0.10)` (light) and `0 8px 24px -4px rgba(0, 0, 0, 0.32)` (dark) — floating bottom navigation dock and sticky action bars.
- **Subtle (`LeafiaShadows.subtle`):** `0 2px 10px -2px rgba(27, 28, 25, 0.04)` — secondary collapsible accordions in light mode.
- **Avatar (`LeafiaShadows.avatar` / `avatarDark`):** `0 1px 4px rgba(27, 28, 25, 0.08)` (light) and `0 1px 4px rgba(0, 0, 0, 0.25)` (dark) — corner `PlantMoodAvatar` badges.

**The No-Glassmorphism Rule.** Never use frosted `BackdropFilter` blur, translucent glass panels, or neon glows as decorative chrome. Surfaces remain solid warm paper or deep moss so outdoor veranda sunlight and dark-room readability never wash out.

## Shapes

Generous, pillowy corners soften every container into an organic botanical silhouette:
- **Small (`8px`):** Compact inline badges, dilution chips, and mini row thumbnails.
- **Base (`12px`):** Standard compact containers and nested panels.
- **Medium (`16px`):** Plant card thumbnails (`64×64dp`), text inputs, snackbars, and countdown bars.
- **Large (`20px`):** Banners (`BatchZoneBanner`), accordions (`CompletedTodayAccordion`), microclimate space cards, and active bottom-nav item pills.
- **Extra-Large (`24px`):** Primary cards (`CareTaskCard`, `PlantGridCard`, `SettingsSectionCard`), bottom-sheet top corners, dialogs, and the floating bottom navigation dock.
- **Full Pill (`9999px`):** All primary/subtle buttons, space and stage filter pills, segmented toggles, and status/task chips.

## Components

### Buttons (`TactileButton` & `HoldToActButton`)
Physical, thumb-friendly pills built for wet-hand veranda taps and deliberate liquid care confirmation.
- **The Tactile Lip Rule.** Primary colored actions carry a solid `3px` darker bottom edge (`lipColor`) that translates `3px` downward on pointer-down (`120ms`, `cubic-bezier(0.2, 0, 0, 1)`) with `HapticFeedback.lightImpact()` and rebounds flat-to-lifted on release.
- **Variants:** Primary (`forestGreen`), Water (`waterBlueDeep`), Terracotta (`terracottaDeep`), and Subtle (`surfaceSubtle` with `1px` `outlineSubtle` border and no 3D lip, used for `Still Damp`, `Snooze`, and `Retry`).
- **`HoldToActButton`:** Press-and-hold (`850ms`) sine-wave liquid fill across the pill interior with quarter-step haptic pulses, morphing to a checkmark + past-tense label (`Watered` / `Fed`) with `HapticFeedback.mediumImpact()`.
- **States:** Disabled at `55%` opacity with lip flattened; keyboard/Switch focus shows a `2px` `onCanvas` outline via `FocusableActionDetector` (`Enter`/`Space` activate immediately, and `disableAnimations` completes hold buttons in one tap).

### Chips & Filter Pills (`SpaceFilterPills`, Status & Task Chips)
Compact scannable selectors and semantic tags.
- **Filter Pills:** Full-pill (`9999px`) inside a `48dp` minimum height hit box; inactive uses `surfaceCard` + `1px` `outlineSubtle` border, active fills `forestGreen` with `onForestGreen` ink.
- **Domain Chips:** Soft tinted pills (`sageTint`, `terracottaTint`, `waterTint`) paired with high-contrast matching ink (`onSageTint`, `onTerracottaTint`, `onWaterTint`) and a `13px–14px` leading icon.

### Cards (`CareTaskCard`, `PlantGridCard`, `SettingsSectionCard`)
Softly elevated botanical paper blocks grouping one plant or one setting domain without visual noise.
- **Anatomy:** `24px` radius (`LeafiaRadii.borderXl`), `16px–20px` padding, `surfaceCard` fill, `cardShadow` in light mode, `1px` `sageBorder` hairline in dark mode.
- **Interaction:** Tappable cards wrap content in `Material` + `InkWell` (never raw `GestureDetector`) with semantic labels and `Hero` photo transitions (`plant-photo-{id}`) into Plant Passport. On expanded viewports (`≥880dp` content width), `MyPlantsScreen` presents a two-pane master-detail split view alongside an embedded `PlantPassportScreen`.

### Inputs (`TextField` / `DropdownButtonFormField`)
Clean, generously padded form fields that resist accidental crowding.
- **Anatomy:** `16px` radius (`borderMd`), `16px` horizontal / `12px` vertical padding, `surfaceCard` fill (light) or `surfaceSubtle` fill (dark), `1px` `outlineSubtle` enabled border, and `1.5px` `forestGreen` focused border.

### Navigation (`LeafiaShellScaffold`)
Calm, predictable 4-tab wayfinding that adapts cleanly from phones to tablets.
- **Compact (`<600dp`):** Floating `surfaceCard` dock (`24px` radius, `1px` `outlineSubtle` border, `navBarShadow`, `8px` inner padding) housing 4 tabs (`Today`, `My Plants`, `Propagate`, `Recipes`), each `≥48×48dp` with an active `sageTint` rounded pill (`20px`) and `forestGreen` icon/label.
- **Wide (`≥600dp`):** Material `NavigationRail` on `surfaceCard` with `sageTint` active indicator and `1px` `outlineSubtle` vertical divider.

### Signature Botanical Components
- **`DaylightArcWidget`:** Floating directly on the canvas (no white pill container) with a dotted `outlineSubtle` horizon arc, animated solid `sunAmber` elapsed arc, glowing sun orb, and tabular compact sunrise/sunset times.
- **`PlantMoodAvatar`:** Circular badge (`24px` card corner or `42px–48px` hero/completion) rendering layered botanical vector art (two-leaf sprout for thriving, drooping leaf + droplet cue for thirsty, nourished leaf + dew accent for fed, shielded alert for quarantined) with a `.riv` hook for Rive art.
- **`BotanicalEmptyMedallion`:** `64px–68px` layered vector medallion with motif-specific painted botanical halos (`conservatory`, `pottedJungle`, `propagation`, `apothecary`) for empty states.
- **`LeafiaCircleIconButton`:** Shared `48×48dp` accessible circular header action button (`40×40dp` pill, focus ring, tooltip, reduced-motion active state).
- **`AnimatedRatioBar`:** Smoothly animated horizontal stacked bar (`100%`-validated soil mix ingredients) over a `surfaceSubtle` rounded track using earthy botanical pigment swatches.

## Do's and Don'ts

### Do:
- **Do** resolve all colors, wave fills (`waterWaveFill`, `feedWaveFill`), card borders, and shadows through `context.leafia` (`LeafiaPalette.of(context)`) so Light Botanical and Dark Botanical stay synchronized across every screen and modal.
- **Do** import the `material_ui` package (not Flutter's deprecated Material library) and apply `LeafiaTypography.tabular(...)` to all counts, dates, temperatures, Lux readings, percentages, and pot sizes.
- **Do** enforce `≥48×48dp` touch targets, `FocusableActionDetector` / `InkWell` focusability, and `MediaQuery.disableAnimationsOf(context)` zero-duration fallbacks on every interactive control and animation.
- **Do** use `PlantPhotoBox` with DPR-scaled `cacheWidth` for every plant, cutting, or growth-journal thumbnail.
- **Do** pair every care action (`Water`, `Log Zone`, `Still Damp`, `Snooze`, ad-hoc care) with a clear confirmation snackbar and one-tap `Undo`.

### Don't:
- **Don't** hardcode raw hex `Color(0x...)` values or light-only `LeafiaColors.*` inside feature widgets (except intentional dark/white photo scrims and fixed soil-mix pigment swatches).
- **Don't** bake fixed colors into `LeafiaTypography` constants—let text inherit theme foregrounds or explicitly tint with `context.leafia`.
- **Don't** use Sky Water-Blue for non-watering actions, navigation highlights, or generic promotional badges.
- **Don't** wrap interactive cards or primary buttons in raw `GestureDetector` without keyboard focus, ripple feedback, and `Semantics`.
- **Don't** put decorative frosted glassmorphism, harsh black outlines, or nested cards inside Leafia surfaces.
