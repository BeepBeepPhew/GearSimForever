-- GearSimForever: Non-invasive "What's New" & Version Changelog Modal (Theme-aware)
local _, GSF = ...

GSF.UI = GSF.UI or {}
local UI = GSF.UI

-- Structured release notes (newest first)
GSF.CHANGELOG = {
    {
        version = "1.3.3",
        date    = "2026-12-31",
        summary = "WoWSims Forever v1.0.177 weight recalibration (Warrior P1 BiS/APLs, Enhancement & Elemental Shaman, BM Hunter, Fire Mage, Prot Paladin), Rogue Assassination/Combat/Subtlety calibration fix, and QuestieDB v1.1.20 sync.",
        sections = {
            {
                heading = "Improved",
                color   = "38d6e8",
                items   = {
                    "Warrior P1 BiS, APL & Sweeping Strikes Recalibration: Recalibrated Fury Warrior (ST & AoE), Arms Warrior (ST Haste 21.1 to 14.7 & cleaner AoE cleave ratios), 2H Fury (Haste 18.1 to 21.0), and Dungeon Fury / Arms presets against WoWSims Forever v1.0.177.",
                    "Shaman (Enhancement & Elemental): Updated Enhancement Shaman for Windshaper Skyborne & new P1 gear (ST Haste 29.7 to 33.1, AoE Crit 52.7 to 55.0 & Haste 29.1 to 31.7) and Elemental Shaman for its updated Chain Lightning rotation (ST Haste 15.3 to 11.6).",
                    "Full-Sweep Alignments & QuestieDB v1.1.20 Sync: Refined Beast Mastery Hunter (ST Haste 27.5 to 24.4), Fire / Arcane / Frost Mage, Protection & Retribution Paladin (plus Shockadin), Survival AoE, Balance Druid, Shadow Priest, and Warlock, plus updated GearDB (6,107 items) with QuestieDB v1.1.20 quest-chain fixes (Open Season & Dawn's Gambit).",
                },
            },
            {
                heading = "Fixed",
                color   = "ffd147",
                items   = {
                    "Rogue Calibration (Assassination, Combat & Subtlety): Fixed a zero-talent calibration harness bug and aligned Assassination (Crit 22.5 to 28.3, Haste 15.7 to 19.3, AGI 1.95 to 2.06), Combat (AGI 2.25 to 1.96, Crit 22.0 to 23.8), and Subtlety (Crit 20.8 to 22.8, Haste 11.1 to 14.3) to official WoWSims Forever v1.0.177 EP weights.",
                },
            },
        },
    },
    {
        version = "1.3.2",
        date    = "2026-12-26",
        summary = "WoWSims Forever v1.0.146 pet-Haste weight recalibration, Phase 1 Raid filter fix (Hyjal Summit & Barrow Deeps), and Arcanum of Rapidity / enchant pseudo-stat support.",
        sections = {
            {
                heading = "Improved",
                color   = "38d6e8",
                items   = {
                    "WoWSims Forever v1.0.146 Weight Recalibration (Pet Item-Haste & Full Sweep): Recalibrated 180s ST and 45s 3-target AoE weights for Beast Mastery, Marksmanship, Survival Melee, Survival Weave, and Melee Survival Hunter, Demonology & Destruction Warlock (pet item-Haste inheritance), Enhancement & Elemental Shaman, Retribution Paladin & Shockadin, Balance Druid, Shadow Priest, Fury/Arms Warrior AoE, Assassination Rogue, Arcane Mage, and Prot Paladin.",
                    "WoW Forever 1.60.1.71619 & QuestieDB v1.1.17 Sync: Updated GearDB (6,107 named items with Dec 25 hotfixes & Umbrinoth loot) and EnchantDB (196 scorable enchants).",
                },
            },
            {
                heading = "Fixed",
                color   = "ffd147",
                items   = {
                    "Phase 1 Raid Tagging in Pre-BiS & Raids Filters: Hyjal Summit (280 items) and The Barrow Deeps (143 items) are now properly tagged as Raids instead of Dungeons, keeping Phase 1 raid loot out of Pre-BiS and showing it under the Raids filter.",
                    "Arcanum of Rapidity & Enchant Pseudo-Stats: EnchantDB now extracts upstream pseudoStats with role-aware scoring — adding Arcanum of Rapidity (+1% melee/ranged/spell haste, caster BiS post-Dec 22), SAF-T Ultra Precision Scope (+2% Ranged Crit), Weapon Counterweight, Minor Haste, Arcanum of Protection, Cloak Dodge, Shield Lesser Block & Critical Strike, and ZG/Naxx Hit/Crit/Dodge bonuses.",
                },
            },
        },
    },
    {
        version = "1.3.1",
        date    = "2026-12-24",
        summary = "WoWSims Forever v1.0.138 stat-weight recalibration for Warrior, Mage, and Warlock (plus 2H Fury, Frostfire Bolt & SM/Ruin presets) and QuestieDB quest-chain sync.",
        sections = {
            {
                heading = "Improved",
                color   = "38d6e8",
                items   = {
                    "WoWSims Forever v1.0.138 Weight Recalibration: Recalibrated Fury & Arms Warrior (post swing-timer reset fix), Arcane/Fire/Frost Mage, Affliction/Demonology/Destruction Warlock (against refreshed upstream builds & gear sets), and the 2H Fury, Frostfire Bolt, and SM / Ruin presets.",
                    "QuestieDB Quest Chain Sync: Updated GearDB with the latest QuestieDB Forever quest-chain data (772 quest chains across 6,105 named items).",
                },
            },
        },
    },
    {
        version = "1.3.0",
        date    = "2026-12-24",
        summary = "Hardcore (HC Mode) & Self-Found ruleset ready for Feb 4, EHP/TTK-calibrated PvP weights, 15 new PvE/PvP presets with editable descriptions, live C_Traits respec detection, and GearDB v1.0.135 sync (6,105 items).",
        sections = {
            {
                heading = "Added",
                color   = "38f294",
                items   = {
                    "Hardcore Permadeath Ruleset (HC Mode): Auto-detecting HC Mode in Settings (or /gsf hc) with a compact top-bar Skull indicator, deactivation warning popup, Monte Carlo survival weights, [HC Risk] Glass-Cannon tooltip alerts, disabled BG/Twink filtering (Mak'gora / PvP), and 24h sub-60 dungeon quest priority.",
                    "Self-Found Mode: Auto-detecting Self-Found toggle in Settings (or /gsf sf) that enforces own-profession crafting, hides AH-only World Drops, and disables Alt BoE mail transfers.",
                    "Editable Preset Descriptions: New themed Save Weight Preset modal with an editable Description field (pre-filled when cloning built-in or saved presets), shown on hover and in the Why Weights card.",
                    "15 New Calibrated Presets (33 Total): Added Dungeon Unbuffed, 5-min Raid Progression, Tank EHP, and dedicated PvP Burst/Survival presets across Warrior, Mage, Hunter, Priest, Paladin, Warlock, Shaman, and Druid.",
                },
            },
            {
                heading = "Improved",
                color   = "38d6e8",
                items   = {
                    "EHP/TTK-Calibrated PvP Weights: Upgraded PvP / Twink Stamina, Armor, Crit, and Haste curves from 12s burst + survivability modeling while trimming PvE Spirit/MP5 sustain.",
                    "WoWSims Forever v1.0.135 Sync & Recalibration: Expanded GearDB to 6,105 named items (+340 new items including Nythus, Sonya's cache, and Umbrinoth loot) and recalibrated Retribution Paladin, Shockadin, Enhancement & Elemental Shaman, and Shadow Priest against v1.0.135 P1 BiS sims.",
                },
            },
            {
                heading = "Fixed",
                color   = "f2c94c",
                items   = {
                    "Live Respec & Dual-Spec Detection: Registered WoW Forever's C_Traits talent/spec events with debouncing so respecs and Dual-Spec swaps immediately refresh your spec, weights, tooltips, and overlays without /reload.",
                },
            },
        },
    },
    {
        version = "1.2.1",
        date    = "2026-12-21",
        summary = "Full 28-spec WoWSims Forever v1.0.110 calibration sweep (Protection Warrior tank sim + Warlock/Shaman/Hunter/Mage/Priest/Druid alignments) and 3 new Forever presets.",
        sections = {
            {
                heading = "Added",
                color   = "38f294",
                items   = {
                    "3 New Calibrated Forever Presets (Stat Weights -> Presets): Added 2H Fury (Slam / WW) for Warriors, Frostfire Bolt for Mages, and SM / Ruin for Warlocks (18 built-in presets total).",
                },
            },
            {
                heading = "Improved",
                color   = "38d6e8",
                items   = {
                    "Protection Warrior Tank Calibration: Calibrated ST & AoE against WoWSims Forever v1.0.110 tank sims (TPS + DTPS) — added missing Haste (8.0 ST / 11.0 AoE) and bumped Strength (1.60 ST / 1.75 AoE) for AP + Shield Slam Block Value.",
                    "Full 28-Spec v1.0.110 Alignment: Refined Warlock (Affliction/Demo/Destro), Elemental & Enhancement Shaman, BM/MM/Survival Hunter, Arcane/Fire/Frost Mage, Shadow Priest, and Balance Druid against 180s buffed ST + 45s AoE sims.",
                },
            },
        },
    },
    {
        version = "1.2.0",
        date    = "2026-12-21",
        summary = "WoWSims Forever v1.0.110 major calibration overhaul: Feral Cat/Bear Weapon DPS & official EPs, Retribution Paladin & Shockadin, fully buffed Mage, all 4 Healer specs, and Survival Weave Hunter preset.",
        sections = {
            {
                heading = "Added",
                color   = "38f294",
                items   = {
                    "Survival Weave Hunter Preset (Stat Weights -> Presets): New WoWSims-calibrated melee-ranged weave Hunter build alongside a refreshed Shockadin (Holy Shock) preset.",
                },
            },
            {
                heading = "Improved",
                color   = "38d6e8",
                items   = {
                    "Feral Druid Weapon DPS & Official EP Calibration: Feral Cat and Bear now score Main-Hand Weapon DPS (matching WoW Forever Feral AP scaling) with weights from official WoWSims Forever Feral EP tables.",
                    "Retribution Paladin (Unsealed Wrath) Recalibration: Updated ST & AoE weights to reflect WoW Forever's Spell-Power-heavy Retribution hybrid scaling (SP 2.95 ST / 3.50 AoE).",
                    "Fully Buffed Mage Recalibration: Re-calibrated Arcane, Fire, and Frost Mage with full raid buffs + mana consumables (180s ST, 45s AoE).",
                    "Healer Weight Overhaul: Calibrated Discipline & Holy Priest from official WoWSims Forever EP tables and aligned Holy Paladin, Resto Shaman, and Resto Druid (fixing over-weighted Haste and MP5 vs. Healing Power).",
                },
            },
        },
    },
    {
        version = "1.1.4",
        date    = "2026-12-20",
        summary = "OOM-cliff stat weight fixes for Hunter AoE (BM/MM/Survival), Mage (Arcane/Fire/Frost ST & AoE), Destruction Warlock AoE, and Elemental/Enhancement Shaman AoE.",
        sections = {
            {
                heading = "Fixed",
                color   = "38f294",
                items   = {
                    "Hunter Weight Calibration & AoE Intellect Fix (BM, MM & Survival): Recalibrated AoE INT against 45s-90s pulls (BM 3.41 -> 1.10, MM 2.32 -> 1.30), aligned BM ST Crit (43.8 -> 35.0) & INT (1.32 -> 1.00), and updated Survival Melee Agility/Haste/AoE Hit & Crit while keeping SP = 1.10.",
                    "Mage, Warlock, Shaman & Balance Druid Weight Corrections: Fixed 180s OOM-cliff artifacts across Arcane/Fire/Frost Mage (ST & AoE), Destruction Warlock (ST Crit 7.0 -> 9.0, AoE MP5 1.34 -> 0.20), Elemental Shaman AoE (MP5 1.07 -> 0.35), Enhancement Shaman AoE (SP 3.82 -> 2.05), and Balance Druid ST (Crit 8.7 -> 10.2).",
                    "Higher-Level Off-Spec Badge & Sell Guard: Fixed a bug where higher-level items that were downgrades for your active mode skipped tracked Off-Spec checks in Bags/Bank and Upgrade Sell Guard.",
                },
            },
            {
                heading = "Updated",
                color   = "38d6e8",
                items   = {
                    "WoWSims Forever v1.0.107 Sync Check: Verified GearDB (5,765 items) and EnchantDB (188 enchants) against wowsims/forever v1.0.107.",
                },
            },
        },
    },
    {
        version = "1.1.3",
        date    = "2026-12-20",
        summary = "Dynamic Set Bonus scoring, Leveling sustain rebalance, Mage AoE Leveling preset, Alt Tooltip Level Window, and WoWSims Forever v1.0.106 DB sync.",
        sections = {
            {
                heading = "Added",
                color   = "38f294",
                items   = {
                    "Dynamic Set Bonus Scoring: Automatically parses and scores passive (N) Set: stat bonuses whenever equipping or replacing a set piece activates or breaks a threshold (1 -> 2, 2 -> 1, etc.), while still flagging non-stat/proc set bonuses with [breaks set].",
                    "Alt Tooltip Upgrade Level Window (Settings -> Alt Vault & Tooltip Tracking): Configurable level lookahead (Now (+0) / +5 / +8 / +12 / Any Level; default +8 Levels) so high-level BoEs don't spam low-level alts, with muted [Lvl X] tags for future-level BoEs.",
                    "Mage AoE Leveling (Blizzard) Preset: New 1-click Stat Weights -> Presets build for Mages targeting Leveling mode (Intellect, Stamina, Spirit, MP5, Armor, and Wand DPS).",
                    "Level 50+ Pre-BiS Tip Badge: Subtle amber '!' badge on the header Mode dropdown for Level 50-59 characters in Leveling mode (Left-Click switches to Single Target for Pre-BiS prep; Right-Click dismisses).",
                },
            },
            {
                heading = "Improved",
                color   = "38d6e8",
                items   = {
                    "Leveling Sustain vs. Survivability Rebalance: Spirit now leads for Priest leveling, Intellect/Spirit beat Stamina for ranged BM/MM Hunter, missing Spirit/MP5/Int sustain stats were filled in across Mage/Paladin/Shaman/Druid/Rogue, and Prot Warrior/Paladin Leveling trimmed Armor (0.12 -> 0.07) while bumping Defense (1.40 -> 1.70).",
                    "Pre-BiS Hit Cap & Wider Default Gear to Get Range: ST and AoE modes now use the full raid Hit Cap at Level 50-59 (Leveling stays 5%), and default My Level (-/+) range widened to -12 / +6 so strong lower-level dungeon blues remain visible.",
                },
            },
            {
                heading = "Updated",
                color   = "38d6e8",
                items   = {
                    "WoWSims Forever v1.0.106 Database Sync: Refreshed GearDB (5,765 items, +119 items including Council of Thorns raid loot, tier set boss token mappings, and latest item hotfixes).",
                },
            },
        },
    },
    {
        version = "1.1.2",
        date    = "2026-12-19",
        summary = "Off-spec upgrades in Gear -> Bags & Bank, live Mode & Weight Rationale card + Guide breakdown, and WoWSims Forever v1.0.100 sync.",
        sections = {
            {
                heading = "Added",
                color   = "38f294",
                items   = {
                    "Live Mode & Weight Rationale Card + Guide Breakdown (Stat Weights & Guide): Role-aware card at the bottom of Stat Weights showing your active mode's top weighted focus stats, Hit Cap, and explanation live as you switch modes, plus a 'Mode Guide >' button linking to a full 4-mode breakdown in the Guide tab.",
                },
            },
            {
                heading = "Improved",
                color   = "38d6e8",
                items   = {
                    "Off-Spec Upgrades in Gear -> Bags & Bank: When Off-Spec Tracking is enabled in Settings, tracked off-spec upgrades in your bags and Classic bank now appear in the Gear -> Bags and Gear -> Bank lists (sorted below main-spec upgrades) with a violet [Spec] tag, violet point delta, subtle violet row border, and full off-spec stat breakdown in What Changes & Why. Tabs with only off-spec upgrades highlight in violet while keeping main-spec badges and paperdoll dots strictly main-spec.",
                },
            },
            {
                heading = "Updated",
                color   = "38d6e8",
                items   = {
                    "WoWSims Forever v1.0.100 Sync & Prot Paladin Weight Overhaul: Refreshed GearDB (5,646 items, +8 new Umbrinoth, Valdrus Blackthorne, and Council of Thorns drops), updated Enhancement Shaman ST/AoE weights, and overhauled Protection Paladin ST/AoE/Leveling weights (restored missing Weapon DPS, AP, and AoE Dodge/Parry, expanded Leveling tank stats, and balanced threat vs. mitigation).",
                },
            },
            {
                heading = "Fixed",
                color   = "ffd147",
                items   = {
                    "Built-In Weight Presets & Leveling Profile Gaps: Fixed dead stat keys (Defense, Block %, Block Value, Weapon DPS) across 7 built-in Stat Weights -> Presets builds (Fury-Prot, 2H Glass Cannon, AoE Prot Farm, Shaman Tank, Spellhance, Melee Survival, Hemo / Burst PvP) and filled in missing Leveling weights for Prot Warrior, Feral Bear, Ret Paladin, and Resto Druid.",
                    "Tooltip Takeaway & Modal Polish: Fixed the plain-English tooltip takeaway line to properly count Weapon DPS, Defense, Block %, Block Value, and Procs, and clamped the Readiness Scale and Import/Export modals cleanly to the screen.",
                },
            },
        },
    },
    {
        version = "1.1.1",
        date    = "2026-12-18",
        summary = "Zero-lag incremental Pre-BiS / Gear to Get scanner and same-faction filtering by default for the Character Switcher & Alt Vault.",
        sections = {
            {
                heading = "Improved",
                color   = "38d6e8",
                items   = {
                    "Faction-Filtered Character Switcher & Alt Vault: Both the Character Switcher and Settings -> Alt Vault & Tooltip Tracking now show same-faction characters only by default. Added an opt-in 'Show Opposite-Faction Alts in Switcher & List' toggle (default OFF) with [A]/[H] faction badges while keeping BoE pulling and tooltip alerts strictly same-faction.",
                    "Full WoWSims Forever v1.0.92 Weight Recalibration: Updated Level 60 ST & AoE stat weights across all calibrated DPS/Tank specs against wowsimcli v1.0.92 (Mage hotfixes, Elemental & Enhancement Shaman, Hunter, Warlock, Shadow Priest, Balance Druid, Rogue, and Prot Paladin), plus practical Intellect floors for Enhancement Shaman & Retribution Paladin ST/AoE.",
                },
            },
            {
                heading = "Fixed",
                color   = "ffd147",
                items   = {
                    "Zero-Lag Incremental Gear to Get Scanner (Pre-BiS / 60 BiS): Replaced the synchronous full-bracket rescan with a time-sliced incremental scanner (<= 4ms per frame). Items are scored once per query instead of re-scoring the whole 52-60 bracket every 1.2s, uncached items batch in 25s with smooth countdowns, Pre-BiS skips Raid items upfront, and scanning pauses immediately when closing GearSim.",
                    "Temporary Equip Procs & Pure Spell Damage Parsing: Conditional/timed Equip procs (such as Argent Defender's temporary 50% block proc) are no longer scored as permanent passive stats, and WoW Forever pure Spell Damage lines no longer show a duplicate '* Losing:' warning.",
                },
            },
        },
    },
    {
        version = "1.1.0",
        date    = "2026-12-18",
        summary = "Classic Bank tracking, Alt Vault (BoE Pull & opt-in Tooltip Push), Character Switcher, and WoW Forever 1.60.1.71542 DB sync.",
        sections = {
            {
                heading = "Added",
                color   = "38f294",
                items   = {
                    "Classic Bank Tracking & Live Bank Slot Overlays: Automatically snapshots your bank when visiting a banker and shows emerald (now), amber (higher-level), violet (off-spec), and set-break arrows on open bank slots.",
                    "Upgrades Card Tab Bar (Bags | Bank | Alts): Sleek underline tabs on the Gear tab with live emerald upgrade counts across Bags, Bank, and Alts (unbound BoEs on same-realm, same-faction alts — including bank mules).",
                    "Character Switcher & Alt Snapshot Inspector: Top-of-sidebar switcher with a scrollable popover to inspect any cached alt's Paperdoll (with Alt Identity Emblem & Spec Talent Art), Readiness, Bags/Bank, Gear to Get, and frozen Stat Weights. Auto-resets to your current character when you close GearSim.",
                    "Opt-In Alt Upgrades in Tooltips & Per-Alt Tracking: Configure in Settings -> Alt Vault & Tooltip Tracking (default OFF). Choose exactly which alts get tooltip alerts — unchecked bank mules stay quiet in tooltips while still sharing their BoEs in Gear -> Alts.",
                    "Owned Badges in Gear to Get: Items already in your bank or held as an unbound BoE on an alt now show [In Bank] or [On AltName].",
                },
            },
            {
                heading = "Updated",
                color   = "38d6e8",
                items   = {
                    "WoW Forever 1.60.1.71542 Database Sync (wowsims/forever v1.0.92 + QuestieDB): Updated GearDB (5,638 items) and EnchantDB (188 scorable enchants) with the latest WoW Forever hotfixes, raid loot, and Shaman relics.",
                },
            },
        },
    },
    {
        version = "1.0.3",
        date    = "2026-12-17",
        summary = "Database refresh synced with WoW Forever 1.60.1.71427 hotfixes (wowsims/forever v1.0.82 + QuestieDB).",
        sections = {
            {
                heading = "Updated",
                color   = "38d6e8",
                items   = {
                    "WoW Forever Database Sync (v1.0.82): Refreshed GearDB and EnchantDB with the latest WoW Forever hotfixes through Dec 17, 2026 — adding 305 newly indexed items (5,626 total) across Dungeons, Raids, Quests, Crafting, and Vendors.",
                    "Warrior ST & AoE Calibration (v1.0.82): Recalibrated Level 60 Arms and Fury Warrior stat weights for the Dec 15 Mortal Strike (150% weapon damage) and Spearing Strike patch.",
                },
            },
        },
    },
    {
        version = "1.0.2",
        date    = "2026-12-17",
        summary = "Fixes quest pickup-level scanning in Upgrades Only mode and cleans up release packaging.",
        sections = {
            {
                heading = "Fixed",
                color   = "ffd147",
                items   = {
                    "Quest Upgrades Missing in Upgrades Only Mode: Quest rewards whose exact pickup level falls inside your active level band (such as Staff of Westfall: Quest Lvl 22, Pickup 14+ inside Lvl 4-16) now appear consistently in both Upgrades Only and All (By Score) modes, as well as the All Zones dropdown.",
                    "Detail Header Wording: Updated the score heading in All (By Score) mode from 'BRACKET BiS SCORE' to 'ITEM SCORE' outside of BG Brackets.",
                },
            },
        },
    },
    {
        version = "1.0.1",
        date    = "2026-12-16",
        summary = "Quality-of-life protections, off-spec bag tracking, set-bonus warnings, and an in-game changelog.",
        sections = {
            {
                heading = "Added",
                color   = "38f294",
                items   = {
                    "Compact Tooltip Mode (Default) + Configurable Expand Key (Alt / Shift / Ctrl): Clean, easy-to-read item tooltips with a plain-English takeaway ('More damage, less survivability' / 'Stronger across the board'). Hold Alt (configurable in Settings, or pick Detailed) to expand full stat math live.",
                    "Cross-Mode Upgrades in Tooltip: Automatically shows an 'Other modes:' line when an item is an upgrade for another mode (e.g. Leveling vs Single Target / AoE / PvP).",
                    "Upgrade Sell Guard (Default ON) + Optional Unbound BoE Guard (Default OFF): Zero-taint merchant protection that blocks right-click selling of bag upgrades — plus a rarity filter in Settings (Off / Uncommon+ / Rare+ / Epic+) to protect unbound BoEs for the Auction House.",
                    "Off-Spec / Secondary-Spec Bag Tracking: Pick a secondary spec (or PvP / Any Other Spec) per character in Settings to highlight off-spec bag upgrades with a subtle violet border & arrow.",
                    "What's New Viewer: Non-invasive in-game changelog accessible anytime via the sidebar button, Guide tab, or /gsf whatsnew.",
                    "Passive Vendor Price / Honor / BG Mark Scanner & Background Sync: Automatically records real merchant gold, Honor, and BG Mark costs (normalized for Reputation & PvP Rank discounts), displays them in Gear to Get, and silently syncs with guild/party/raid peers.",
                    "13 Built-In Niche Weight Presets: Curated builds across all 9 classes (Fury-Prot, 2H Glass Cannon, Shockadin, AoE Prot Farm, Shaman Tank, Spellhance, Smite DPS, AoE Blizzard Farm, PoM Pyro, Drain Tank, Melee Survival, Hemo PvP, HotW Hybrid) inside Stat Weights -> Presets.",
                    "Tiered Quest Zone Filter: Clicking Quests in Gear to Get now shows an All Zones dropdown scoped to your faction and active level bracket, sorted by level tier with live upgrade counts.",
                },
            },
            {
                heading = "Improved",
                color   = "38d6e8",
                items   = {
                    "Player Set-Bonus Break Warnings: Equipped 2pc+ set-bonus breaks now show a yellow [breaks set] tag right on your tooltip verdict line (matching PartySync) and a subtle '!' corner badge on bag upgrade slots.",
                    "Clearer UI Labels & Tooltips: Added Mode/Spec header tooltips, clarified BG Bracket filter ('BG Bracket: Off'), and improved empty-state messages in Gear to Get.",
                },
            },
            {
                heading = "Fixed",
                color   = "ffd147",
                items   = {
                    "Relic Slot (Totem / Libram / Idol) Readiness: Excluded spell-specific class Relics from the raw-stat Readiness benchmark so Shamans, Paladins, and Druids no longer get a false 0% 'Ranged / Wand' penalty.",
                    "Window Layering (Z-Fighting): Enabled SetToplevel on GearSim Forever frames so they never interleave with other open addon windows.",
                },
            },
        },
    },
    {
        version = "1.0.0",
        date    = "2026-12-13",
        summary = "Initial public release for World of Warcraft: Forever (Interface 16001).",
        sections = {
            {
                heading = "Highlights",
                color   = "38f294",
                items   = {
                    "Transparent Gear Scoring Engine with weighted stat diffs, dynamic Hit Cap & Tank 440 Defense alerts, 2pc+ Set-Bonus protection, Base Stats Only enchant stripping, timed On-Use averaging, and curated Proc estimates.",
                    "WoWSims Forever Calibration: 16 Level 60 DPS/Tank specs calibrated against wowsims/forever (v1.0.45), plus tuned Leveling, Healing, PvP/Twink weights, and 1-click Raid Resist presets.",
                    "Smart Weapon Pairing & Exact-Slot Equip: Automatically compares 1H+OH / Dual-Wield vs. 2H using equipped + bag partners.",
                    "Dynamic Enchant System (188 Classic & Forever enchants) with live slot detection, Best/Budget hoverable links, and toggleable violet/amber 'E' paperdoll markers.",
                    "Gear to Get & Where to Go? (5,311 named items): exact Classic + Forever quest levels, live quest chain tracking, native Blizzard Map Pins + 3D SuperTrack waypoints, Wishlist, and Twink/PvP BiS brackets.",
                    "1-60 Gear Readiness Scale with interactive 7-milestone modal and Dual PvP Readiness (Open-World + BG Bracket).",
                    "PartySync Inspector: polite out-of-combat 5-man gear & spec detection with >> Party Upgrades << on tooltips and Group Loot Rolls.",
                    "Native Bag/Quest/Loot Overlays, Character Sheet side tab, draggable Minimap button, and 6 live UI themes including a dynamic 9-Class Warcraft theme.",
                },
            },
        },
    },
}

