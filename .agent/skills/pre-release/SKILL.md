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

## Step 0: Sync Local Repo With `origin` (Mandatory)
Before checking sims, editing files, or choosing a target version number, always fetch from `origin` and verify your local branch is up to date (prevents working on a stale multi-machine checkout or colliding with existing tags):

```bash
git fetch origin --tags && git status -sb && git log --oneline --decorate -n 5 origin/main
```

If local `main` is behind `origin/main`, pull/fast-forward first before doing any work.

---

## Step 1: Check Upstream `wowsims/forever` Releases, Official Profiles & Run Simulations
1. **Check latest `wowsims/forever` releases** against the last synced version in `CHANGELOG.md` / `README.md`:

```powershell
$releases = Invoke-RestMethod -Uri "https://api.github.com/repos/wowsims/forever/releases?per_page=10" -Headers @{ "User-Agent" = "GearSimForever" }
$releases | ForEach-Object {
    Write-Output ("=== " + $_.tag_name + " (" + $_.published_at + ") ===")
    ($_.body -split "`n" | Where-Object { $_ -match '^\* ' }) -join "`n"
}
```

2. **Audit upstream official profiles & EP files** (`ui/specs/` in `wowsims/forever`):
   - Check for newly added `.siml` builds, `.json` builds/APLs, or official `*ep*.ts` / healer `presets.ts` weight tables so no new official spec or preset is missed.
3. **Refresh DB & `wowsimcli.exe` and run simulations:**
   - **Item / DB / Enchant hotfixes only:** Run `python tools/update_all.py` to refresh `GearDB.lua` and `EnchantDB.lua`, then inspect `git diff --stat GearDB.lua EnchantDB.lua`.
   - **Any Class / Spec / Talent / Sim-Engine / Official Profile change (Mandatory Sim Sweep):**
     - Refresh `wowsimcli.exe` to latest (`python tools/update_all.py --with-sim` or full 28-spec sweep using **180s fully-buffed ST + 45s 3-target AoE**, plus Tank TPS/DTPS and Healer HPS sims).
     - Also check **all sim-backed `GSF.BUILD_PRESETS`** (Shockadin, Survival Weave, 2H Fury, Frostfire Bolt, SM/Ruin, etc.) and official upstream `*ep*.ts` files (Feral Cat/Bear, Priest Healer).
     - Run a **full programmatic numerical diff** across **every single spec and preset** (never skip any spec or gloss over smaller deltas), present **every** discrepancy to the user, and apply all approved updates to `Profiles.lua` before deploying.

---

## Step 2: Static Code & Zero-Taint Sanity Audit (Auto-Check)
Run a quick static check across the addon Lua files:

1. **Canonical Stat-Key Audit:** Verify every stat key in `Profiles.lua` (both `modes` and `GSF.BUILD_PRESETS`), `ProcDB.lua`, `EnchantDB.lua`, and `Tooltip.lua` (`OFFENSE_STATS`, `SURV_STATS`, `SUSTAIN_STATS`) exists in `GSF.STAT_LABELS` (`StatExtractor.lua`).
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
