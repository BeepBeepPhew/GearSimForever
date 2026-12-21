#!/usr/bin/env python3
"""
Track 2 Experiment: PvP 12-Second Burst Calibration + EHP/TTK Survivability Model.

Part A (wowsimcli.exe):
  Runs 12-second unbuffed burst sims against a Level 60 player-equivalent target
  (armor = 2200, no raid buffs/debuffs/consumables) across 18 cached DPS specs.

Part B (Analytical EHP vs. TTK Model):
  Derives exact, scale-matched STA and ARMOR weights from the first-order duel
  win-margin ratio (TTD / TTK = EHP * BurstDPS / const):
      W_STA   = (10 / BaseHP) / (dDPS_per_anchor / BurstDPS) * surv_bias
      W_ARMOR = (phys_share / (400 + 85*L + BaseArmor)) / (dDPS_per_anchor / BurstDPS) * surv_bias

Outputs JSON + Markdown comparison report into tools/experiments/results/.
"""
import copy
import json
import subprocess
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
CLI = ROOT / "tools" / "cache" / "wowsimcli.exe"
SIML_DIR = ROOT / "tools" / "cache" / "siml_specs"
JSON_DIR = ROOT / "tools" / "cache" / "json_specs"
OUT_DIR = Path(__file__).resolve().parent / "results"
OUT_DIR.mkdir(parents=True, exist_ok=True)

# (spec_id, json_path, role, base_hp_60, base_armor_60, phys_share, surv_bias)
SPECS = [
    ("PRIEST:SHADOW",       SIML_DIR / "tmp_PRIEST_SHADOW_ST_base.json",       "caster", 4000, 1400, 0.50, 1.00),
    ("MAGE:FIRE",           JSON_DIR / "tmp_MAGE_FIRE_ST_base.json",           "caster", 3600, 1100, 0.50, 0.90),
    ("MAGE:FROST",          JSON_DIR / "tmp_MAGE_FROST_ST_base.json",          "caster", 3800, 1600, 0.50, 1.00),
    ("MAGE:ARCANE",         JSON_DIR / "tmp_MAGE_ARCANE_ST_base.json",         "caster", 3700, 1100, 0.50, 0.90),
    ("WARLOCK:AFFLICTION",  JSON_DIR / "tmp_WARLOCK_AFFLICTION_ST_base.json",  "caster", 4500, 1400, 0.55, 1.15),
    ("WARLOCK:DEMONOLOGY",  JSON_DIR / "tmp_WARLOCK_DEMONOLOGY_ST_base.json",  "caster", 4800, 1600, 0.55, 1.20),
    ("WARLOCK:DESTRUCTION", JSON_DIR / "tmp_WARLOCK_DESTRUCTION_ST_base.json", "caster", 4300, 1400, 0.50, 1.00),
    ("SHAMAN:ELEMENTAL",    SIML_DIR / "tmp_SHAMAN_ELEMENTAL_ST_base.json",    "caster", 4300, 3200, 0.55, 1.05),
    ("SHAMAN:ENHANCEMENT",  SIML_DIR / "tmp_SHAMAN_ENHANCEMENT_ST_base.json",  "melee",  4500, 3000, 0.60, 1.05),
    ("DRUID:BALANCE",       SIML_DIR / "tmp_DRUID_BALANCE_ST_base.json",       "caster", 4200, 2600, 0.55, 1.05),
    ("HUNTER:MARKSMANSHIP", SIML_DIR / "tmp_HUNTER_MARKSMANSHIP_ST_base.json", "ranged", 4400, 2800, 0.50, 0.95),
    ("HUNTER:BEAST_MASTERY",SIML_DIR / "tmp_HUNTER_BEAST_MASTERY_ST_base.json","ranged", 4400, 2800, 0.50, 0.95),
    ("HUNTER:SURVIVAL",     SIML_DIR / "tmp_HUNTER_SURVIVAL_ST_base.json",     "melee",  4700, 2900, 0.60, 1.10),
    ("WARRIOR:ARMS",        JSON_DIR / "tmp_WARRIOR_ARMS_ST_base.json",        "melee",  5000, 5200, 0.65, 1.10),
    ("WARRIOR:FURY",        JSON_DIR / "tmp_WARRIOR_FURY_ST_base.json",        "melee",  4800, 4800, 0.65, 1.05),
    ("ROGUE:COMBAT",        JSON_DIR / "tmp_ROGUE_COMBAT_ST_base.json",        "melee",  4200, 2000, 0.60, 0.95),
    ("ROGUE:ASSASSINATION", JSON_DIR / "tmp_ROGUE_ASSASSINATION_ST_base.json", "melee",  4200, 2000, 0.60, 0.95),
    ("ROGUE:SUBTLETY",      JSON_DIR / "tmp_ROGUE_SUBTLETY_ST_base.json",      "melee",  4200, 2000, 0.60, 0.95),
]

