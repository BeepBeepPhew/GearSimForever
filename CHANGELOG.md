# Changelog

All notable changes to **GearSim Forever** are documented here.

## [1.3.3] — 2026-12-31

### Improved
- **WoWSims Forever v1.0.177 Full-Sweep Weight Recalibration:** Recalibrated Level 60 180s ST and 45s 3-target AoE weights with fixed-seed 2,500-iteration simulations against WoWSims Forever v1.0.177:
  - **Warrior (New P1 BiS Sets, Updated APLs & Sweeping Strikes Fix):** Updated **Fury Warrior** (ST AGI 1.76 → 1.58, Hit 26.8 → 24.1, Crit 32.1 → 29.9, Haste 19.9 → 18.2; AoE AGI 2.38 → 1.55, Crit 42.9 → 29.0, Haste 29.3 → 24.8), **Arms Warrior** (ST AGI 1.66 → 1.75, Crit 33.7 → 32.5, Haste 21.1 → 14.7; AoE AGI 1.64 → 1.05, Crit 31.8 → 18.5, Haste 15.7 → 14.5), **2H Fury** preset (Haste 18.1 → 21.0, Crit 34.2 → 34.8), and **Dungeon Fury / Arms** presets.
  - **Shaman (Windshaper Skyborne, New P1 Gear & Chain Lightning APL):** Updated **Enhancement Shaman** (ST Haste 29.7 → 33.1, Crit 44.1 → 41.7, SP 1.49 → 1.41; AoE AGI 1.80 → 1.96, Crit 52.7 → 55.0, Haste 29.1 → 31.7) and **Elemental Shaman** (ST Haste 15.3 → 11.6, Crit 9.6 → 9.1 after removing Chain Lightning waiting).
  - **Hunter, Mage, Paladin, Warlock, Priest & Druid Alignments:** Updated **Beast Mastery Hunter** (ST Haste 27.5 → 24.4, Crit 40.7 → 39.7; AoE Haste 22.0 → 22.7), **Fire Mage** (ST Crit 13.2 → 12.1, Hit 15.7 → 14.7 post-Ignite level-multiplier fix), **Arcane & Frost Mage**, **Protection Paladin** (P1 Balanced gear & AoE threat Haste 17.0 → 20.5), **Retribution Paladin** & **Shockadin**, **Survival Hunter** AoE, **Balance Druid** ST, **Shadow Priest** ST, and **Affliction / Demonology / Destruction Warlock**.
