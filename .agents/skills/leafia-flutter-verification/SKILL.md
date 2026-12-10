---
name: leafia-flutter-verification
description: >-
  Use this skill before committing or declaring any Leafia milestone complete to
  verify codegen, static analysis, tests, and git cleanliness.
---

# Leafia Verification Checklist

Run these commands from the repository root before committing or finishing a milestone:

1. **Regenerate Drift codegen (when DB/DAOs changed):**
   ```zsh
   dart run build_runner build --delete-conflicting-outputs
   ```
2. **Static analysis (must report zero issues):**
   ```zsh
   flutter analyze
   ```
3. **Run unit & widget test suite (all tests must pass):**
   ```zsh
   flutter test
   ```
4. **Verify `Stitch UI/` is ignored and never tracked in git:**
   ```zsh
   git status
   git ls-files "Stitch UI"
   ```
   `git ls-files "Stitch UI"` must produce empty output, and `Stitch UI/` must not appear in `git status`.
