# GearSim Forever (`v1.0.0`)

A transparent, zero-taint gear & enchant advisor addon built specifically for **World of Warcraft: Forever** (`Interface: 16001`, `AllowLoadGameType: camelot, standard`).

No black-box scores — every recommendation shows the **exact stat changes, point weights, cap alerts, weapon pairings, and upgrade sources** behind the math.

---

## Key Features

### 1. Transparent Scoring & WoWSims Forever Calibration
- **4 Fight Modes:** **Single Target**, **AoE**, **Leveling**, and **PvP / Twink** (with automatic spec detection and manual spec override).
- **WoWSims Forever Calibrated:** Level 60 ST & AoE weights for all 16 DPS/Tank specs are calibrated directly against `wowsims/forever` (`v1.0.45`), with hand-tuned Leveling, Healing, and PvP/Twink curves.
- **"What Changes & Why" Breakdown:** Both in native item tooltips and in the main window, inspect exact per-stat deltas, point contributions, **Base Stats Only** (enchant stripping), live **Hit Cap** & **Tank 440 Defense** alerts, and **2pc+ Set-Bonus** break warnings.
- **Timed On-Use & Iconic Procs `[Est. Proc]`:** Automatically averages timed On-Use stat bursts and scores iconic Classic/Forever procs transparently.

### 2. Smart 1H+OH / Dual-Wield vs. 2H Pairing
- Automatically pairs any 1H weapon, Off-Hand, or Shield with the best compatible partner equipped or in your bags (respecting `Unique-Equipped`, Main/Off-Hand restrictions, and class weapon proficiencies).
- **Role-Aware Evaluation:** Casters & Feral Druids ignore white weapon DPS; Ranged Hunters evaluate melee weapons strictly as stat-sticks; Melee specs weight DPS, slow MH/2H swing speed, and fast OH speed.
- **Exact-Slot 1-Click Equip:** `Equip Item` / `Equip Pair` equips directly into the exact target slot(s) (including Dual-Wield pairs and weaker Ring/Trinket slots) — never accidentally vendors an item.

### 3. Dynamic Enchants & Toggleable Slot Markers
- **188 Scorable Classic & Forever Enchants** (including Forever custom Necklace/Bracer/Weapon enchants, class-restricted ZG enchants, school-specific Glove enchants, Off-Hand Holdable enchants, and Engineering Scopes).
- **Interactive Enchant Cards:** Click any equipped slot to see your live applied enchant plus hoverable, Shift-clickable **Best** and **Budget** recommendations with inline stat previews and source hints.
- **Toggleable `Enchant Recommendations` Markers:** Violet `E` (unenchanted) and Amber `E` (stronger enchant available) badges on your paperdoll slots.
- **Independent Future-Phase Filter:** Separate toggles in Settings to hide unreleased future-phase **Gear** and **Enchants**.

### 4. Level-Relative Gear Readiness & 1–60 Scale
- Private, spec-normalized **Gear Readiness Bar** comparing your gear against a realistic Rare benchmark for your level (with an interactive 7-milestone **1–60 Progression Scale** modal and quick jumps to your 3 most lagging slots).
- **Dual PvP Readiness:** In PvP / Twink mode, tracks both **Open-World PvP** and your active **BG Bracket** (`10–19` through `60`).

### 5. Gear to Get, `Where to Go?`, Quest Chains & Native Map Pins
- **5,311 Named Items** across Classic & WoW Forever Dungeons, Raids, Quests, and Crafting.
- **`Where to Go?` Recommender:** Ranks your top Dungeons (merging boss drops + dungeon quests, with `[Low Drop]` tags for trash/world drops), Outdoor Quest Zones, and Crafting/AH viability (`[You Craft]` badges, BoP-aware, `My Profs` filter).
- **100% Exact Quest Levels, Chains & Native Map Pins:** Exact QuestieDB Classic + Forever quest pickup levels, live chain status (`Completed`, `In Log`, `On Prereq`, `Ready`, `Chain`), and 1-click **Pin on Map** / **Pin Chain Start** using native Blizzard Waypoints + 3D SuperTrack arrows.
- **Twink & BiS View:** Full Bracket BiS targets for `18–19` through `60 PvP BiS`, plus persistent **Wishlist** pinning.

### 6. PartySync Inspector & Native Overlays
- **PartySync (`Party (N)`):** Politely inspects nearby 5-man teammates out of combat (~28 yd) and automatically re-inspects when a teammate swaps gear in a dungeon. Shows `>> Party Upgrades <<` on hovered drops, chat links, and Need/Greed rolls — including `[breaks set]` warnings! Click `Party (N)` to inspect cached slots, Rescan, or override a teammate's spec.
- **Bag Overlays:** Emerald green border/arrow for equippable upgrades; **Amber/Gold** border/arrow for higher-level upgrades saved in your bags.
- **Quest Reward & Loot Roll Badges:** Clean icon-only quest upgrade arrow (top-left) + highest vendor gold coin (top-right), plus auto-sized Group Loot Roll pills.
- **Native Character Sheet Side Tab & Draggable Minimap Button.**

### 7. 6 Live-Swappable UI Themes (Including 9 Class Aesthetics)
- **Midnight Slate**, **Classic Warcraft**, **Dalaran**, **Horde**, **Alliance**, and a dynamic **Class Theme** with handcrafted Warcraft aesthetics, textures, dual-tone header trims, crests, and Class Order subtitles for all 9 classes.

---

## Installation

### Standard Release Install
1. Download `GearSimForever-v1.0.0.zip`.
2. Extract the `GearSimForever` folder into your WoW Forever AddOns directory:
   ```
   <WoW Install>\_forever_\Interface\AddOns\GearSimForever
   ```
3. Launch WoW Forever (or run `/reload`).

### Developer Live-Link Setup (Windows — No Admin Needed)
```cmd
mklink /J "C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\GearSimForever" "<path-to-repo>\prototypes\GearSimForever"
```

---

## Slash Commands & Shortcuts
- `/gsf` or `/gearsim` — Toggle the main window
- `/gsf st` | `/gsf aoe` | `/gsf lvl` | `/gsf pvp` — Switch active fight mode
- `/gsf enchants` — Toggle Base Stats Only (enchant stripping)
- `/gsf tooltip` — Toggle native tooltip evaluation
- `/gsf party [itemLink]` — Print PartySync cache status (and optional item trace)
- `/gsf debug` — Print active class, level, spec, mode, and live Hit%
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
