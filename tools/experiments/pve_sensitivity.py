#!/usr/bin/env python3
"""
Track 1 Experiment: PvE Context Sensitivity Matrix via wowsimcli.exe.

Compares marginal stat weights across 4 PvE contexts for 10 representative specs:
  1. RAID_180_BUFFED     : 180s, Lv63 boss (3731 armor), full raid buffs/debuffs/consumables (current GSF baseline)
  2. RAID_300_PROG       : 300s, Lv63 boss (3731 armor), full raid buffs/debuffs/consumables (long progression fight)
  3. DUNGEON_60_UNBUFFED : 60s,  Lv62 boss (3400 armor), no raid buffs/debuffs/consumables (5-man dungeon)
  4. SOLO_30_LV60        : 30s,  Lv60 mob  (3000 armor), no raid buffs/debuffs/consumables (solo Lv60 farm)

Outputs JSON + Markdown summary into tools/experiments/results/.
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

SPECS = [
    ("PRIEST:SHADOW",       SIML_DIR / "tmp_PRIEST_SHADOW_ST_base.json",       "caster"),
    ("MAGE:FIRE",           JSON_DIR / "tmp_MAGE_FIRE_ST_base.json",           "caster"),
    ("MAGE:FROST",          JSON_DIR / "tmp_MAGE_FROST_ST_base.json",          "caster"),
    ("WARLOCK:DESTRUCTION", JSON_DIR / "tmp_WARLOCK_DESTRUCTION_ST_base.json", "caster"),
    ("SHAMAN:ELEMENTAL",    SIML_DIR / "tmp_SHAMAN_ELEMENTAL_ST_base.json",    "caster"),
    ("HUNTER:MARKSMANSHIP", SIML_DIR / "tmp_HUNTER_MARKSMANSHIP_ST_base.json", "ranged"),
    ("WARRIOR:FURY",        JSON_DIR / "tmp_WARRIOR_FURY_ST_base.json",        "melee"),
    ("WARRIOR:ARMS",        JSON_DIR / "tmp_WARRIOR_ARMS_ST_base.json",        "melee"),
    ("ROGUE:COMBAT",        JSON_DIR / "tmp_ROGUE_COMBAT_ST_base.json",        "melee"),
    ("PALADIN:RETRIBUTION", SIML_DIR / "tmp_PALADIN_RETRIBUTION_ST_base.json", "melee"),
]

# (stat_key, proto_stat_enum_idx, bonus_added, unit_divisor)
ROLE_TESTS = {
    "caster": [("SP", 5, 40, 40), ("INT", 3, 30, 30), ("SPI", 13, 30, 30), ("HIT", 17, 20, 2), ("CRIT", 18, 28, 2), ("HASTE", 19, 30, 3), ("MP5", 31, 20, 20)],
    "ranged": [("RAP", 15, 60, 60), ("AP", 14, 60, 60), ("AGI", 1, 30, 30), ("INT", 3, 30, 30), ("HIT", 17, 20, 2), ("CRIT", 18, 28, 2), ("HASTE", 19, 30, 3)],
    "melee":  [("AP", 14, 60, 60), ("STR", 0, 30, 30), ("AGI", 1, 30, 30), ("HIT", 17, 20, 2), ("CRIT", 18, 28, 2), ("HASTE", 19, 30, 3)],
}

SCENARIOS = [
    ("RAID_180_BUFFED",     180, 63, 3731, True),
    ("RAID_300_PROG",       300, 63, 3731, True),
    ("DUNGEON_60_UNBUFFED",  60, 62, 3400, False),
    ("SOLO_30_LV60",         30, 60, 3000, False),
]

ITERATIONS = 1000


def apply_scenario(base_req: dict, duration: int, target_level: int, armor: int, keep_buffs: bool) -> dict:
    req = copy.deepcopy(base_req)
    req["simOptions"] = {"iterations": ITERATIONS}
    enc = req["encounter"]
    enc["duration"] = duration
    enc["durationVariation"] = max(2, int(duration * 0.05))
    t0 = enc["targets"][0]
    t0["level"] = target_level
    if "stats" not in t0 or len(t0["stats"]) < 28:
        t0["stats"] = [0] * 40
    t0["stats"][27] = armor
    enc["targets"] = [t0]

    if not keep_buffs:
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
        raise RuntimeError(f"CLI failed ({p.returncode}): {p.stderr[:160]}")
    res = json.loads(p.stdout)
    if res.get("error") or not res.get("raidMetrics"):
        raise RuntimeError(str(res.get("error"))[:160])
    return float(res["raidMetrics"]["dps"]["avg"])


def run_spec_scenario(task):
    spec_id, json_path, role, scen_name, dur, lvl, armor, keep_buffs, tmp_dir = task
    base_raw = json.loads(json_path.read_text(encoding="utf-8"))
    req = apply_scenario(base_raw, dur, lvl, armor, keep_buffs)
    safe_tag = f"{spec_id.replace(':', '_')}_{scen_name}"

    base_dps = run_sim(req, tmp_dir, f"{safe_tag}_base")
    raw = {}
    for k, idx, amt, div in ROLE_TESTS[role]:
        r = copy.deepcopy(req)
        player = r["raid"]["parties"][0]["players"][0]
        arr = [0.0] * 40
        arr[idx] = float(amt)
        player["bonusStats"] = {"stats": arr}
        d = run_sim(r, tmp_dir, f"{safe_tag}_{k}")
        raw[k] = max(0.0, (d - base_dps) / div)

    anchor = "SP" if role == "caster" else ("RAP" if role == "ranged" else "AP")
    norm = raw.get(anchor, 0.0)
    if norm <= 0.0001:
        norm = max(raw.values()) or 1.0
    weights = {k: round(v / norm, 2) for k, v in raw.items()}
    return spec_id, scen_name, {"dps": round(base_dps, 1), "weights": weights}


def main():
    with tempfile.TemporaryDirectory(prefix="gsf_pve_sens_") as td:
        tmp_dir = Path(td)
        tasks = []
        for spec_id, path, role in SPECS:
            for scen_name, dur, lvl, armor, keep_buffs in SCENARIOS:
                tasks.append((spec_id, path, role, scen_name, dur, lvl, armor, keep_buffs, tmp_dir))

        results = {spec_id: {} for spec_id, _, _ in SPECS}
        with ThreadPoolExecutor(max_workers=6) as ex:
            for spec_id, scen_name, data in ex.map(run_spec_scenario, tasks):
                results[spec_id][scen_name] = data
                print(f"{spec_id:20s} | {scen_name:20s} | DPS={data['dps']:7.1f} | {data['weights']}")

    out_json = OUT_DIR / "pve_sensitivity_results.json"
    out_json.write_text(json.dumps(results, indent=2), encoding="utf-8")

    # Build concise Markdown comparison report
    lines = [
        "# Track 1 — PvE Context Sensitivity Matrix Results",
        "",
        f"Iterations per sim: `{ITERATIONS}` via `wowsimcli.exe`.",
        "",
        "Scenarios:",
        "- `RAID_180_BUFFED`: 180s, Lv63 boss (3731 armor), full raid buffs/debuffs/consumables (current GSF baseline)",
        "- `RAID_300_PROG`: 300s, Lv63 boss (3731 armor), full raid buffs/debuffs/consumables",
        "- `DUNGEON_60_UNBUFFED`: 60s, Lv62 boss (3400 armor), unbuffed (no raid buffs/debuffs/consumables)",
        "- `SOLO_30_LV60`: 30s, Lv60 mob (3000 armor), unbuffed",
        "",
    ]

    for spec_id, _, role in SPECS:
        stat_cols = [k for k, _, _, _ in ROLE_TESTS[role]]
        lines.append(f"## {spec_id}")
        lines.append("| Scenario | DPS | " + " | ".join(stat_cols) + " |")
        lines.append("|---|---:|" + "---:|" * len(stat_cols))
        for scen_name, _, _, _, _ in SCENARIOS:
            d = results[spec_id][scen_name]
            w = d["weights"]
            row = [f"`{scen_name}`", f"{d['dps']:.1f}"] + [f"{w.get(c, 0):.2f}" for c in stat_cols]
            lines.append("| " + " | ".join(row) + " |")
        lines.append("")

    out_md = OUT_DIR / "pve_sensitivity_report.md"
    out_md.write_text("\n".join(lines), encoding="utf-8")
    print(f"\nSaved JSON: {out_json}")
    print(f"Saved Report: {out_md}")


if __name__ == "__main__":
    main()
