#!/usr/bin/env python3
"""
Track 3 Experiment: Hardcore Permadeath Survival Monte Carlo Simulator.

Simulates realistic solo Classic / WoW Forever leveling encounters across levels
15, 30, 45, and 58 for 3 core archetypes (Melee, Caster, Ranged/Pet):
  - 75% standard 1v1 pulls (same-level / +1 mob)
  - 20% accidental 1v2 double-pulls (the #1 realistic Hardcore killer)
  -  5% bad-RNG / patrol / +2 level elite-like spikes (mob crits + miss/CC-resist streaks)

Computes:
  1. Marginal stat weights under:
     - Standard Leveling (kills/hr priority)
     - Hardcore Safe (permadeath-penalized survival + kill speed)
  2. Non-linear EHP / HP-drop death curve (for calibrating "Glass-Cannon Alert" thresholds).

Outputs JSON + Markdown report into tools/experiments/results/.
"""
import json
import math
import random
from dataclasses import dataclass, replace
from pathlib import Path

OUT_DIR = Path(__file__).resolve().parent / "results"
OUT_DIR.mkdir(parents=True, exist_ok=True)


@dataclass
class CharState:
    archetype: str        # "MELEE", "CASTER", "RANGED"
    level: int
    hp: float
    mana: float
    armor: float
    dps: float            # baseline offensive DPS before hit/crit
    hit_pct: float        # bonus hit % (reduces miss & CC-resist!)
    crit_pct: float       # crit %
    dodge_pct: float      # avoidance %
    spirit: float         # drives out-of-combat regen / downtime
    # Conversion ratios per 1 stat point for marginal perturbation
    dps_per_anchor: float # DPS gained per +1 AP (melee/ranged) or +1 SP (caster)


def baseline_char(archetype: str, level: int) -> CharState:
    t = (level - 1) / 59.0
    if archetype == "MELEE":
        return CharState(
            archetype="MELEE", level=level,
            hp=220 + 2900 * (t ** 1.35),
            mana=0.0,
            armor=350 + 3600 * (t ** 1.35),
            dps=14 + 175 * (t ** 1.45),
            hit_pct=1.0 + 3.0 * t,
            crit_pct=6.0 + 10.0 * t,
            dodge_pct=5.0 + 6.0 * t,
            spirit=20 + 55 * t,
            dps_per_anchor=0.085 + 0.055 * t,  # ~1 AP -> ~0.10-0.14 DPS
        )
    elif archetype == "CASTER":
        return CharState(
            archetype="CASTER", level=level,
            hp=170 + 2150 * (t ** 1.35),
            mana=260 + 3400 * (t ** 1.35),
            armor=140 + 950 * (t ** 1.25),
            dps=16 + 195 * (t ** 1.45),
            hit_pct=0.0 + 3.0 * t,
            crit_pct=5.0 + 8.0 * t,
            dodge_pct=3.0 + 2.0 * t,
            spirit=30 + 130 * t,
            dps_per_anchor=0.35 + 0.25 * t,    # ~1 SP -> ~0.40-0.60 DPS
        )
    else:  # RANGED (Hunter w/ pet tanking ~65% of damage)
        return CharState(
            archetype="RANGED", level=level,
            hp=200 + 2550 * (t ** 1.35),
            mana=200 + 2200 * (t ** 1.35),
            armor=240 + 2100 * (t ** 1.30),
            dps=16 + 190 * (t ** 1.45),
            hit_pct=1.0 + 3.0 * t,
            crit_pct=7.0 + 11.0 * t,
            dodge_pct=5.0 + 7.0 * t,
            spirit=22 + 70 * t,
            dps_per_anchor=0.090 + 0.055 * t,  # ~1 RAP -> ~0.10-0.14 DPS
        )


