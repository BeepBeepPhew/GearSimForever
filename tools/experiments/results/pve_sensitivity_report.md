# Track 1 — PvE Context Sensitivity Matrix Results

Iterations per sim: `1000` via `wowsimcli.exe`.

Scenarios:
- `RAID_180_BUFFED`: 180s, Lv63 boss (3731 armor), full raid buffs/debuffs/consumables (current GSF baseline)
- `RAID_300_PROG`: 300s, Lv63 boss (3731 armor), full raid buffs/debuffs/consumables
- `DUNGEON_60_UNBUFFED`: 60s, Lv62 boss (3400 armor), unbuffed (no raid buffs/debuffs/consumables)
- `SOLO_30_LV60`: 30s, Lv60 mob (3000 armor), unbuffed

## PRIEST:SHADOW
| Scenario | DPS | SP | INT | SPI | HIT | CRIT | HASTE | MP5 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| `RAID_180_BUFFED` | 911.1 | 1.00 | 0.22 | 0.02 | 10.44 | 15.67 | 1.73 | 0.01 |
| `RAID_300_PROG` | 907.6 | 1.00 | 0.25 | 0.10 | 11.44 | 14.21 | 3.54 | 0.12 |
| `DUNGEON_60_UNBUFFED` | 670.9 | 1.00 | 0.32 | 0.10 | 0.18 | 14.00 | 0.00 | 0.18 |
| `SOLO_30_LV60` | 677.7 | 1.00 | 0.10 | 0.00 | 0.00 | 10.97 | 0.00 | 0.00 |

## MAGE:FIRE
| Scenario | DPS | SP | INT | SPI | HIT | CRIT | HASTE | MP5 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| `RAID_180_BUFFED` | 531.7 | 1.00 | 1.15 | 1.35 | 13.48 | 7.02 | 0.00 | 1.76 |
| `RAID_300_PROG` | 387.8 | 1.00 | 0.96 | 1.62 | 7.72 | 6.20 | 0.00 | 2.60 |
| `DUNGEON_60_UNBUFFED` | 622.4 | 1.00 | 0.69 | 0.06 | 0.00 | 7.79 | 0.00 | 0.54 |
| `SOLO_30_LV60` | 691.2 | 1.00 | 0.17 | 0.00 | 0.78 | 11.43 | 0.00 | 0.30 |

## MAGE:FROST
| Scenario | DPS | SP | INT | SPI | HIT | CRIT | HASTE | MP5 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| `RAID_180_BUFFED` | 538.7 | 1.00 | 1.49 | 1.50 | 0.00 | 8.09 | 0.92 | 2.35 |
| `RAID_300_PROG` | 380.8 | 1.00 | 1.01 | 1.36 | 1.12 | 6.32 | 1.14 | 2.87 |
| `DUNGEON_60_UNBUFFED` | 643.5 | 1.00 | 0.28 | 0.00 | 0.00 | 5.10 | 7.25 | 0.07 |
| `SOLO_30_LV60` | 674.1 | 1.00 | 0.09 | 0.00 | 0.00 | 6.42 | 8.89 | 0.03 |

## WARLOCK:DESTRUCTION
| Scenario | DPS | SP | INT | SPI | HIT | CRIT | HASTE | MP5 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| `RAID_180_BUFFED` | 631.4 | 1.00 | 0.29 | 0.18 | 9.82 | 9.57 | 5.41 | 0.32 |
| `RAID_300_PROG` | 623.6 | 1.00 | 0.20 | 0.19 | 7.47 | 7.37 | 5.15 | 0.25 |
| `DUNGEON_60_UNBUFFED` | 632.6 | 1.00 | 0.56 | 0.26 | 1.85 | 7.42 | 7.36 | 0.57 |
| `SOLO_30_LV60` | 711.5 | 1.00 | 1.40 | 0.11 | 0.01 | 9.29 | 3.35 | 0.81 |