- **QuestieDB v1.1.20 Quest-Chain Sync:** Refreshed **GearDB** (**6,107 named items**) with the latest Forever quest-chain fixes (*Open Season* in Mount Hyjal and *Dawn's Gambit* in Scholomance) and verified **EnchantDB** (**196 scorable enchants**).

### Fixed
- **Rogue Stat-Weight Calibration (Assassination, Combat & Subtlety):** Fixed a talent-extraction bug in our calibration pipeline that previously simmed Rogue with zero talents, and aligned **Assassination** (ST Crit 22.5 → 28.3, Haste 15.7 → 19.3, AGI 1.95 → 2.06, Hit 26.0 → 28.0; AoE Crit 23.2 → 27.8, Haste 12.0 → 16.0), **Combat** (ST AGI 2.25 → 1.96, Crit 22.0 → 23.8, STR 1.05 → 1.10), and **Subtlety** (ST Crit 20.8 → 22.8, Haste 11.1 → 14.3) with official WoWSims Forever v1.0.177 EP weights.

## [1.3.2] — 2026-12-26

### Improved
- **WoWSims Forever v1.0.146 Weight Recalibration (Pet Item-Haste Inheritance & Full 22-Spec Sweep):** Recalibrated Level 60 180s ST and 45s 3-target AoE weights with fixed-seed 2,500-iteration simulations against WoWSims Forever v1.0.146:
  - **Hunter & Warlock Pet Haste Inheritance:** Updated **Beast Mastery** (ST Haste 18.8 → 27.5, AoE Haste 17.5 → 22.0), **Marksmanship** (AoE Haste 18.5 → 23.5), **Survival Melee** (AoE Haste 20.0 → 32.6, Crit 46.0 → 54.6), **Survival Weave** & **Melee Survival** presets (synced to official v1.0.146 Weave EPs), **Demonology Warlock** (ST Haste 10.2 → 11.3, AoE Haste 6.9 → 9.2), and **Destruction Warlock** (AoE Haste 10.3 → 12.3).
  - **Full-Sweep Alignments & Noise Cleanup:** Refined **Enhancement Shaman** (fixed AoE STR 1.42 → 2.20, AGI 1.28 → 1.80, Crit 36.2 → 52.7), **Retribution Paladin** (cleaned up STR/SP/Crit/Haste scaling), **Shockadin** preset (Crit 18.9 → 19.6, Haste 8.5 → 9.7), **Balance Druid** (ST Haste 8.6 → 10.6, AoE Haste 7.5 → 9.1), **Elemental Shaman**, **Shadow Priest**, **Fury & Arms Warrior** AoE, **Assassination Rogue** (fully buffed ST & AoE), **Arcane Mage**, and **Protection Paladin** threat Haste/Crit.
- **WoW Forever 1.60.1.71619 & QuestieDB v1.1.17 Database Sync:** Refreshed **GearDB** (**6,107 named items**, adding the latest Dec 25 hotfixes and Umbrinoth raid drop) and **EnchantDB** (**196 scorable enchants**).

### Fixed
- **Phase 1 Raid Tagging in Pre-BiS & Raids Filters:** **Hyjal Summit** (280 items) and **The Barrow Deeps** (143 items) are now properly classified as **Raid** zones (with automatic raid-instance detection in GearDB generation) instead of **Dungeon**, preventing Phase 1 raid drops from leaking into **Pre-BiS** and ensuring they appear under the **Raids** filter.
- **Arcanum of Rapidity & Enchant Pseudo-Stats (EnchantDB.lua):** Added upstream pseudo-stat extraction with role-aware scoring — restoring **Arcanum of Rapidity** (+1% melee/ranged/spell haste, caster BiS post-Dec 22 hotfix), **SAF-T Ultra Precision Scope** (+2% Ranged Crit), **Weapon Counterweight** (melee-only), **Minor Haste** (Gloves), **Arcanum of Protection**, **Cloak Dodge**, **Shield Lesser Block**, **Shield Critical Strike**, and missing Hit/Crit/Dodge bonuses on Zul'Gurub and Naxxramas enchants.

## [1.3.1] — 2026-12-24

### Improved
- **WoWSims Forever v1.0.138 Weight Recalibration (Warrior, Mage & Warlock):** Recalibrated **Fury** & **Arms Warrior** (post swing-timer reset fix: Fury ST Crit 32.7 / Haste 20.8, Arms ST Crit 38.0 / Haste 22.6 / AGI 2.10), **Arcane / Fire / Frost Mage**, **Affliction / Demonology / Destruction Warlock** (against refreshed upstream P1 builds & gear sets, including Demonology ST Crit 12.4 / Haste 10.2 / Hit 15.0 and Destruction AoE Crit 27.8), and the **2H Fury (Slam / WW)**, **Frostfire Bolt**, and **SM / Ruin** build presets against WoWSims Forever v1.0.138.
- **QuestieDB Quest Chain Sync:** Updated **GearDB** with the latest QuestieDB Forever quest-chain metadata (**772 quest chains** across **6,105 named items**).

## [1.3.0] — 2026-12-24

### Added
- **Hardcore Permadeath Ruleset (HC Mode) — Ready for Feb 4:** Added an auto-detecting **HC Mode** (**Auto** / **Forced ON** / **Forced OFF** under **Settings → HC Mode & Self-Found**, or `/gsf hc`) with a compact crimson **Skull** indicator next to the header title, confirmation warning before deactivating, isolated **:HC** custom weights, and full alignment with WoW Forever's February 4 Hardcore ruleset:
  - **Monte Carlo Survival Layer:** Boosts Stamina, Armor, Avoidance, and Hit reliability across **Leveling**, **Single Target**, and **AoE** modes without overwriting your standard profiles.
  - **Glass-Cannon Tooltip Alerts:** Flags items that drop your HP or Armor noticeably with a clear **! [HC Risk] Loses -X HP, -Y Armor** warning line.
  - **Disabled Battlegrounds & Twinks:** Automatically hides unreachable Battleground / Honor / BG-Mark vendor gear in **Gear to Get**, hides the **BG Bracket** dropdown and Dual BG Readiness bar, and renames PvP mode to **Mak'gora / PvP**.
  - **24-Hour Sub-60 Dungeon Lockouts:** Prioritizes guaranteed **Dungeon Quest** upgrades over RNG boss drops in **Where to Go?** for sub-60 Hardcore characters.
- **Self-Found Mode (No AH / Mail / Trade):** Added an auto-detecting **Self-Found** toggle right beside **HC Mode** in **Settings** (or `/gsf sf`) that automatically limits Crafted gear to your own learned professions, hides AH-only World Drops in **Gear to Get**, and disables **Gear → Alts** BoE mail transfer suggestions.
- **Editable Preset Descriptions & Save Preset Modal:** Replaced the single-line preset name popup with a themed **Save Weight Preset** modal featuring an editable **Description** field (pre-filled with the active built-in or saved preset's explanation so cloning and editing presets is effortless). Custom descriptions appear in preset hover tooltips and live in the **Why Weights?** card.
- **15 New Calibrated PvE & PvP Build Presets (33 Built-In Presets Total):**
  - **PvE Context Presets:** **Dungeon Fury (Unbuffed)**, **Dungeon Arms (Unbuffed)**, **Progression Tank (EHP)** (Warrior & Paladin), **Progression Bear (EHP)** (Druid), **Fire Raid Prog (5m)**, **Frost Dungeon (60s)**, **Frost Raid Prog (5m)**, **Dungeon MM (Unbuffed)** (Hunter), and **Long Prog Healer (5m)** (Priest).
  - **PvP Burst & Survivability Presets:** **Arms Mortal Strike PvP**, **Frost Shatter PvP**, **Elemental Burst PvP**, **Soul Link PvP**, and **Disc Survival PvP**.

### Improved
- **EHP/TTK-Calibrated PvP / Twink Weights:** Upgraded the baseline **PvP / Twink** weight curves across all roles using 12-second unbuffed burst simulations and an EHP vs. Time-To-Kill model — raising Stamina and Armor scaling for both Casters and Physical DPS while sharply reducing long-fight Spirit/MP5 weights.
- **WoWSims Forever v1.0.135 & QuestieDB 1.1.16 Sync + Weight Recalibration:** Refreshed **GearDB** to **6,105 named items** (+340 new items including Nythus, Sonya's cache, and Umbrinoth drops), verified **EnchantDB** (**188 enchants**), and recalibrated **Retribution Paladin**, **Shockadin**, **Enhancement Shaman**, **Elemental Shaman**, and **Shadow Priest** against WoWSims Forever v1.0.135 P1 BiS sets & rotations.

### Fixed
- **Live Respec & Dual-Spec Auto-Detection:** Registered WoW Forever's modern `C_Traits` talent & specialization events (`TRAIT_CONFIG_UPDATED`, `TRAIT_CONFIG_CREATED`, `ACTIVE_COMBAT_CONFIG_CHANGED`, `PLAYER_SPECIALIZATION_CHANGED`) with a 0.15s debounce so respecs and Dual-Spec swaps immediately update your active spec, weights, tooltips, and bag arrows without needing `/reload`.

## [1.2.1] — 2026-12-21

### Added
- **3 New WoWSims-Calibrated Forever Presets (Stat Weights → Presets):** Added **2H Fury (Slam / WW)** for Warriors, **Frostfire Bolt** for Mages, and **SM / Ruin** for Warlocks, all calibrated against WoWSims Forever v1.0.110 (18 built-in presets total).

### Improved
- **Protection Warrior Tank Calibration (ST & AoE):** Calibrated **Protection Warrior** against WoWSims Forever v1.0.110 tank sims (measuring both TPS threat and DTPS mitigation) — added previously missing Haste (8.0 ST / 11.0 AoE), bumped Strength (1.40 → 1.60 ST, 1.50 → 1.75 AoE) for AP + Shield Slam Block Value scaling, and refined Crit (15.0 ST / 15.5 AoE).
- **Full 28-Spec WoWSims Forever v1.0.110 Sweep & Alignment:** Audited and aligned every remaining simulatable spec against v1.0.110 (180s fully-buffed ST + 45s 3-target AoE) — updating **Affliction / Demonology / Destruction Warlock** (buffed Crit & AoE Haste), **Elemental Shaman AoE** (Haste 6.2 → 20.0, Crit 13.7 → 21.0), **Enhancement Shaman** (STR, SP, INT, Crit & AoE Haste), **BM / MM / Survival Hunter** (Crit & Haste), **Arcane / Fire / Frost Mage**, **Shadow Priest** (ST Crit 12.9 → 14.0), and **Balance Druid**.

## [1.2.0] — 2026-12-21

### Added
- **Survival Weave Hunter Preset (Stat Weights → Presets):** Added a new WoWSims-calibrated **Survival Weave (Hybrid)** preset for melee-ranged weave Hunters (Raptor Strike + Multi/Auto Shot) alongside an updated **Shockadin (Holy Shock)** preset calibrated against WoWSims Forever v1.0.110.

### Improved
- **WoW Forever Feral Druid Weapon DPS & Official EP Calibration (Cat & Bear):** Enabled Main-Hand Weapon DPS scoring for **Feral Cat** and **Feral Bear** in Scorer.lua to match WoW Forever's Feral AP weapon-DPS scaling, and calibrated both specs directly from official WoWSims Forever Feral EP tables (Cat: AGI 2.77 > STR 2.44, Crit 30.3, Haste 8.5, Weapon DPS 8.85; Bear: Armor 0.51 for 4.6x Dire Bear scaling, Defense 2.80, Weapon DPS 7.35).
- **Retribution Paladin (Unsealed Wrath) Forever Recalibration:** Recalibrated **Retribution Paladin** ST & AoE against WoWSims Forever v1.0.110 — reflecting WoW Forever's Spell-Power-heavy Unsealed Wrath hybrid scaling (SP 2.95 ST / 3.50 AoE, Crit 34.8 ST, Haste 26.2 ST, INT 1.50).
- **Fully Buffed Mage Recalibration (Arcane, Fire & Frost):** Re-calibrated all three **Mage** specs with full raid buffs and mana consumables in ST (180s) and realistic 45s AoE pulls (Fire ST Crit 17.3, Frost AoE Crit 23.2 / Haste 10.6, Arcane ST INT 1.10 / Haste 7.5).
- **Healer Weight Overhaul (Priest, Paladin, Shaman & Druid):** Calibrated **Discipline** and **Holy Priest** ST & Raid Healing directly from official WoWSims Forever Priest EP tables (fixing over-weighted Haste and MP5/Spirit/Int vs. Healing Power), and aligned **Holy Paladin**, **Restoration Shaman**, and **Restoration Druid** to the same WoW Forever healing scale.
- **Upgraded Calibration Pipeline:** Updated batch_calibrate_siml.py and calibrate_json_specs.py to use 180s fully-buffed ST and 45s 3-target AoE (preventing OOM-cliff artifacts on future syncs) and added Retribution, Shockadin, and Survival Weave.

## [1.1.4] — 2026-12-20

### Fixed
- **Hunter Weight Calibration & AoE Intellect Fix (BM, MM & Survival):** Fixed an OOM-cliff calibration artifact where **Beast Mastery** (INT 3.41) and **Marksmanship** (INT 2.32) AoE weighted Intellect near or above Agility (3.04), causing high-Intellect caster cloth to outscore Agility mail/leather. Recalibrated against realistic 45s–90s AoE pulls (**BM AoE** INT 1.10, Haste 12.5; **MM AoE** INT 1.30), aligned **BM ST** Crit (43.8 → 35.0) and INT (1.32 → 1.00) with WoWSims Forever, and updated **Survival (Melee)** Agility (ST 2.55 → 3.15, AoE 2.63 → 2.85), ST Haste (21.4 → 26.0), and AoE Hit/Crit/STR (38.0/52.5/1.56 → 24.0/42.0/1.20) while keeping its verified SP 1.10 Explosive Trap scaling.
- **Mage, Warlock, Shaman & Balance Druid Weight Corrections:** Fixed the same 180s OOM-cliff artifact across **Mage** (**Arcane**, **Fire**, and **Frost** ST & AoE — where missing consumables/buffs in the cached JSON sims pushed INT, SPI, and MP5 above SP 1.00 and depressed Crit/Haste), **Destruction Warlock** (ST Crit 7.0 → 9.0; AoE MP5 1.34 → 0.20, INT 0.62 → 0.28, Hit 20.1 → 14.5, Crit 17.6 → 13.4), **Elemental Shaman AoE** (MP5 1.07 → 0.35, INT 0.84 → 0.40, SPI 0.48 → 0.16), **Enhancement Shaman AoE** (SP 3.82 → 2.05, Crit 55.0 → 48.0), and **Balance Druid ST** (Crit 8.7 → 10.2).
- **Higher-Level Off-Spec Bag/Bank Badge & Sell Guard:** Fixed a short-circuit in Overlays.lua where higher-level items (Requires Level > player level) that were downgrades for your active mode skipped tracked **Off-Spec** checks — they now properly show the violet off-spec badge in Bags/Bank and trigger **Upgrade Sell Guard** at vendors.

### Updated
- **WoWSims Forever v1.0.107 Sync Check:** Verified **GearDB** (**5,765 items**) and **EnchantDB** (**188 enchants**) against WoWSims Forever v1.0.107.

## [1.1.3] — 2026-12-20

### Added
- **Dynamic Set Bonus Scoring:** `StatExtractor.lua` and `Scorer.lua` now parse passive `(N) Set:` stat bonuses (Armor, Defense, primary stats, Spell/Attack Power, Hit, Crit, MP5, Resistances) and automatically score gained or lost set thresholds whenever equipping or replacing a set piece crosses a threshold (`1 → 2`, `2 → 1`, etc.), while still flagging non-stat/proc set bonuses with **[breaks set]**.
- **Alt Tooltip Upgrade Level Window (Settings → Alt Vault & Tooltip Tracking):** Added a configurable **Alt Tooltip Upgrade Level Window** setting (default **+8 Levels**; options: **Now (+0)**, **+5 Levels**, **+8 Levels**, **+12 Levels**, **Any Level**) so high-level BoEs no longer spam low-level alts that will likely outgear them first. Future-level items within the window now display a muted **[Lvl X]** tag on the **Alt upgrade:** tooltip line.
- **Mage AoE Leveling (Blizzard) Preset:** Added **AoE Leveling (Blizzard)** under **Stat Weights → Presets** for Mages (targeting **Leveling** mode) prioritizing Intellect, Stamina, Spirit, MP5, Armor, and Wand DPS for Frost AoE pulls.
- **Level 50+ Pre-BiS Mode Tip Badge:** Added a subtle, dismissible amber **!** badge on the header **Mode** dropdown for Level 50–59 characters still in **Leveling** mode (**Left-Click** to switch to **Single Target** for Pre-BiS / pre-raid prep; **Right-Click** to dismiss).

### Improved
- **Leveling Sustain vs. Survivability Rebalance:** Rebalanced **Leveling** weights across classes so mana sustain wins where kits/pets already cover survival — Spirit now leads on **Priest** (Shadow, Holy, Discipline), Intellect & Spirit beat Stamina on ranged **BM / MM Hunter**, missing Spirit/MP5/Int sustain weights were filled in across **Mage**, **Paladin**, **Shaman**, **Druid**, and **Rogue**, and **Prot Warrior / Prot Paladin** Leveling trimmed over-weighted Armor (`0.12 → 0.07`) while bumping Defense (`1.40 → 1.70`).
- **Pre-BiS Hit Cap & Default Gear to Get Range:** **Single Target** and **AoE** modes now always use the full raid Hit Cap even at Level 50–59 (while **Leveling** keeps the relaxed 5% Hit Cap), and the default **My Level (-/+)** range widened from `-6 / +6` to **`-12 / +6`** so strong lower-level dungeon blues stay visible.

### Updated
- **WoWSims Forever v1.0.106 Database Sync:** Refreshed **GearDB** (**5,765 items**, +119 items including Council of Thorns raid drops, tier set token boss mappings, and 2026-12-19 item hotfixes).

## [1.1.2] — 2026-12-19

### Added
- **Live Mode & Weight Rationale Card + Guide Breakdown (Stat Weights & Guide):** Added a live, role-aware **Why \<Mode\> Weights?** card at the bottom of the **Stat Weights** tab showing your active mode's top weighted focus stats, Hit Cap, and rationale as you switch modes — plus a **Mode Guide >** shortcut to a new **Modes & Why Stat Weights Change** section in the **Guide** tab.

### Improved
- **Off-Spec Upgrades in Gear → Bags & Bank:** When **Off-Spec Tracking** is enabled in **Settings**, tracked off-spec upgrades in your bags and Classic bank now appear directly inside the **Gear → Bags** and **Gear → Bank** lists (sorted below main-spec upgrades) with a violet **[Spec]** tag, violet point delta, subtle violet row border, and full off-spec stat breakdown in **What Changes & Why**. Tabs with only off-spec upgrades highlight in violet while keeping main-spec badges and paperdoll dots strictly main-spec.

### Updated
- **WoWSims Forever v1.0.100 Database & Calibration Sync:** Refreshed **GearDB** (5,646 items, +8 new raid/boss drops from Umbrinoth, Valdrus Blackthorne, and Council of Thorns), recalibrated **Enhancement Shaman** ST/AoE weights (post `v1.0.96` gear/MCP update), and overhauled **Protection Paladin** ST, AoE, and Leveling weights (restored missing `WEAPON_DPS`, `AP`, and AoE `DODGE`/`PARRY`, filled out Leveling tank stats, and balanced threat vs. mitigation scaling).

### Fixed
- **Built-In Weight Presets & Leveling Profile Gaps:** Fixed unrecognized stat keys (`DEF`, `BLOCK`, `BLOCK_VAL`, `MH_DPS`, `OH_DPS`, `TWOHAND_DPS` → `DEFENSE`, `BLOCK_CHANCE`, `BLOCK_VALUE`, `WEAPON_DPS`) across 7 built-in **Stat Weights → Presets** builds (**Fury-Prot**, **2H Glass Cannon**, **AoE Prot Farm**, **Shaman Tank**, **Spellhance**, **Melee Survival**, and **Hemo / Burst PvP**), and added missing Leveling weights for **Protection Warrior**, **Feral Bear**, **Retribution Paladin**, and **Restoration Druid**.
- **Tooltip Takeaway & Modal Frame Safety:** Updated `Tooltip.lua`'s plain-English takeaway classifier to recognize canonical weapon/tank stat keys (`WEAPON_DPS`, `DEFENSE`, `BLOCK_CHANCE`, `BLOCK_VALUE`, `RAP`, `PROC_BONUS`), and added `SetToplevel(true)` / `SetClampedToScreen(true)` to the Readiness Scale and Import/Export modals.

## [1.1.1] — 2026-12-18

### Improved
- **Faction-Filtered Character Switcher & Alt Vault (Opt-In Cross-Faction Toggle):** The **Character Switcher** and **Settings → Alt Vault & Tooltip Tracking** now show **same-faction characters only** by default. Added an opt-in **Show Opposite-Faction Alts in Switcher & List** toggle (default OFF) that displays opposite-faction alts with subtle blue **[A]** / **[Alliance]** or red **[H]** / **[Horde]** tags while keeping BoE pulling and tooltip alerts strictly same-faction.
- **Full WoWSims Forever v1.0.92 Weight Recalibration:** Updated Level 60 ST & AoE stat weights across all calibrated DPS/Tank specs against `wowsimcli` v1.0.92 (including Arcane/Fire/Frost Mage hotfixes, Elemental & Enhancement Shaman, BM/MM/Survival Hunter, Affliction/Demo/Destruction Warlock, Shadow Priest, Balance Druid, Assassination/Subtlety Rogue, and Protection Paladin), plus added practical Intellect weight floors for Enhancement Shaman & Retribution Paladin ST/AoE and Spell Power scaling for Enhancement Leveling.

### Fixed
- **Zero-Lag Incremental Gear to Get Scanner (Pre-BiS / 60 BiS Performance):** Replaced the synchronous full-bracket rescan loop in **Gear to Get** with a time-sliced incremental scanner (`<= 4ms` per frame). Each item is now scored at most once per query instead of re-scoring the entire 52–60 bracket every 1.2 seconds, uncached items load in polite batches of 25 (with clean 4.5s dead-ID timeouts so the loading counter counts down smoothly), **Pre-BiS** skips Raid items upfront, and background scanning pauses immediately when you leave the tab or close GearSim.
- **Temporary Equip Procs & Pure Spell Damage Parsing:** Fixed two `StatExtractor.lua` parser bugs — conditional/temporary `Equip:` procs (such as **Argent Defender**'s *"50% block for 10 sec"*) are no longer scored as permanent passive stats, and WoW Forever's pure Spell Damage lines (*"Increases damage done by magical spells and effects by up to X"*) no longer show a duplicate `* Losing:` unparsed-effect warning.

## [1.1.0] — 2026-12-18

### Added
- **Classic Bank Tracking & Live Bank Slot Overlays (`Vault.lua`):** Automatically snapshots your Classic bank (main 28 slots + bank bags) whenever you visit a banker and highlights upgrades directly on open bank slots with emerald (equippable now), amber (higher-level), violet (off-spec), and set-break indicators.
- **Upgrades Card Tab Bar (Bags | Bank | Alts):** Replaced the single bag list on the **Gear** tab with a sleek underline tab bar showing live emerald upgrade counts across **Bags**, **Bank**, and **Alts** (unbound BoE gear held in any same-realm, same-faction alt's bags or bank — including bank mules).
- **Character Switcher & Alt Snapshot Inspector:** Once 2 or more characters on your realm are cached, a compact **Character Switcher** appears at the top of the sidebar with a scrollable 2-line popover showing each alt's class, level, spec, and bank scan age. Inspect any alt's Paperdoll (with a centered Alt Identity Emblem over their Spec Talent Art), Readiness Bar, Bags/Bank/Alts upgrades, **Gear to Get**, and frozen read-only **Stat Weights**. Automatically resets back to your logged-in character when closing GearSim (or on right-click).
- **Opt-In Alt Upgrades in Tooltips & Per-Alt Filter (Settings):** Added an **Alt Vault & Tooltip Tracking** card in **Settings** with an opt-in **Show Alt Upgrades in Tooltips (Unbound BoEs)** toggle (default OFF) and per-character **Track Tips: ON / OFF** switches (characters under Level 10 default to OFF so bank mules stay quiet in tooltips while still sharing their BoEs to **Gear → Alts**), plus a quick remove button for deleted alts.
- **Already-Owned Badges in Gear to Get:** Recommended upgrades already sitting in your bank or as an unbound BoE on an alt now display a clean **[In Bank]** or **[On AltName]** badge.

### Updated
- **WoW Forever 1.60.1.71542 Database Sync (wowsims/forever v1.0.92 + QuestieDB):** Refreshed **GearDB** (5,638 items) and **EnchantDB** (188 scorable enchants, updated for the new upstream `unitStats` schema) with the latest WoW Forever hotfixes, raid loot, and Shaman relics through December 18, 2026.

## [1.0.3] — 2026-12-17

### Updated
- **WoW Forever 1.60.1.71427 Database Sync (wowsims/forever v1.0.82 + QuestieDB):** Refreshed **GearDB** and **EnchantDB** with the latest WoW Forever hotfixes through December 17, 2026 — expanding **Gear to Get** by 305 newly indexed items (5,626 total across Dungeons, Raids, Quests, Crafting, and Vendors).
- **Warrior ST & AoE Calibration (v1.0.82):** Recalibrated Level 60 Arms and Fury Warrior stat weights against `wowsimcli` v1.0.82 following the December 15 Mortal Strike (150% weapon damage) and Spearing Strike changes (higher Crit, Agility, Haste, and 2H Weapon DPS scaling).

## [1.0.2] — 2026-12-17

### Fixed
- **Quest Upgrades Missing in Upgrades Only Mode:** Fixed a bug where quest rewards whose pickup level falls inside your level band (e.g. Staff of Westfall: Quest Lvl 22, Pickup Lvl 14+ inside Lvl 4–16) were only scanned in **All (By Score)** mode and skipped in **Upgrades Only** mode. Both modes and the **All Zones** dropdown now consistently include quests by pickup level.
- **Detail Header Wording:** Changed the score heading in **All (By Score)** mode from *"BRACKET BiS SCORE"* to *"ITEM SCORE"* outside of BG Brackets.

## [1.0.1] — 2026-12-16

### Added
- **Compact Tooltip Mode (Default) with Configurable Expand Key (Alt / Shift / Ctrl) & Plain-English Takeaway:** Hovering items now shows a clean summary (verdict, plain-English trade-off like *"More damage, less survivability"*, and critical alerts) — hold **Alt** (configurable in Settings, or switch to always-Detailed) to expand the full stat breakdown in place.
- **Cross-Mode Upgrades in Tooltip:** Automatically surfaces an *"Other modes:"* line whenever an item is an upgrade for another mode (e.g., slightly worse in Leveling, but a big upgrade in Single Target & AoE).
- **Upgrade Sell Guard (Default ON) & Optional Unbound BoE Guard (Default OFF):** Zero-taint merchant protection that blocks right-click selling of main-spec, higher-level, or tracked off-spec bag upgrades — plus an optional rarity-filtered setting (Off / Uncommon+ / Rare+ / Epic+) to also guard unbound BoE items meant for the Auction House.
- **Off-Spec / Secondary-Spec Bag Tracking:** Choose a secondary spec (or PvP / Any Other Spec) per character in Settings to highlight off-spec bag upgrades with a subtle violet border & arrow and protect them with Sell Guard.
- **What's New / Changelog Modal:** Non-invasive, theme-aware version history viewer accessible anytime via the sidebar **What's New** button (with a subtle NEW indicator after updates), the Guide tab, or `/gsf whatsnew`.
- **Passive Vendor Price / Honor / BG Mark Scanner & Background Sync:** Automatically records real gold, Honor, and BG Mark costs whenever you open a merchant (normalizing for Reputation & PvP Rank discounts), displays them in **Gear to Get**, and silently shares discoveries with guild/party/raid peers (toggleable in Settings).
- **13 Built-In Niche Weight Presets:** Added curated niche weight presets across all 9 classes (Fury-Prot DW Tank, 2H Glass Cannon, Shockadin, AoE Prot Farm, Shaman Tank, Spellhance, Smite DPS, AoE Blizzard Farm, PoM Pyro Burst, Drain Tank, Melee Survival, Hemo/Burst PvP, and HotW Hybrid) inside **Stat Weights → Presets** — keeping the Spec dropdown pure and Readiness curves accurate.
- **Tiered Quest Zone Filter (Gear to Get):** Selecting **Quests** now reveals an **All Zones** dropdown listing your faction's quest zones in the active level bracket (sorted by level tier with live upgrade counts, including 0-upgrade zones).

### Improved
- **Player Set-Bonus Break Warnings:** Equipped 2pc+ set-bonus breaks now show a **[breaks set]** tag right on the tooltip verdict line (matching PartySync) and a subtle yellow **!** corner pip on bag upgrade icons.
- **Expanded Party Upgrades:** Holding your expand key (**Alt**) also displays each teammate's secondary mode delta (ST / AoE) inline while keeping the default view strictly 1 line per teammate.

### Fixed
- **Relic Slot (Totem / Libram / Idol) Readiness:** Excluded class Relics (which grant spell-specific effects rather than raw stats) from the raw-stat Readiness benchmark so Shamans, Paladins, and Druids no longer receive a false 0% Ranged/Wand penalty, and updated Slot 18 labels to be class-aware (Totem / Libram / Idol / Wand / Ranged).
- **Window Layering (Z-Fighting):** Enabled top-level frame layering on GearSim Forever windows so they no longer interleave with other open addon windows.
- **Gear to Get Empty Details & BG Bracket Clarity:** Replaced the misleading *"Click any item on the left..."* text when zero items match filters, hid **BG Bracket** outside PvP mode, and clarified **Upgrades Only** / **All (By Score)**.

## [1.0.0] — 2026-12-13

Initial public release for **World of Warcraft: Forever** (`Interface: 16001`).

### Highlights
- **Transparent Gear Scoring Engine:** Weighted stat diffs, dynamic Hit Cap & Tank 440 Defense alerts, 2pc+ Set-Bonus protection, Base Stats Only enchant stripping, timed On-Use averaging, and curated iconic Proc estimates (`[Est. Proc]`).
- **WoWSims Forever Calibration:** 16 Level 60 DPS/Tank specs calibrated directly against `wowsims/forever` (`v1.0.45`), plus tuned Leveling, Healing, and PvP/Twink weights and 1-click Raid Resist presets (Fire/Nature/Frost/Shadow).
- **Smart Weapon Pairing & Exact-Slot Equip:** Compares 1H+OH / Dual-Wield vs. 2H automatically using equipped + bag partners, and equips directly into the exact target slot(s).
- **Dynamic Enchant System (`EnchantDB.lua`):** 188 scorable Classic & Forever enchants with live unstripped slot detection, hoverable & Shift-clickable Best/Budget enchant links, inline stat previews, class & school filtering, separate unreleased-enchant toggle, and toggleable violet/amber `E` paperdoll markers.
- **Gear to Get & `Where to Go?` (`GearDB.lua`):** 5,311 named items, 100% exact Classic + Forever quest levels, quest chain tracking with live log/completion status, native Blizzard Map Pins + 3D SuperTrack waypoints, `[Low Drop]` trash/world drop callouts, dungeon sub-filter, Wishlist, and Twink/PvP BiS brackets (`18–19` through `60`).
- **1–60 Gear Readiness Scale:** Private, spec-normalized leveling & Dual PvP (Open-World + BG Bracket) readiness bar with interactive 7-milestone modal and lagging-slot quick jumps.
- **PartySync Inspector:** Polite out-of-combat party gear & spec detection with `UNIT_INVENTORY_CHANGED` dungeon loot re-inspects, `[breaks set]` warnings, manual spec override, and `>> Party Upgrades <<` on tooltips & Group Loot Rolls.
- **Native Overlays & 6 Live UI Themes:** Emerald (now) & Amber (higher-level) bag upgrade borders/arrows, clean icon-only quest reward upgrade & highest-vendor-value badges, native Character Sheet side tab, draggable Minimap button, and 6 themes including a dynamic 9-Class Warcraft aesthetic theme.