ROLE_TESTS = {
    "caster": [("SP", 5, 40, 40), ("INT", 3, 30, 30), ("SPI", 13, 30, 30), ("HIT", 17, 20, 2), ("CRIT", 18, 28, 2), ("HASTE", 19, 30, 3), ("MP5", 31, 20, 20)],
    "ranged": [("RAP", 15, 60, 60), ("AP", 14, 60, 60), ("AGI", 1, 30, 30), ("INT", 3, 30, 30), ("HIT", 17, 20, 2), ("CRIT", 18, 28, 2), ("HASTE", 19, 30, 3)],
    "melee":  [("AP", 14, 60, 60), ("STR", 0, 30, 30), ("AGI", 1, 30, 30), ("SP", 5, 40, 40), ("HIT", 17, 20, 2), ("CRIT", 18, 28, 2), ("HASTE", 19, 30, 3)],
}

ITERATIONS = 1200
PVP_DURATION = 12
PVP_TARGET_LEVEL = 60
PVP_TARGET_ARMOR = 2200


def make_pvp_req(base_req: dict) -> dict:
    req = copy.deepcopy(base_req)
    req["simOptions"] = {"iterations": ITERATIONS}
    enc = req["encounter"]
    enc["duration"] = PVP_DURATION
    enc["durationVariation"] = 2
    t0 = enc["targets"][0]
    t0["level"] = PVP_TARGET_LEVEL
    if "stats" not in t0 or len(t0["stats"]) < 28:
        t0["stats"] = [0] * 40
    t0["stats"][27] = PVP_TARGET_ARMOR
    enc["targets"] = [t0]

    # Strip raid buffs, raid debuffs, party buffs, player raid buffs & consumables
    req["raid"]["buffs"] = {}
    req["raid"]["debuffs"] = {}
    for party in req["raid"].get("parties", []):
        party["buffs"] = {}
        for player in party.get("players", []):
            player["buffs"] = {}
            player["consumables"] = {}
    return req


def run_sim(req: dict, tmp_dir: Path, tag: str) -> float:
    f = tmp_dir / f"{tag}.json"
    f.write_text(json.dumps(req), encoding="utf-8")
    p = subprocess.run([str(CLI), "sim", "--infile", str(f)], capture_output=True, text=True)
    if p.returncode != 0 or not p.stdout.strip():
        raise RuntimeError(f"CLI failed ({p.returncode}): {p.stderr[:140]}")
    res = json.loads(p.stdout)
    if res.get("error") or not res.get("raidMetrics"):
        raise RuntimeError(str(res.get("error"))[:140])
    return float(res["raidMetrics"]["dps"]["avg"])


def eval_spec(task):
    spec_id, path, role, base_hp, base_armor, phys_share, surv_bias, tmp_dir = task
    base_raw = json.loads(path.read_text(encoding="utf-8"))
    req = make_pvp_req(base_raw)
    safe = spec_id.replace(":", "_")

    burst_dps = run_sim(req, tmp_dir, f"{safe}_base")
    raw = {}
    for k, idx, amt, div in ROLE_TESTS[role]:
        r = copy.deepcopy(req)
        player = r["raid"]["parties"][0]["players"][0]
        arr = [0.0] * 40
        arr[idx] = float(amt)
        player["bonusStats"] = {"stats": arr}
        d = run_sim(r, tmp_dir, f"{safe}_{k}")
        raw[k] = max(0.0, (d - burst_dps) / div)

    anchor = "SP" if role == "caster" else ("RAP" if role == "ranged" else "AP")
    norm = raw.get(anchor, 0.0)
    if norm <= 0.0001:
        norm = max(raw.values()) or 1.0

    # Normalized offensive burst weights
    weights = {k: round(v / norm, 2) for k, v in raw.items() if v / norm >= 0.02 or k == anchor}

    # Part B: Analytical EHP/TTK Stamina & Armor weights normalized to anchor (SP=1 or AP/RAP=1)
    # Fractional DPS gain per 1 anchor point:
    frac_dps_per_anchor = (norm / burst_dps) if burst_dps > 1.0 else 0.001
    # Fractional EHP gain per 1 STA (+10 HP):
    frac_ehp_per_sta = 10.0 / base_hp
    # Fractional EHP gain per 1 ARMOR: phys_share / (400 + 85*60 + base_armor)
    frac_ehp_per_armor = phys_share / (5500.0 + base_armor)

    w_sta = round((frac_ehp_per_sta / frac_dps_per_anchor) * surv_bias, 2)
    w_armor = round((frac_ehp_per_armor / frac_dps_per_anchor) * surv_bias, 3)

    weights["STA"] = w_sta
    weights["ARMOR"] = w_armor

    return spec_id, {
        "role": role,
        "burst_dps_12s": round(burst_dps, 1),
        "raw_dps_per_anchor": round(norm, 4),
        "base_hp": base_hp,
        "base_armor": base_armor,
        "weights": weights,
    }


