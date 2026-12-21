---
name: pre-release
description: >-
  Pre-release verification and sync workflow for GearSim Forever. Use whenever
  the user wants to prepare, review, finalize, merge, tag, or deploy a new
  version/release of GearSim Forever. Automatically runs safe mechanical checks
  and updates (DB refresh, stat-key audit, zero-taint/modal checks, version &
  doc sync) and pauses for user decisions on weight recalibrations or final
  deployment.
---

# GearSim Forever — Pre-Release Checklist

Run this workflow before merging a release branch into `main` or pushing an annotated `vX.Y.Z` tag. Separate **safe mechanical updates** (auto-apply) from **judgment calls** (report and let the user decide).

---

## Step 1: Check Upstream `wowsims/forever` Releases
Fetch the latest releases from `github.com/wowsims/forever` and compare against the last synced version noted in `CHANGELOG.md` / `README.md`:

```powershell
$releases = Invoke-RestMethod -Uri "https://api.github.com/repos/wowsims/forever/releases?per_page=10" -Headers @{ "User-Agent" = "GearSimForever" }
$releases | ForEach-Object {
    Write-Output ("=== " + $_.tag_name + " (" + $_.published_at + ") ===")
    ($_.body -split "`n" | Where-Object { $_ -match '^\* ' }) -join "`n"
}
```

- **Item / DB / Enchant hotfixes only (Easy Update -> Auto-Apply):**
  Run `python tools/update_all.py` to refresh `GearDB.lua` and `EnchantDB.lua`, then inspect `git diff --stat GearDB.lua EnchantDB.lua`.
- **Class / Spec / Sim-Engine changes (Judgment Call -> Ask User):**
  Summarize *which* classes/specs changed and ask whether to run `python tools/update_all.py --with-sim`. If run, compare the calibrated weights in `tools/cache/siml_specs/calibrated_weights.json` and `tools/cache/json_specs/calibrated_json_weights.json` against `Profiles.lua` and let the user approve which weight changes to apply before editing `Profiles.lua`.

---

## Step 2: Static Code & Zero-Taint Sanity Audit (Auto-Check)
Run a quick static check across the addon Lua files:

1. **Canonical Stat-Key Audit:** Verify every stat key in `Profiles.lua` (both `modes` and `GSF.FUN_PRESETS`), `ProcDB.lua`, `EnchantDB.lua`, and `Tooltip.lua` (`OFFENSE_STATS`, `SURV_STATS`, `SUSTAIN_STATS`) exists in `GSF.STAT_LABELS` (`StatExtractor.lua`).
2. **Movable Top-Level Modals & Windows:** Confirm every movable `UIParent` frame (`GearSimForeverMainFrame`, `GearSimForeverWhatsNewFrame`, `GearSimForeverScaleModal`, `GearSimForeverModal`, etc.) sets both `SetToplevel(true)` and `SetClampedToScreen(true)`.
3. **WoW Forever (`Interface: 16001`) Zero-Taint Rules:**
   - No overwriting Blizzard globals or attaching fields directly to `GameTooltip` / `ItemRefTooltip`.
   - Any interactive overlay over Blizzard frames hides on `PLAYER_REGEN_DISABLED` and `MERCHANT_CLOSED`.
   - Verify `.pkgmeta` `ignore:` still excludes `.github`, `.agent`, `tools`, `assets`, and `CONTRIBUTING.md`.

If a clear bug or dead stat key is found, fix it (or report if it requires a design decision).

---

## Step 3: Version, Docs, Guide & Changelog Sync (Easy Update -> Auto-Apply)
Verify all version numbers, counts, dates, and feature descriptions are consistent across every file:

- `GearSimForever.toc` (`## Version: X.Y.Z`)
- `Core.lua` (`GSF.VERSION = "X.Y.Z"`)
- `CHANGELOG.md` (clean CurseForge formatting: **bold** or plain text for UI labels, stat values, filenames, and slash commands; reserve backticks strictly for actual code/file-structure snippets; accurate release date)
- `UI_WhatsNew.lua` (`GSF.CHANGELOG` top entry MUST match `CHANGELOG.md` — never ship out of sync)
- `README.md` (header version `vX.Y.Z`, `wowsims/forever` synced version, `GearDB` item count, `EnchantDB` count, and any new headline features)
- `UI_Guide.lua` (ensure any new user-facing UI/workflow feature is documented in the in-game Guide tab)

---

## Step 4: Pre-Release Summary & Explicit Deploy Gate (Always Ask User)
Before merging to `main` or pushing any tag:

1. Present a concise summary:
   - Target version (`vX.Y.Z`) & branch (`git status -sb`, `git log main..HEAD --oneline`)
   - Upstream `wowsims/forever` status (synced version & whether recalibration was needed)
   - Static audit results
   - Any open judgment calls
2. **Never push `main` or push a `v*` tag without explicit user confirmation** (pushing `refs/tags/vX.Y.Z` automatically triggers `BigWigsMods/packager` to publish to CurseForge and GitHub Releases).
