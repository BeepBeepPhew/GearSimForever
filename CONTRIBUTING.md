# Contributing to GearSim Forever

Thanks for helping improve **GearSim Forever**! Below are the core engineering rules and release checklist for this addon.

## WoW Forever (`Interface: 16001`) Engineering Rules

1. **Zero Combat Taint (Non-Negotiable)**
   - Never overwrite or replace Blizzard globals like `C_Container.UseContainerItem` or mutate Blizzard's global `GameTooltip` / `ItemRefTooltip` frames directly.
   - Use `hooksecurefunc` for passive hooks and weak-keyed tables (`__mode = "k"`) for per-tooltip state.
   - Any interactive overlay attached to Blizzard frames (such as the Merchant Sell Guard overlay in `Overlays.lua`) must only show out of combat and must immediately hide on `PLAYER_REGEN_DISABLED`.
   - Always call `SetToplevel(true)` and `SetClampedToScreen(true)` on movable top-level addon windows so they never interleave with other open addon frames.

2. **12.0 / WoW Forever Client API Compatibility**
   - Prefer modern namespaced APIs with safe fallbacks: `C_Item.GetItemInfo`, `C_Container.*`, `C_MerchantFrame.GetItemInfo` (returns a table), `C_ChatInfo.*`, and `TooltipDataProcessor.AddTooltipPostCall`.
   - Guard combat-sensitive stat reads against 12.0 secret values (`issecretvalue`) and validate numeric types (`type(val) == "number"`) on APIs like `UnitReaction` / `UnitPVPRank`.

3. **Scoring & Readiness Consistency**
   - Keep the top **Spec** dropdown restricted to genuine Blizzard class specializations so calibrated Readiness curves stay accurate. Put additional/alternate build weights in `GSF.BUILD_PRESETS` (**Stat Weights → Presets**).
   - Class Relics (`SHAMAN` Totems, `PALADIN` Librams, `DRUID` Idols) grant spell-specific effects rather than raw stats — keep them excluded from the Slot 18 raw-stat Readiness benchmark.
   - In `GearDB.lua`, always apply the `+8` level quest pickup peek (`rec.qm`) consistently across **Upgrades Only**, **All (By Score)**, and **All Zones**.

4. **Changelog & In-Game What's New Sync**
   - **Rule:** Whenever you add, improve, or fix any user-facing addon feature in `CHANGELOG.md`, you **must** also add the matching entry to `GSF.CHANGELOG` in `UI_WhatsNew.lua` before releasing.
   - **CurseForge Formatting:** Avoid inline backticks (`` ` ``) on UI labels in `CHANGELOG.md` (CurseForge renders every backtick as a chunky gray code box). Use **bold** or plain text for UI labels and reserve backticks strictly for slash commands (e.g., `/gsf whatsnew`).

## Update & Maintenance Cadence

GearSim Forever uses an **event-driven** release cadence rather than forced weekly updates:

- **Zero update needed (handled live by the client):**
  - Item stat buffs/nerfs (e.g., raid gear tuning) — `StatExtractor.lua` reads live item stats directly from the WoW client, never hardcoded offline.
  - Boss HP/damage tuning, consumable recipe material changes, and quest/NPC bugfixes.
- **When to refresh data & cut a release (typically every 2–4 weeks):**
  1. **`wowsims/forever` updates** with major class/talent reworks or newly added raid/quest/vendor item IDs in `db.json` → run `python tools/update_all.py`, verify the diff, and tag a patch release.
  2. **New Raid Phase / content unlock** → update `hideUnreleased` phase flags if needed and re-run `tools/update_all.py`.
  3. **Bug reports or high-value QoL improvements** from CurseForge / GitHub Issues → ship a targeted hotfix tag.

## Release Checklist

1. Bump version in `GearSimForever.toc` (`## Version:`), `Core.lua` (`GSF.VERSION`), and `README.md`.
2. Stamp the release date in both `CHANGELOG.md` and `UI_WhatsNew.lua` (keeping both in sync!).
3. Verify all files listed in `GearSimForever.toc` exist and `.pkgmeta` ignores dev-only folders (`.github`, `.agent`, `tools`, `assets`, `CONTRIBUTING.md`).
4. Merge your release branch into `main`, create an annotated tag (`git tag -a vX.Y.Z -m "GearSim Forever vX.Y.Z"`), and push `main` + `refs/tags/vX.Y.Z`.
5. GitHub Actions (`.github/workflows/release.yml`) automatically packages via `BigWigsMods/packager` and publishes to **CurseForge** and **GitHub Releases**.
