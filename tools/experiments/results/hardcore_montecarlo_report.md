# Track 3 — Hardcore Permadeath Monte Carlo Simulation Report

Model: `12,000` simulated solo pulls per point (`75%` 1v1, `20%` accidental 1v2, `5%` patrol/+2 spike with mob crits & CC-resist risk).

## Standard Leveling vs. Hardcore Stat Weights (Normalized to AP=1 / SP=1 / RAP=1)
### MELEE
| Level | Mode | Base Death% | AP | STA | ARMOR | HIT | CRIT | DODGE | SPI |
|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Lv 15 | Leveling | 11.19% | 1.00 | 2.75 | 0.078 | 5.89 | 1.88 | 2.36 | 0.21 |
| Lv 15 | **Hardcore** | 11.19% | 1.00 | 4.34 | 0.126 | 7.48 | 2.03 | 3.94 | 0.03 |
| Lv 30 | Leveling | 9.35% | 1.00 | 2.57 | 0.076 | 8.66 | 3.41 | 3.95 | 0.32 |
| Lv 30 | **Hardcore** | 9.35% | 1.00 | 4.38 | 0.130 | 10.95 | 3.43 | 6.82 | 0.05 |
| Lv 45 | Leveling | 7.74% | 1.00 | 2.28 | 0.074 | 9.58 | 4.65 | 5.84 | 0.39 |
| Lv 45 | **Hardcore** | 7.74% | 1.00 | 4.01 | 0.131 | 12.56 | 4.22 | 10.23 | 0.06 |
| Lv 58 | Leveling | 6.48% | 1.00 | 1.98 | 0.068 | 9.96 | 5.84 | 6.98 | 0.46 |
| Lv 58 | **Hardcore** | 6.48% | 1.00 | 3.60 | 0.125 | 15.25 | 5.14 | 13.09 | 0.08 |

### CASTER
| Level | Mode | Base Death% | SP | STA | INT | SPI | ARMOR | HIT | CRIT |
|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Lv 15 | Leveling | 21.10% | 1.00 | 1.24 | 0.01 | 0.04 | 0.031 | 1.22 | 0.56 |
| Lv 15 | **Hardcore** | 21.10% | 1.00 | 1.82 | 0.02 | 0.00 | 0.049 | 1.51 | 0.67 |
| Lv 30 | Leveling | 21.08% | 1.00 | 1.19 | 0.02 | 0.05 | 0.034 | 1.96 | 1.09 |
| Lv 30 | **Hardcore** | 21.08% | 1.00 | 1.74 | 0.02 | 0.01 | 0.051 | 2.31 | 1.24 |
| Lv 45 | Leveling | 20.44% | 1.00 | 1.04 | 0.01 | 0.06 | 0.033 | 1.61 | 1.29 |
| Lv 45 | **Hardcore** | 20.44% | 1.00 | 1.53 | 0.01 | 0.01 | 0.050 | 1.83 | 1.29 |
| Lv 58 | Leveling | 19.83% | 1.00 | 1.00 | 0.04 | 0.06 | 0.035 | 1.11 | 1.58 |
| Lv 58 | **Hardcore** | 19.83% | 1.00 | 1.45 | 0.05 | 0.01 | 0.052 | 1.21 | 1.63 |

### RANGED
| Level | Mode | Base Death% | RAP | STA | INT | SPI | ARMOR | HIT | CRIT |
|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Lv 15 | Leveling | 6.07% | 1.00 | 2.14 | 0.01 | 0.23 | 0.063 | 6.03 | 2.30 |
| Lv 15 | **Hardcore** | 6.07% | 1.00 | 4.37 | 0.00 | 0.05 | 0.132 | 8.20 | 2.69 |
| Lv 30 | Leveling | 5.56% | 1.00 | 2.04 | 0.03 | 0.31 | 0.063 | 10.11 | 3.71 |
| Lv 30 | **Hardcore** | 5.56% | 1.00 | 4.21 | 0.01 | 0.07 | 0.133 | 14.17 | 3.98 |
| Lv 45 | Leveling | 4.79% | 1.00 | 1.93 | 0.07 | 0.41 | 0.066 | 12.34 | 5.89 |
| Lv 45 | **Hardcore** | 4.79% | 1.00 | 4.74 | 0.02 | 0.11 | 0.162 | 19.90 | 6.34 |
| Lv 58 | Leveling | 4.18% | 1.00 | 1.79 | 0.11 | 0.46 | 0.062 | 11.81 | 6.98 |
| Lv 58 | **Hardcore** | 4.18% | 1.00 | 4.57 | 0.03 | 0.13 | 0.159 | 22.37 | 6.58 |

## Non-Linear EHP / Glass-Cannon Curve (Level 45)
Shows how rapidly death probability spikes when dropping HP below baseline vs. diminishing returns above +30% HP:

| Archetype | -20% HP | -10% HP | Baseline (0%) | +15% HP | +30% HP | +45% HP |
|---|---:|---:|---:|---:|---:|---:|
| `MELEE` | 12.77% | 9.95% | 7.74% | 5.45% | 3.83% | 2.96% |
| `CASTER` | 25.04% | 22.98% | 20.44% | 17.08% | 13.88% | 11.37% |
| `RANGED` | 8.00% | 6.08% | 4.79% | 3.43% | 2.66% | 2.17% |