def simulate_batch(ch: CharState, n_pulls: int = 12000, seed: int = 42) -> tuple[float, float]:
    """
    Returns (death_rate, kills_per_hour) over n_pulls simulated encounters.
    """
    rng = random.Random(seed)
    t = (ch.level - 1) / 59.0
    mob_hp_base = 170 + 2700 * (t ** 1.42)
    mob_dps_base = 8.5 + 95.0 * (t ** 1.38)
    armor_const = 400.0 + 85.0 * ch.level
    phys_dr = ch.armor / (ch.armor + armor_const)

    # Effective damage intake multiplier (ranged pet absorbs ~55% in 1v1, ~35% in 1v2)
    deaths = 0
    total_time = 0.0
    total_kills = 0

    for _ in range(n_pulls):
        roll = rng.random()
        if roll < 0.75:
            # Standard 1v1 (level +0 to +1)
            n_mobs = 1
            lvl_diff = 1 if rng.random() < 0.35 else 0
            pet_absorb = 0.55 if ch.archetype == "RANGED" else 0.0
        elif roll < 0.95:
            # Accidental 1v2 double-pull
            n_mobs = 2
            lvl_diff = 1 if rng.random() < 0.30 else 0
            pet_absorb = 0.35 if ch.archetype == "RANGED" else 0.0
        else:
            # Patrol / +2 level hard pull / bad spike
            n_mobs = 2 if rng.random() < 0.70 else 3
            lvl_diff = 2
            pet_absorb = 0.25 if ch.archetype == "RANGED" else 0.0

        # Base miss/resist rate increases with mob level diff
        base_miss = 0.05 + 0.015 * lvl_diff if ch.archetype != "CASTER" else 0.04 + 0.02 * lvl_diff
        eff_miss = max(0.01, base_miss - (ch.hit_pct / 100.0))

        # CC / Interrupt check on multi-pulls (missing Nova/Fear/Kick/Trap causes burst spike!)
        cc_fail_mult = 1.0
        if n_mobs >= 2:
            # Chance emergency CC/interrupt misses or resists
            if rng.random() < eff_miss * 1.8:
                cc_fail_mult = 1.42  # huge extra incoming damage when CC resists!

        # Effective player DPS with hit, crit, and random variance (miss/crit streaks)
        hit_mult = 1.0 - eff_miss
        crit_mult = 1.0 + (ch.crit_pct / 100.0) * 0.55
        # Streak variance: higher miss rate increases left-tail slow-kill variance
        var_sigma = 0.14 + 0.40 * eff_miss
        dmg_roll = max(0.55, rng.gauss(1.0, var_sigma))
        eff_dps = ch.dps * hit_mult * crit_mult * dmg_roll

        # Caster mana check: if OOM during multi-pull, DPS drops to wand/melee (45%)
        mana_cost_per_sec = (ch.dps * 0.22) if ch.archetype == "CASTER" else ((ch.dps * 0.10) if ch.archetype == "RANGED" else 0.0)

        mob_hp = mob_hp_base * (1.0 + 0.14 * lvl_diff)
        # Sequential kills: while fighting mob 1, all n_mobs hit you; then n_mobs-1, etc.
        cur_hp = ch.hp
        cur_mana = ch.mana
        # One emergency potion / shield / heal cooldown available on tough pulls (~25% HP buffer)
        emergency_cd = ch.hp * (0.28 if ch.archetype == "CASTER" else 0.22)
        used_cd = False

        # Mob incoming DPS per mob (with avoidance, armor DR, and crit-streak variance)
        avoid_mult = max(0.70, 1.0 - (ch.dodge_pct / 100.0))
        mob_spike = max(0.65, rng.gauss(1.0, 0.20))
        # Occasional mob crit / thrash streak
        if rng.random() < 0.08 * n_mobs:
            mob_spike *= 1.35
        dmg_per_mob_sec = mob_dps_base * (1.0 + 0.16 * lvl_diff) * (1.0 - phys_dr) * avoid_mult * (1.0 - pet_absorb) * mob_spike * cc_fail_mult

        pull_time = 0.0
        died = False
        for remaining in range(n_mobs, 0, -1):
            # Time to kill 1 mob
            dps_now = eff_dps
            if mana_cost_per_sec > 0 and cur_mana <= 0:
                dps_now = eff_dps * 0.48
            ttk = mob_hp / max(1.0, dps_now)
            if mana_cost_per_sec > 0:
                mana_needed = ttk * mana_cost_per_sec
                if mana_needed > cur_mana and cur_mana > 0:
                    # Partial OOM mid-mob
                    t_mana = cur_mana / mana_cost_per_sec
                    rem_hp = mob_hp - t_mana * eff_dps
                    ttk = t_mana + rem_hp / max(1.0, eff_dps * 0.48)
                    cur_mana = 0.0
                else:
                    cur_mana = max(0.0, cur_mana - mana_needed)

            # Incoming damage while killing this mob
            incoming = dmg_per_mob_sec * remaining * ttk
            if cur_hp - incoming <= ch.hp * 0.30 and not used_cd:
                cur_hp += emergency_cd
                used_cd = True
            cur_hp -= incoming
            pull_time += ttk
            if cur_hp <= 0:
                died = True
                break

        if died:
            deaths += 1
            total_time += pull_time + 45.0  # corpse run in softcore
        else:
            total_kills += n_mobs
            # Out-of-combat recovery downtime based on missing HP/mana and Spirit
            missing_hp_frac = max(0.0, (ch.hp - cur_hp) / ch.hp)
            missing_mana_frac = max(0.0, (ch.mana - cur_mana) / ch.mana) if ch.mana > 0 else 0.0
            regen_speed = 1.0 + (ch.spirit / (45.0 + 1.8 * ch.level))
            downtime = max(missing_hp_frac * 14.0, missing_mana_frac * 18.0) / regen_speed
            total_time += pull_time + downtime + 3.0  # 3s travel between mobs

    death_rate = deaths / n_pulls
    kills_per_hr = (total_kills / max(1.0, total_time)) * 3600.0
    return death_rate, kills_per_hr


