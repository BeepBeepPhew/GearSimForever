# Track 2 — PvP 12-Second Burst & EHP/TTK Survivability Report

Sim settings: `12s` burst window, Level `60` target (`2200` armor), unbuffed, `1200` iterations.
EHP/TTK formula: `W_STA = (10 / BaseHP) / (dDPS_per_anchor / BurstDPS) * surv_bias`, `W_ARMOR = (phys_share / (5500 + BaseArmor)) / (dDPS_per_anchor / BurstDPS) * surv_bias`.

## Level 60 PvP Burst + EHP Weights
| Spec | 12s DPS | Anchor | STA | ARMOR | CRIT | HASTE | AGI/INT | STR |
|---|---:|---|---:|---:|---:|---:|---:|---:|
| `PRIEST:SHADOW` | 678.0 | SP=1.0 | **2.73** | 0.079 | 8.68 | 0.00 | 0.32 | 0.00 |
| `MAGE:FIRE` | 849.4 | SP=1.0 | **2.31** | 0.063 | 10.71 | 0.00 | 0.52 | 0.00 |
| `MAGE:FROST` | 683.2 | SP=1.0 | **2.64** | 0.071 | 13.10 | 16.03 | 0.23 | 0.00 |
| `MAGE:ARCANE` | 994.2 | SP=1.0 | **2.75** | 0.077 | 8.22 | 1.57 | 0.62 | 0.00 |
| `WARLOCK:AFFLICTION` | 567.5 | SP=1.0 | **2.39** | 0.086 | 8.51 | 4.36 | 0.00 | 0.00 |
| `WARLOCK:DEMONOLOGY` | 647.3 | SP=1.0 | **2.21** | 0.082 | 5.14 | 7.16 | 0.00 | 0.00 |
| `WARLOCK:DESTRUCTION` | 596.8 | SP=1.0 | **2.32** | 0.072 | 10.55 | 12.53 | 0.00 | 0.00 |
| `SHAMAN:ELEMENTAL` | 672.7 | SP=1.0 | **2.82** | 0.077 | 15.16 | 17.49 | 0.28 | 0.00 |
| `SHAMAN:ENHANCEMENT` | 770.3 | AP=1.0 | **10.89** | 0.346 | 34.32 | 25.03 | 1.26 | 2.84 |
| `DRUID:BALANCE` | 685.4 | SP=1.0 | **2.22** | 0.063 | 5.39 | 8.09 | 0.22 | 0.00 |
| `HUNTER:MARKSMANSHIP` | 782.2 | RAP=1.0 | **9.29** | 0.246 | 18.76 | 7.84 | 2.87 | 0.00 |
| `HUNTER:BEAST_MASTERY` | 735.0 | RAP=1.0 | **9.63** | 0.255 | 38.87 | 22.49 | 1.49 | 0.00 |
| `HUNTER:SURVIVAL` | 621.5 | AP=1.0 | **7.58** | 0.255 | 30.35 | 15.28 | 1.90 | 0.55 |
| `WARRIOR:ARMS` | 358.1 | AP=1.0 | **4.19** | 0.127 | 51.08 | 48.14 | 2.81 | 0.77 |
| `WARRIOR:FURY` | 466.0 | AP=1.0 | **5.61** | 0.170 | 30.89 | 17.90 | 0.73 | 1.80 |
| `ROGUE:COMBAT` | 306.6 | AP=1.0 | **5.31** | 0.178 | 25.64 | 15.62 | 1.95 | 1.53 |
| `ROGUE:ASSASSINATION` | 271.5 | AP=1.0 | **4.65** | 0.156 | 21.92 | 15.39 | 1.94 | 1.26 |
| `ROGUE:SUBTLETY` | 305.5 | AP=1.0 | **3.76** | 0.126 | 19.78 | 8.37 | 1.31 | 1.17 |

## Twink Bracket EHP/TTK Scaling (STA & Armor vs Anchor)
| Bracket | Caster STA (vs SP=1) | Melee STA (vs AP=1) | Caster Armor | Melee Armor |
|---:|---:|---:|---:|---:|
| Lv 19 | **2.12** | **2.50** | 0.042 | 0.053 |
| Lv 29 | **2.02** | **2.46** | 0.045 | 0.062 |
| Lv 39 | **1.89** | **2.36** | 0.048 | 0.072 |
| Lv 49 | **1.78** | **2.35** | 0.051 | 0.082 |
| Lv 60 | **1.79** | **2.42** | 0.059 | 0.095 |