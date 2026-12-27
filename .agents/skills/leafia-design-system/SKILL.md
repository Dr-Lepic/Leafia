---
name: leafia-design-system
description: >-
  Use this skill whenever building or reviewing UI components, themes, colors,
  typography, spacing, shadows, or animations for Leafia (Leafwise Botanical
  design system).
---

# Leafwise Botanical Design System

All design tokens live in `lib/app/theme.dart` and originate from `Stitch UI/DESIGN.md` and `Stitch UI/*/code.html`. Never hardcode raw hex colors or ad-hoc text styles inside feature widgets. Import `package:material_ui/material_ui.dart` (not `package:flutter/material.dart`) on Flutter 3.50+.

## Color Tokens (`LeafiaColors`)
- **Primary Botanical Green:** `forestGreen` `#2D5A43`, `onForestGreen` `#FFFFFF`, 3D lip `forestGreenLip` `#1D3C2C`
- **Sage Tints:** `sageTint` `#EBF3EB`, `onSageTint` `#224F39`, `sageBorder` `#C0C9C1`
- **Terracotta Clay (pots/rotate/thirsty):** `terracottaClay` `#C86D51`, `onTerracottaClay` `#3A0A00`, `terracottaDeep` `#A64B31`, `onTerracottaDeep` `#FFFFFF`, 3D lip `terracottaLip` `#7D341E`, `terracottaTint` `#FFEDE8`, `onTerracottaTint` `#793019`
- **Sky Water-Blue (watering only):** `waterBlue` `#3B9ED8`, `onWaterBlue` `#001E2F`, `waterBlueDeep` `#1E7CB5`, `onWaterBlueDeep` `#FFFFFF`, 3D lip `waterBlueLip` `#155882`, `waterTint` `#E5F2FF`, `onWaterTint` `#004C6E`
- **Daylight & Status:** `sunAmber` `#E09624`, `successLeaf` `#3A674F`, `onSuccessLeaf` `#FFFFFF`
- **Surfaces & Neutrals:** `creamCanvas` `#F7F6F1`, `onCreamCanvas` `#1B1C19`, `surfaceCard` `#FFFFFF`, `onSurfaceCard` `#1B1C19`, `surfaceSubtle` `#F2F1EC`, `onSurfaceSubtle` `#414943`, `textMuted` `#58605A`, `outlineSubtle` `#E3E3DE`

## Typography (`LeafiaTypography`)
- Font family: `Plus Jakarta Sans` (bundled offline in `assets/fonts/`).
- Scale:
  - `headlineLg`: 34px / 40px, w800, -0.5
  - `headlineLgMobile`: 26px / 32px, w800, -0.4
  - `headlineMd`: 20px / 26px, w700, -0.2
  - `titleMd`: 16px / 22px, w700, -0.1
  - `bodyMd`: 14px / 20px, w500, 0
  - `bodySm`: 12px / 16px, w500, 0
  - `labelLg`: 14px / 18px, w700, 0.1
  - `labelSm`: 12px / 16px, w600, 0.1
- Use `LeafiaTypography.tabular(style)` for counts, dates, temperatures, day counters, and pot sizes.

## Layout, Radii, Shadows & Motion
- **Spacing (`LeafiaSpacing`):** `gutterXs` 4, `gutterSm` 8, `gutterMd` 12, `gutterLg` 16, `gutterXl` 20, `section` 24, `pageMargin` 16.
- **Radii (`LeafiaRadii`):** `sm` 8, `base` 12, `md` 16, `lg` 20, `xl` 24, `full` 9999.
- **Elevation (`LeafiaShadows`):** Soft warm shadows using `#1B1C19` at 4%–10% opacity; no harsh borders or glassmorphism.
- **Motion (`LeafiaMotion`):** `tapPress` 120ms (`Cubic(0.2, 0, 0, 1)`), `waterFill` 450ms (`Cubic(0.22, 1, 0.36, 1)`), `holdToAct` 850ms, `accordionToggle` 220ms (`Cubic(0.2, 0, 0, 1)`).
- **Bottom Nav Bar:** Floating white rounded-xl card (`24px`) with `1px` `outlineSubtle` border, `navBar` shadow, and 4 tabs (`Today`, `My Plants`, `Propagate`, `Recipes`) using `sageTint` + `forestGreen` for the active item.