def evaluate_weights(archetype: str, level: int):
    base = baseline_char(archetype, level)
    base_dr, base_kph = simulate_batch(base)

    # Perturbations: (stat_key, field_updates, unit_divisor)
    if archetype == "MELEE":
        tests = [
            ("AP",    {"dps": base.dps + 40.0 * base.dps_per_anchor}, 40.0),
            ("STA",   {"hp": base.hp + 200.0}, 20.0),
            ("ARMOR", {"armor": base.armor + 400.0}, 400.0),
            ("HIT",   {"hit_pct": base.hit_pct + 2.0}, 2.0),
            ("CRIT",  {"crit_pct": base.crit_pct + 2.0}, 2.0),
            ("DODGE", {"dodge_pct": base.dodge_pct + 2.0}, 2.0),
            ("SPI",   {"spirit": base.spirit + 20.0}, 20.0),
        ]
        anchor = "AP"
    elif archetype == "CASTER":
        tests = [
            ("SP",    {"dps": base.dps + 25.0 * base.dps_per_anchor}, 25.0),
            ("STA",   {"hp": base.hp + 200.0}, 20.0),
            ("INT",   {"mana": base.mana + 300.0, "crit_pct": base.crit_pct + 0.35}, 20.0),
            ("SPI",   {"spirit": base.spirit + 20.0}, 20.0),
            ("ARMOR", {"armor": base.armor + 300.0}, 300.0),
            ("HIT",   {"hit_pct": base.hit_pct + 2.0}, 2.0),
            ("CRIT",  {"crit_pct": base.crit_pct + 2.0}, 2.0),
        ]
        anchor = "SP"
    else:  # RANGED
        tests = [
            ("RAP",   {"dps": base.dps + 40.0 * base.dps_per_anchor}, 40.0),
            ("STA",   {"hp": base.hp + 200.0}, 20.0),
            ("INT",   {"mana": base.mana + 300.0}, 20.0),
            ("SPI",   {"spirit": base.spirit + 20.0}, 20.0),
            ("ARMOR", {"armor": base.armor + 400.0}, 400.0),
            ("HIT",   {"hit_pct": base.hit_pct + 2.0}, 2.0),
            ("CRIT",  {"crit_pct": base.crit_pct + 2.0}, 2.0),
        ]
        anchor = "RAP"

    # Objective functions:
    # 1) Standard Leveling: kills_per_hr - 120 * death_rate
    # 2) Hardcore Safe:     kills_per_hr - 6000 * death_rate (strong permadeath survival weighting)
    def score_lvl(dr, kph):
        return kph - 120.0 * dr

    def score_hc(dr, kph):
        return kph - 6000.0 * dr

    base_lvl = score_lvl(base_dr, base_kph)
    base_hc = score_hc(base_dr, base_kph)

    raw_lvl, raw_hc = {}, {}
    for stat, upd, div in tests:
        mod = replace(base, **upd)
        dr, kph = simulate_batch(mod)
        raw_lvl[stat] = max(0.0, (score_lvl(dr, kph) - base_lvl) / div)
        raw_hc[stat] = max(0.0, (score_hc(dr, kph) - base_hc) / div)

    norm_lvl = raw_lvl[anchor] if raw_lvl[anchor] > 1e-6 else 1.0
    norm_hc = raw_hc[anchor] if raw_hc[anchor] > 1e-6 else 1.0

    w_lvl = {k: round(v / norm_lvl, 3 if k == "ARMOR" else 2) for k, v in raw_lvl.items()}
    w_hc = {k: round(v / norm_hc, 3 if k == "ARMOR" else 2) for k, v in raw_hc.items()}

    return {
        "base_death_pct": round(base_dr * 100.0, 2),
        "base_kph": round(base_kph, 1),
        "leveling_weights": w_lvl,
        "hardcore_weights": w_hc,
    }


