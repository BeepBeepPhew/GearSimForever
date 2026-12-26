# GearSim Forever (`v1.3.2`)

[![CurseForge](https://img.shields.io/badge/CurseForge-GearSim%20Forever-f16436?style=flat-square&logo=curseforge)](https://www.curseforge.com/wow/addons/gearsim-forever)
[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue?style=flat-square)](LICENSE)
[![WoW Forever](https://img.shields.io/badge/WoW%20Forever-Interface%2016001-1aa6b7?style=flat-square)](https://github.com/BeepBeepPhew/GearSimForever/releases)

A transparent, zero-taint gear & enchant advisor addon built specifically for **World of Warcraft: Forever** (`Interface: 16001`, `AllowLoadGameType: camelot, standard`).

No black-box scores — every recommendation shows the **exact stat changes, point weights, cap alerts, weapon pairings, and upgrade sources** behind the math.

---

## Key Features

### 1. Transparent Scoring, Compact Tooltips & Cross-Mode Insights
- **4 Fight Modes + Live Rationale:** **Single Target**, **AoE / Cleave**, **Leveling**, and **PvP / Twink** (with automatic spec detection, manual spec override, and a live **Why \<Mode\> Weights?** card on **Stat Weights** showing your top weighted focus stats & hit cap).
- **Compact Tooltip Mode (Default) + Configurable Expand Key:** Hovering any item shows a crisp verdict, a plain-English takeaway (*"More damage, less survivability"* / *"Stronger across the board"*), and critical alerts — hold **Alt** (configurable to `Alt` / `Shift` / `Ctrl`, or switch to always-Detailed in Settings) to expand the full per-stat breakdown in place.
- **Cross-Mode Upgrades:** Automatically surfaces an *"Other modes:"* line when an item is an upgrade for another mode (e.g., slightly worse in Leveling, but a big upgrade in Single Target & AoE).
- **WoWSims Forever Calibration, 33 Built-In Presets & Editable Descriptions:** Level 60 ST, AoE, Tank, and Healer weights are calibrated against `wowsims/forever` (`v1.0.146` sim & database synced), plus EHP/TTK-calibrated PvP/Twink curves, 1-click Raid Resist presets, and 33 built-in alternate build presets (Dungeon Unbuffed, 5-min Raid Progression, Tank EHP, PvP Burst/Survival, 2H Fury, Frostfire Bolt, SM/Ruin, Survival Weave, Shockadin, etc.) with editable descriptions when saving or cloning custom presets under **Stat Weights → Presets**.
- **Hardcore (HC Mode) & Self-Found Ruleset (Feb 4 Ready):** Auto-detecting **HC Mode** & **Self-Found** toggles in Settings (`/gsf hc` | `/gsf sf`) with a compact header Skull indicator, Monte Carlo survival weights across PvE modes, **[HC Risk]** Glass-Cannon tooltip alerts, automatic hiding of disabled Battleground/Twink features (**Mak'gora / PvP**), 24h sub-60 dungeon quest prioritization, and Self-Found own-profession / no-AH / no-Alt-mail filtering.
- **Cap Alerts, Dynamic Set-Bonus Scoring & Procs:** Tracks live Hit Cap & Tank 440 Defense, strips enchants by default (**Base Stats Only**), parses and scores gained/lost passive `(N) Set:` stat bonuses (plus `[breaks set]` warnings on proc/ability sets), averages timed On-Use bursts, and scores iconic procs (`[Est. Proc]`).

### 2. Smart 1H+OH / Dual-Wield vs. 2H Pairing
- Automatically pairs any 1H weapon, Off-Hand, or Shield with the best compatible partner equipped or in your bags (respecting `Unique-Equipped`, Main/Off Hand restrictions, and class weapon proficiencies).
- **Role-Aware Evaluation:** Casters ignore white weapon DPS; Feral Druids scale with Main-Hand weapon DPS (WoW Forever Feral AP); Ranged Hunters evaluate melee weapons strictly as stat-sticks; Melee specs weight DPS, slow MH/2H swing speed, and fast OH speed.
- **Exact-Slot 1-Click Equip:** `Equip Item` / `Equip Pair` equips directly into the exact target slot(s) (including Dual-Wield pairs and weaker Ring/Trinket slots).

### 3. Dynamic Enchants & Toggleable Slot Markers
- **196 Scorable Classic & Forever Enchants** (including Forever custom Necklace/Bracer/Weapon enchants, **Arcanum of Rapidity** & pseudo-stat enchants, class-restricted ZG enchants, school-specific Glove enchants, Off-Hand Holdable enchants, and Engineering Scopes).
- **Interactive Enchant Cards:** Click any equipped slot to see your live applied enchant plus hoverable, Shift-clickable **Best** and **Budget** recommendations with inline stat previews and source hints.
- **Toggleable `Enchant Recommendations` Markers:** Violet `E` (unenchanted) and Amber `E` (stronger enchant available) badges on your paperdoll slots.
- **Independent Future-Phase Filter:** Separate toggles in Settings to hide unreleased future-phase **Gear** and **Enchants**.

### 4. Level-Relative Gear Readiness & 1–60 Scale
- Private, spec-normalized **Gear Readiness Bar** comparing your gear against a realistic Rare benchmark for your level (with an interactive 7-milestone **1–60 Progression Scale** modal and quick jumps to your 3 most lagging slots). Class Relics (Totems, Librams, Idols) are cleanly excluded from raw-stat penalties.
- **Dual PvP Readiness:** In PvP / Twink mode, tracks both **Open-World PvP** and your active **BG Bracket** (`10–19` through `60`).

### 5. Gear to Get, `Where to Go?`, Quest Zones & Vendor Price Sync
- **6,107 Named Items** across Classic & WoW Forever Dungeons, Raids, Quests, and Crafting (with **[In Bank]** and **[On Alt]** ownership badges).
- **`Where to Go?` Recommender:** Ranks your top Dungeons (merging boss drops + dungeon quests, with `[Low Drop]` tags for trash/world drops), Outdoor Quest Zones, and Crafting/AH viability (`[You Craft]` badges, BoP-aware, `My Profs` filter).
- **Tiered Quest Zone Filter, Exact Quest Levels & Native Map Pins:** Faction-aware **All Zones** dropdown sorted by level tier, exact QuestieDB pickup levels & chain status (`Completed`, `In Log`, `On Prereq`, `Ready`, `Chain`), and 1-click **Pin on Map** / **Pin Chain Start** via native Blizzard Waypoints + 3D SuperTrack arrows.
- **Passive Vendor Price / Honor / BG Mark Scanner & Background Sync (`VendorSync.lua`):** Automatically records real gold, Honor, and BG Mark costs whenever you visit a merchant (normalizing for Reputation & PvP Rank discounts), displays them in **Gear to Get**, and silently syncs discoveries with guild/party/raid peers.

### 6. Bank Tracking, Alt Vault, Character Switcher, Sell Guard & Themes
- **Classic Bank Tracking & Alt Vault (`Vault.lua`):** Snapshots your Classic bank on visit, overlays upgrade arrows directly on open bank slots, pulls unbound BoE upgrades from same-realm/same-faction alts (including bank mules) under **Gear → Bags | Bank | Alts**, and offers an opt-in **Show Alt Upgrades in Tooltips** toggle with per-alt checkboxes and a configurable **Alt Tooltip Upgrade Level Window** (default `+8 Levels`) in Settings.
- **Character Switcher:** Inspect any cached alt's Paperdoll, Readiness, Bags/Bank, **Gear to Get**, and frozen **Stat Weights** from the top of the sidebar (auto-resets to your current character when closed).
- **Zero-Taint Upgrade & Unbound BoE Sell Guard:** Blocks accidental right-click vendoring of main-spec, higher-level, or tracked off-spec bag upgrades at merchants until confirmed in a popup (default ON), plus an optional rarity-filtered guard (`Off` / `Uncommon+` / `Rare+` / `Epic+`) for unbound Auction House BoEs.
- **Off-Spec Tracking (Bags, Bank & Sell Guard):** Pick a secondary spec (or PvP / Any Other Spec) per character in Settings to highlight off-spec upgrades on bag & open bank slots with a violet border & arrow, list them in **Gear → Bags & Bank** with violet `[Spec]` tags, and protect them with Sell Guard.
- **PartySync Inspector (`Party (N)`):** Politely inspects nearby 5-man teammates out of combat (~28 yd) and refreshes when teammates swap dungeon loot. Shows `>> Party Upgrades <<` on tooltips (with secondary ST/AoE deltas when expanded) and Group Loot Rolls.
- **What's New Modal & 6 Live UI Themes:** Non-invasive in-game version history (`/gsf whatsnew`) plus **Midnight Slate**, **Classic Warcraft**, **Dalaran**, **Horde**, **Alliance**, and a dynamic **Class Theme** for all 9 classes.

---

## Installation

### CurseForge (Recommended)
Install or update directly via the CurseForge App: **[GearSim Forever on CurseForge](https://www.curseforge.com/wow/addons/gearsim-forever)**

### Manual Release Install
1. Download the latest release zip from [GitHub Releases](https://github.com/BeepBeepPhew/GearSimForever/releases).
2. Extract the `GearSimForever` folder into your WoW Forever AddOns directory:
   ```
   <WoW Install>\_forever_\Interface\AddOns\GearSimForever
   ```
3. Launch WoW Forever (or run `/reload`).

### Developer Live-Link Setup (Windows — No Admin Needed)
```cmd
mklink /J "C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\GearSimForever" "<path-to-repo>"
```

---

## Slash Commands & Shortcuts
- `/gsf` or `/gearsim` — Toggle the main window
- `/gsf st` | `/gsf aoe` | `/gsf lvl` | `/gsf pvp` — Switch active fight mode
- `/gsf hc` | `/gsf sf` — Toggle Hardcore (HC Mode) or Self-Found ruleset
- `/gsf enchants` — Toggle Base Stats Only (enchant stripping)
- `/gsf tooltip` — Toggle native tooltip evaluation
- `/gsf whatsnew` — Open the in-game What's New / Changelog viewer
- `/gsf party [itemLink]` — Print PartySync cache status (and optional item trace)
- `/gsf debug` — Print active class, level, spec, mode, and live Hit%
- **Hold Alt** *(configurable)* while hovering an item → Expand Compact Tooltip stat math
- **Shift + Click** any item or enchant row → Link into Chat / Auction House
- **Ctrl + Click** any item → Preview in Dressing Room
- **Minimap Button:** Left-Click opens window • Right-Click cycles ST / AoE / Leveling / PvP • Drag to move

---

## Maintainer Tools (`tools/`)
To refresh `GearDB.lua`, `EnchantDB.lua`, and recalibrate Level 60 stat weights when `wowsims/forever` updates:
```bash
python tools/update_all.py
python tools/package_release.py
```

---

## Credits & License
- Level 60 stat weight calibration and item database powered by **[wowsims/forever](https://github.com/wowsims/forever)**.
- Exact Classic & Forever quest pickup levels, chains, and map coordinates powered by **QuestieDB**.
- Licensed under the **GNU General Public License v3.0 (GPL-3.0)** — see [LICENSE](LICENSE).
