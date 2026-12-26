---
description: Core engineering, compatibility, and release rules for GearSim Forever (WoW Forever Interface 16001)
---

# GearSim Forever — Workspace Rules

## 0. Always Sync With `origin` First (Mandatory)
- **Before starting any new feature, sim check, bugfix, or release prep, ALWAYS run `git fetch origin --tags` and compare local `HEAD` against `origin/main`** (this repo is worked on across multiple machines). If local `main` is behind `origin/main`, fast-forward/pull first so you never work against stale versions or collide with existing release tags.

## 1. WoW Forever (`Interface: 16001`) & Zero-Taint Safety
- Never overwrite Blizzard globals (`C_Container.UseContainerItem`, etc.) or attach fields directly to `GameTooltip` / `ItemRefTooltip` (use weak-keyed tables).
- Any interactive overlay over Blizzard frames (e.g., Merchant Sell Guard in `Overlays.lua`) must ONLY be shown out of combat and must immediately hide on `PLAYER_REGEN_DISABLED` and `MERCHANT_CLOSED`.
- All movable top-level windows (`GearSimForeverMainFrame`, `GearSimForeverWhatsNewFrame`, modals) must set `SetToplevel(true)` and `SetClampedToScreen(true)` to prevent z-fighting with other addons.
- Use 12.0/Forever namespaced APIs first with safe fallbacks: `C_MerchantFrame.GetItemInfo`, `C_Container.*`, `C_Item.GetItemInfo`, `C_ChatInfo.*`, `TooltipDataProcessor`. Guard stat/API reads with `issecretvalue` / `type(x) == "number"` where appropriate.

## 2. Architecture & UX Conventions
- Keep the header **Spec** dropdown strictly for Blizzard class specs so `Readiness.lua` curves remain accurate. Additional/alternate build presets belong in `GSF.BUILD_PRESETS` (`Profiles.lua` → **Stat Weights → Presets**).
- Relic classes (`SHAMAN`, `PALADIN`, `DRUID`) must remain excluded from the Slot 18 raw-stat Readiness benchmark (`GSF.IsRelicClass`).
- Keep `GearDB.FindRecommendedUpgrades` and `GearDB.GetQuestZonesForLevelRange` consistent when peeking ahead (`+8` levels) for quests whose exact pickup level (`qm`) falls inside `[minLvl, maxLvl]`.
- Keep `>> Party Upgrades <<` strictly 1 line per teammate in Compact tooltips; show secondary-mode deltas (`ST` / `AoE`) inline only when expanded.

## 3. Changelog & What's New Sync (Mandatory)
- **Whenever `CHANGELOG.md` is updated with any user-facing addon change (Added / Improved / Fixed), `GSF.CHANGELOG` in `UI_WhatsNew.lua` MUST also be updated to match.** Do not ship a release where `CHANGELOG.md` and `UI_WhatsNew.lua` are out of sync.
- Format `CHANGELOG.md` cleanly for CurseForge: use **bold** or plain text for UI labels, stat values, filenames, and slash commands; reserve inline backticks strictly for actual code snippets or file-structure snippets (CurseForge renders backticks as bulky grey boxes).

## 4. Release & Packaging
- This GitHub repository uses **SHA-256** object format — keep `.github/workflows/release.yml` using `git clone` (not `actions/checkout@v4`).
- Pushing an annotated `v*` tag to `origin` (`git push origin refs/tags/vX.Y.Z`) automatically triggers `BigWigsMods/packager` to publish to both **CurseForge** (`X-Curse-Project-ID: 1875964`) and **GitHub Releases**.
- Keep repo-only files (`.github`, `.agent`, `tools`, `assets`, `CONTRIBUTING.md`, `RELEASE_NOTES.md`) listed in `.pkgmeta`'s `ignore:` block.

## 5. Simulation & Calibration Discipline (Mandatory Before Deploy)
- Before every release, check `github.com/wowsims/forever` for both new `wowsimcli` releases **and** new/updated official spec profiles (`ui/specs/**/*.siml`, `*.json`, `*ep*.ts`, healer `presets.ts`).
- Whenever upstream has class, spec, talent, or sim-engine updates, **run simulations across all simulatable class/spec combinations (DPS, Tanks with TPS+DTPS, Healers) AND sim-backed `GSF.BUILD_PRESETS`** using **180s fully-buffed ST** and **45s 3-target AoE** (never 180s AoE OOM cliffs, and never unbuffed JSONs).
- Always run a **complete programmatic diff** of `Profiles.lua` + `GSF.BUILD_PRESETS` against the fresh simulation results and official upstream EP files, report **every** discrepancy without skipping or downplaying any spec, and act on every meaningful change before merging/tagging.