local GITHUB_URL = "https://github.com/BeepBeepPhew/GearSimForever"
local whatsNewFrame = nil
local selectedIdx = 1

function UI.HasUnreadWhatsNew()
    if not GearSimForeverDB then return false end
    return GearSimForeverDB.lastSeenVersion ~= GSF.VERSION
end

local function CountReleaseChanges(rel)
    local total = 0
    for _, sec in ipairs(rel.sections or {}) do
        total = total + #(sec.items or {})
    end
    return total
end

local function RenderSelectedVersion()
    if not whatsNewFrame then return end
    local f = whatsNewFrame
    local rel = GSF.CHANGELOG[selectedIdx] or GSF.CHANGELOG[1]
    if not rel then return end

    -- Update left version rail selection styling
    for idx, btn in ipairs(f.verButtons) do
        local isSel = (idx == selectedIdx)
        if isSel then
            btn:SetBackdropColor(GSF.COLORS.TAB_ACTIVE_BG[1], GSF.COLORS.TAB_ACTIVE_BG[2], GSF.COLORS.TAB_ACTIVE_BG[3], 0.96)
            btn:SetBackdropBorderColor(GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3], 0.95)
        else
            btn:SetBackdropColor(GSF.COLORS.BG_PANEL[1], GSF.COLORS.BG_PANEL[2], GSF.COLORS.BG_PANEL[3], 0.80)
            btn:SetBackdropBorderColor(GSF.COLORS.BORDER[1], GSF.COLORS.BORDER[2], GSF.COLORS.BORDER[3], 0.55)
        end
    end

    -- Clear old content widgets
    for _, fs in ipairs(f.contentLines) do
        fs:Hide()
    end
    for _, div in ipairs(f.contentDivs) do
        div:Hide()
    end

    local lineIdx = 0
    local divIdx = 0
    local y = -10
    local contentWidth = 408

    local function AddText(fontObj, text, xOff, padBottom)
        lineIdx = lineIdx + 1
        local fs = f.contentLines[lineIdx]
        if not fs then
            fs = f.scrollChild:CreateFontString(nil, "OVERLAY", fontObj)
            fs:SetJustifyH("LEFT")
            fs:SetWordWrap(true)
            f.contentLines[lineIdx] = fs
        end
        fs:SetFontObject(fontObj)
        fs:ClearAllPoints()
        fs:SetPoint("TOPLEFT", xOff or 12, y)
        fs:SetWidth(contentWidth - (xOff or 12))
        fs:SetText(text)
        fs:Show()
        local h = math.max(14, fs:GetStringHeight() or 16)
        y = y - h - (padBottom or 6)
    end

    local function AddDivider()
        divIdx = divIdx + 1
        local d = f.contentDivs[divIdx]
        if not d then
            d = f.scrollChild:CreateTexture(nil, "ARTWORK")
            d:SetHeight(1)
            f.contentDivs[divIdx] = d
        end
        d:ClearAllPoints()
        d:SetPoint("TOPLEFT", 12, y)
        d:SetPoint("TOPRIGHT", -12, y)
        d:SetColorTexture(GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3], 0.35)
        d:Show()
        y = y - 10
    end

    AddText("GameFontNormalLarge", GSF.ColorText("v" .. rel.version, GSF.COLORS.ACCENT_HEX)
        .. GSF.ColorText("   " .. (rel.date or ""), GSF.COLORS.MUTED_HEX), 12, 4)

    if rel.summary and rel.summary ~= "" then
        AddText("GameFontHighlightSmall", GSF.ColorText(rel.summary, GSF.COLORS.WHITE_HEX), 12, 10)
    end

    for _, sec in ipairs(rel.sections or {}) do
        AddDivider()
        local secHex = sec.color or GSF.COLORS.ACCENT_HEX
        AddText("GameFontNormal", GSF.ColorText(sec.heading or "Changes", secHex), 12, 6)
        for _, itemText in ipairs(sec.items or {}) do
            AddText("GameFontHighlightSmall",
                GSF.ColorText("•  ", secHex) .. GSF.ColorText(itemText, "e6ecf5"),
                18, 7)
        end
        y = y - 4
    end

    f.scrollChild:SetHeight(math.max(280, math.abs(y) + 18))
    f.scroll:SetVerticalScroll(0)

    -- Update Newer / Older buttons
    f.newerBtn:SetEnabled(selectedIdx > 1)
    f.newerBtn:SetAlpha(selectedIdx > 1 and 1 or 0.45)
    f.olderBtn:SetEnabled(selectedIdx < #GSF.CHANGELOG)
    f.olderBtn:SetAlpha(selectedIdx < #GSF.CHANGELOG and 1 or 0.45)
end

local function CreateWhatsNewFrame()
    if whatsNewFrame then return whatsNewFrame end

    local f = CreateFrame("Frame", "GearSimForeverWhatsNewFrame", UIParent, "BackdropTemplate")
    f:SetSize(660, 446)
    f:SetPoint("CENTER", 0, 20)
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    UI.StyleBox(f, nil, nil, "DARK")
    tinsert(UISpecialFrames, "GearSimForeverWhatsNewFrame")

    -- Top Header
    local top = CreateFrame("Frame", nil, f, "BackdropTemplate")
    top:SetPoint("TOPLEFT", 0, 0)
    top:SetPoint("TOPRIGHT", 0, 0)
    top:SetHeight(40)
    UI.StyleBox(top, nil, nil, "PANEL")

    local accent = top:CreateTexture(nil, "OVERLAY")
    accent:SetHeight(2)
    accent:SetPoint("TOPLEFT", 2, -1)
    accent:SetPoint("TOPRIGHT", -2, -1)
    accent:SetColorTexture(GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3], 0.95)
    f.topAccent = accent

    local title = top:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("LEFT", 14, 0)
    title:SetText(GSF.ColorText("What's New in GearSim Forever", GSF.COLORS.WHITE_HEX)
        .. GSF.ColorText("  v" .. GSF.VERSION, GSF.COLORS.ACCENT_HEX))
    f.titleText = title

    local closeTop = UI.CreateButton(top, 26, 24, "X", function() f:Hide() end)
    closeTop:SetPoint("RIGHT", -8, 0)

    -- Left Version Rail
    local rail = CreateFrame("Frame", nil, f, "BackdropTemplate")
    rail:SetPoint("TOPLEFT", 10, -48)
    rail:SetPoint("BOTTOMLEFT", 10, 46)
    rail:SetWidth(190)
    UI.StyleBox(rail, nil, nil, "PANEL")

    local totalChanges = 0
    for _, rel in ipairs(GSF.CHANGELOG) do
        totalChanges = totalChanges + CountReleaseChanges(rel)
    end
    local railHdr = rail:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    railHdr:SetPoint("TOPLEFT", 10, -10)
    railHdr:SetText(GSF.ColorText(string.format("%d version(s) • %d changes", #GSF.CHANGELOG, totalChanges), GSF.COLORS.MUTED_HEX))

    f.verButtons = {}
    for idx, rel in ipairs(GSF.CHANGELOG) do
        local btn = CreateFrame("Button", nil, rail, "BackdropTemplate")
        btn:SetSize(172, 34)
        btn:SetPoint("TOPLEFT", 9, -30 - ((idx - 1) * 38))
        UI.StyleBox(btn, GSF.COLORS.BG_PANEL, GSF.COLORS.BORDER, nil, true)

        local vTxt = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        vTxt:SetPoint("TOPLEFT", 8, -5)
        vTxt:SetText(GSF.ColorText("v" .. rel.version, GSF.COLORS.WHITE_HEX))

        local cTxt = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        cTxt:SetPoint("TOPRIGHT", -8, -5)
        cTxt:SetText(GSF.ColorText("(" .. CountReleaseChanges(rel) .. ")", GSF.COLORS.ACCENT_HEX))

        local dTxt = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        dTxt:SetPoint("BOTTOMLEFT", 8, 4)
        dTxt:SetText(GSF.ColorText(rel.date or "", GSF.COLORS.MUTED_HEX))

        btn:SetScript("OnClick", function()
            selectedIdx = idx
            RenderSelectedVersion()
        end)
        f.verButtons[idx] = btn
    end

    -- Right Scrollable Content Pane
    local contentBox = CreateFrame("Frame", nil, f, "BackdropTemplate")
    contentBox:SetPoint("TOPLEFT", rail, "TOPRIGHT", 10, 0)
    contentBox:SetPoint("BOTTOMRIGHT", -10, 46)
    UI.StyleBox(contentBox, nil, nil, "PANEL")

    local scroll = CreateFrame("ScrollFrame", nil, contentBox)
    scroll:SetPoint("TOPLEFT", 4, -6)
    scroll:SetPoint("BOTTOMRIGHT", -18, 6)
    scroll:EnableMouseWheel(true)
    scroll:SetClipsChildren(true)

    local scrollChild = CreateFrame("Frame", nil, scroll)
    scrollChild:SetSize(418, 300)
    scroll:SetScrollChild(scrollChild)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local cur = self:GetVerticalScroll()
        local maxS = math.max(0, (scrollChild:GetHeight() or 0) - self:GetHeight())
        self:SetVerticalScroll(math.max(0, math.min(maxS, cur - (delta * 30))))
    end)
    UI.AttachScrollbar(scroll, scrollChild, 8)

    f.scroll = scroll
    f.scrollChild = scrollChild
    f.contentLines = {}
    f.contentDivs = {}

    -- Bottom Footer (Newer/Older + Copyable GitHub URL + Close)
    local newerBtn = UI.CreateButton(f, 64, 24, "Newer", function()
        if selectedIdx > 1 then
            selectedIdx = selectedIdx - 1
            RenderSelectedVersion()
        end
    end)
    newerBtn:SetPoint("BOTTOMLEFT", 10, 12)
    f.newerBtn = newerBtn

    local olderBtn = UI.CreateButton(f, 64, 24, "Older", function()
        if selectedIdx < #GSF.CHANGELOG then
            selectedIdx = selectedIdx + 1
            RenderSelectedVersion()
        end
    end)
    olderBtn:SetPoint("LEFT", newerBtn, "RIGHT", 6, 0)
    f.olderBtn = olderBtn

    local ghLbl = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    ghLbl:SetPoint("LEFT", olderBtn, "RIGHT", 14, 0)
    ghLbl:SetText(GSF.ColorText("GitHub:", GSF.COLORS.MUTED_HEX))

    local ghBox = CreateFrame("EditBox", nil, f, "BackdropTemplate")
    ghBox:SetSize(286, 22)
    ghBox:SetPoint("LEFT", ghLbl, "RIGHT", 6, 0)
    ghBox:SetAutoFocus(false)
    ghBox:SetFontObject(GameFontHighlightSmall)
    ghBox:SetTextInsets(6, 6, 0, 0)
    UI.StyleBox(ghBox, nil, nil, "DARK")
    ghBox:SetText(GITHUB_URL)
    ghBox:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    ghBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    ghBox:SetScript("OnTextChanged", function(self, userInput)
        if userInput then
            self:SetText(GITHUB_URL)
            self:HighlightText()
        end
    end)
    f.ghBox = ghBox

    local closeBtn = UI.CreateButton(f, 68, 24, "Close", function() f:Hide() end)
    closeBtn:SetPoint("BOTTOMRIGHT", -10, 12)

    whatsNewFrame = f
    return f
end

function UI.ShowWhatsNew(versionKey)
    local f = CreateWhatsNewFrame()
    selectedIdx = 1
    if versionKey then
        for idx, rel in ipairs(GSF.CHANGELOG) do
            if rel.version == versionKey then
                selectedIdx = idx
                break
            end
        end
    end
    if GearSimForeverDB then
        GearSimForeverDB.lastSeenVersion = GSF.VERSION
    end
    if UI.RefreshWhatsNewButton then
        UI.RefreshWhatsNewButton()
    end
    if f.topAccent then
        f.topAccent:SetColorTexture(GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3], 0.95)
    end
    RenderSelectedVersion()
    f:Show()
    f:Raise()
end

GSF.RegisterCallback("THEME_CHANGED", function()
    if whatsNewFrame then
        if whatsNewFrame.topAccent then
            whatsNewFrame.topAccent:SetColorTexture(GSF.COLORS.ACCENT[1], GSF.COLORS.ACCENT[2], GSF.COLORS.ACCENT[3], 0.95)
        end
        if whatsNewFrame:IsShown() then
            RenderSelectedVersion()
        end
    end
end)