def evaluate_ehp_curve():
    """Measure death rate across HP multipliers (-20% to +40%) to calibrate Glass-Cannon Alert."""
    curve = []
    for arch in ("MELEE", "CASTER", "RANGED"):
        base = baseline_char(arch, 45)
        row = {"archetype": arch, "points": []}
        for mult in (0.80, 0.90, 1.00, 1.15, 1.30, 1.45):
            mod = replace(base, hp=base.hp * mult)
            dr, kph = simulate_batch(mod)
            row["points"].append({
                "hp_mult": mult,
                "hp": round(mod.hp),
                "death_pct": round(dr * 100.0, 2),
                "kph": round(kph, 1),
            })
        curve.append(row)
    return curve


def main():
    levels = [15, 30, 45, 58]
    archetypes = ["MELEE", "CASTER", "RANGED"]
    results = {}

    for arch in archetypes:
        results[arch] = {}
        for lvl in levels:
            res = evaluate_weights(arch, lvl)
            results[arch][str(lvl)] = res
            print(f"{arch:6s} Lv{lvl:2d} | Death={res['base_death_pct']:5.2f}% | KPH={res['base_kph']:5.1f}")
            print(f"   Standard Lvl: {res['leveling_weights']}")
            print(f"   Hardcore HC : {res['hardcore_weights']}")

    ehp_curve = evaluate_ehp_curve()
    out_json = OUT_DIR / "hardcore_montecarlo_results.json"
    out_json.write_text(json.dumps({"weights": results, "ehp_curve": ehp_curve}, indent=2), encoding="utf-8")

    # Build Markdown report
    lines = [
        "# Track 3 — Hardcore Permadeath Monte Carlo Simulation Report",
        "",
        "Model: `12,000` simulated solo pulls per point (`75%` 1v1, `20%` accidental 1v2, `5%` patrol/+2 spike with mob crits & CC-resist risk).",
        "",
        "## Standard Leveling vs. Hardcore Stat Weights (Normalized to AP=1 / SP=1 / RAP=1)",
    ]
    for arch in archetypes:
        lines.append(f"### {arch}")
        cols = list(results[arch]["45"]["hardcore_weights"].keys())
        lines.append("| Level | Mode | Base Death% | " + " | ".join(cols) + " |")
        lines.append("|---:|---|---:|" + "---:|" * len(cols))
        for lvl in levels:
            d = results[arch][str(lvl)]
            for mode_lbl, key in [("Leveling", "leveling_weights"), ("**Hardcore**", "hardcore_weights")]:
                w = d[key]
                vals = [f"{w.get(c, 0):.3f}" if c == "ARMOR" else f"{w.get(c, 0):.2f}" for c in cols]
                lines.append(f"| Lv {lvl} | {mode_lbl} | {d['base_death_pct']:.2f}% | " + " | ".join(vals) + " |")
        lines.append("")

    lines += [
        "## Non-Linear EHP / Glass-Cannon Curve (Level 45)",
        "Shows how rapidly death probability spikes when dropping HP below baseline vs. diminishing returns above +30% HP:",
        "",
        "| Archetype | -20% HP | -10% HP | Baseline (0%) | +15% HP | +30% HP | +45% HP |",
        "|---|---:|---:|---:|---:|---:|---:|",
    ]
    for row in ehp_curve:
        pts = [f"{p['death_pct']:.2f}%" for p in row["points"]]
        lines.append(f"| `{row['archetype']}` | " + " | ".join(pts) + " |")

    out_md = OUT_DIR / "hardcore_montecarlo_report.md"
    out_md.write_text("\n".join(lines), encoding="utf-8")
    print(f"\nSaved JSON: {out_json}")
    print(f"Saved Report: {out_md}")


if __name__ == "__main__":
    main()