## SHAMAN:ELEMENTAL
| Scenario | DPS | SP | INT | SPI | HIT | CRIT | HASTE | MP5 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| `RAID_180_BUFFED` | 998.8 | 1.00 | 0.31 | 0.04 | 4.10 | 9.80 | 9.37 | 0.06 |
| `RAID_300_PROG` | 992.6 | 1.00 | 0.18 | 0.00 | 3.76 | 9.87 | 8.57 | 0.07 |
| `DUNGEON_60_UNBUFFED` | 687.3 | 1.00 | 0.08 | 0.00 | 0.23 | 7.66 | 7.86 | 0.05 |
| `SOLO_30_LV60` | 741.7 | 1.00 | 0.59 | 0.06 | 0.00 | 8.60 | 7.07 | 0.31 |

## HUNTER:MARKSMANSHIP
| Scenario | DPS | RAP | AP | AGI | INT | HIT | CRIT | HASTE |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| `RAID_180_BUFFED` | 971.9 | 1.00 | 0.10 | 2.99 | 1.67 | 4.25 | 42.47 | 21.70 |
| `RAID_300_PROG` | 956.4 | 1.00 | 0.12 | 3.05 | 1.76 | 0.86 | 38.67 | 20.94 |
| `DUNGEON_60_UNBUFFED` | 573.3 | 1.00 | 0.00 | 3.01 | 4.08 | 0.00 | 34.60 | 14.45 |
| `SOLO_30_LV60` | 724.9 | 1.00 | 0.00 | 2.27 | 1.31 | 0.10 | 37.84 | 17.97 |

## WARRIOR:FURY
| Scenario | DPS | AP | STR | AGI | HIT | CRIT | HASTE |
|---|---:|---:|---:|---:|---:|---:|---:|
| `RAID_180_BUFFED` | 505.7 | 1.00 | 2.77 | 2.66 | 16.64 | 30.76 | 23.29 |
| `RAID_300_PROG` | 493.0 | 1.00 | 2.38 | 1.34 | 21.90 | 33.29 | 12.38 |
| `DUNGEON_60_UNBUFFED` | 478.7 | 1.00 | 2.19 | 1.92 | 20.87 | 48.96 | 25.22 |
| `SOLO_30_LV60` | 563.4 | 1.00 | 2.14 | 1.54 | 17.69 | 45.23 | 23.99 |

## WARRIOR:ARMS
| Scenario | DPS | AP | STR | AGI | HIT | CRIT | HASTE |
|---|---:|---:|---:|---:|---:|---:|---:|
| `RAID_180_BUFFED` | 420.5 | 1.00 | 1.58 | 1.73 | 1.02 | 30.99 | 20.57 |
| `RAID_300_PROG` | 413.6 | 1.00 | 2.25 | 2.00 | 4.90 | 34.09 | 19.36 |
| `DUNGEON_60_UNBUFFED` | 370.2 | 1.00 | 1.07 | 1.72 | 0.00 | 42.40 | 44.41 |
| `SOLO_30_LV60` | 424.3 | 1.00 | 1.43 | 2.15 | 6.68 | 46.43 | 36.93 |

## ROGUE:COMBAT
| Scenario | DPS | AP | STR | AGI | HIT | CRIT | HASTE |
|---|---:|---:|---:|---:|---:|---:|---:|
| `RAID_180_BUFFED` | 261.3 | 1.00 | 0.95 | 1.48 | 13.40 | 18.54 | 10.35 |
| `RAID_300_PROG` | 258.6 | 1.00 | 1.08 | 1.80 | 13.41 | 18.23 | 10.88 |
| `DUNGEON_60_UNBUFFED` | 216.4 | 1.00 | 1.04 | 1.84 | 15.36 | 18.66 | 9.15 |
| `SOLO_30_LV60` | 259.4 | 1.00 | 1.19 | 1.10 | 8.89 | 12.91 | 4.31 |

## PALADIN:RETRIBUTION
| Scenario | DPS | AP | STR | AGI | HIT | CRIT | HASTE |
|---|---:|---:|---:|---:|---:|---:|---:|
| `RAID_180_BUFFED` | 0.0 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `RAID_300_PROG` | 0.0 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `DUNGEON_60_UNBUFFED` | 0.0 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| `SOLO_30_LV60` | 0.0 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