def compute_twink_scaling():
    """Analytical EHP/TTK scaling for Twink brackets (19, 29, 39, 49, 60)."""
    # Representative baseline (level, caster_hp, melee_hp, armor_const, approx_anchor_frac_dps)
    brackets = [
        (19, 1050, 1250, 400 + 85 * 19, 0.0045, 0.0032),
        (29, 1550, 1850, 400 + 85 * 29, 0.0032, 0.0022),
        (39, 2200, 2650, 400 + 85 * 39, 0.0024, 0.0016),
        (49, 2950, 3550, 400 + 85 * 49, 0.0019, 0.0012),
        (60, 4000, 4600, 400 + 85 * 60, 0.0014, 0.0009),
    ]
    rows = []
    for lvl, chp, mhp, ac, c_frac, m_frac in brackets:
        c_sta = round((10.0 / chp) / c_frac, 2)
        m_sta = round((10.0 / mhp) / m_frac, 2)
        c_arm = round((0.50 / (ac + 600)) / c_frac, 3)
        m_arm = round((0.60 / (ac + 1500)) / m_frac, 3)
        rows.append({
            "level": lvl,
            "caster_sta": c_sta,
            "melee_sta": m_sta,
            "caster_armor": c_arm,
            "melee_armor": m_arm,
        })
    return rows


def main():
    with tempfile.TemporaryDirectory(prefix="gsf_pvp_burst_") as td:
        tmp_dir = Path(td)
        tasks = [(*s, tmp_dir) for s in SPECS]
        results = {}
        with ThreadPoolExecutor(max_workers=6) as ex:
            for spec_id, data in ex.map(eval_spec, tasks):
                results[spec_id] = data
                print(f"{spec_id:20s} | 12s DPS={data['burst_dps_12s']:7.1f} | {data['weights']}")

    twink_rows = compute_twink_scaling()
    payload = {"specs": results, "twink_scaling": twink_rows}
    out_json = OUT_DIR / "pvp_burst_results.json"
    out_json.write_text(json.dumps(payload, indent=2), encoding="utf-8")

    # Build Markdown report
    lines = [
        "# Track 2 — PvP 12-Second Burst & EHP/TTK Survivability Report",
        "",
        f"Sim settings: `{PVP_DURATION}s` burst window, Level `{PVP_TARGET_LEVEL}` target (`{PVP_TARGET_ARMOR}` armor), unbuffed, `{ITERATIONS}` iterations.",
        "EHP/TTK formula: `W_STA = (10 / BaseHP) / (dDPS_per_anchor / BurstDPS) * surv_bias`, `W_ARMOR = (phys_share / (5500 + BaseArmor)) / (dDPS_per_anchor / BurstDPS) * surv_bias`.",
        "",
        "## Level 60 PvP Burst + EHP Weights",
        "| Spec | 12s DPS | Anchor | STA | ARMOR | CRIT | HASTE | AGI/INT | STR |",
        "|---|---:|---|---:|---:|---:|---:|---:|---:|",
    ]
    for spec_id, _, role, *_ in SPECS:
        d = results[spec_id]
        w = d["weights"]
        anchor = "SP" if role == "caster" else ("RAP" if role == "ranged" else "AP")
        sec_stat = w.get("INT", 0) if role == "caster" else w.get("AGI", 0)
        lines.append(
            f"| `{spec_id}` | {d['burst_dps_12s']:.1f} | {anchor}=1.0 | **{w.get('STA', 0):.2f}** | "
            f"{w.get('ARMOR', 0):.3f} | {w.get('CRIT', 0):.2f} | {w.get('HASTE', 0):.2f} | "
            f"{sec_stat:.2f} | {w.get('STR', 0):.2f} |"
        )

    lines += [
        "",
        "## Twink Bracket EHP/TTK Scaling (STA & Armor vs Anchor)",
        "| Bracket | Caster STA (vs SP=1) | Melee STA (vs AP=1) | Caster Armor | Melee Armor |",
        "|---:|---:|---:|---:|---:|",
    ]
    for r in twink_rows:
        lines.append(
            f"| Lv {r['level']} | **{r['caster_sta']:.2f}** | **{r['melee_sta']:.2f}** | "
            f"{r['caster_armor']:.3f} | {r['melee_armor']:.3f} |"
        )

    out_md = OUT_DIR / "pvp_burst_report.md"
    out_md.write_text("\n".join(lines), encoding="utf-8")
    print(f"\nSaved JSON: {out_json}")
    print(f"Saved Report: {out_md}")


if __name__ == "__main__":
    main()
