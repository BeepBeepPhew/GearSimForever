#!/usr/bin/env python3
"""
Batch-calibrate ST (1 target) and AoE (3 targets) marginal stat weights for all
official SIML specs in github.com/wowsims/forever using wowsimcli.exe.
"""
import copy
import json
import os
import re
import subprocess
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CACHE = ROOT / "tools" / "cache" / "siml_specs"
CLI = ROOT / "tools" / "cache" / ("wowsimcli.exe" if os.name == "nt" else "wowsimcli")

SPECS = [
    ("PRIEST",  "SHADOW",        "ui/specs/priest/dps/defaults.siml",                    "caster", None),
    ("HUNTER",  "BEAST_MASTERY", "ui/specs/hunter/dps/builds/bm.siml",                   "ranged", None),
    ("HUNTER",  "MARKSMANSHIP",  "ui/specs/hunter/dps/builds/mm.siml",                   "ranged", None),
    ("HUNTER",  "SURVIVAL",      "ui/specs/hunter/dps/builds/sv_melee.siml",             "melee",  None),
    ("HUNTER",  "SURV_WEAVE",    "ui/specs/hunter/dps/builds/sv_weave.siml",             "melee",  None),
    ("DRUID",   "BALANCE",       "ui/specs/druid/balance/defaults.siml",                 "caster", None),
    ("PALADIN", "RETRIBUTION",   "ui/specs/paladin/retribution/builds/unsealed_wrath.siml", "melee",  "ui/specs/paladin/retribution/apls/uw_sor_sof.apl.siml"),
    ("PALADIN", "SHOCKADIN",     "ui/specs/paladin/retribution/builds/holy_shock.siml",     "caster", "ui/specs/paladin/retribution/apls/holy_shock.apl.siml"),
    ("PALADIN", "PROTECTION",    "ui/specs/paladin/protection/defaults.siml",            "tank",   None),
    ("SHAMAN",  "ELEMENTAL",     "ui/specs/shaman/elemental/defaults.siml",              "caster", None),
    ("SHAMAN",  "ENHANCEMENT",   "ui/specs/shaman/enhancement/defaults.siml",            "melee",  None),
]

# (key, proto_stat_enum_idx, bonus_added, unit_divisor)
# HitRating=10 per 1%, CritRating=14 per 1%, HasteRating=10 per 1%
ROLE_TESTS = {
    "caster": [("SP", 5, 40, 40), ("INT", 3, 30, 30), ("SPI", 13, 30, 30), ("HIT", 17, 20, 2), ("CRIT", 18, 28, 2), ("HASTE", 19, 30, 3), ("MP5", 31, 20, 20)],
    "ranged": [("RAP", 15, 60, 60), ("AP", 14, 60, 60), ("AGI", 1, 30, 30), ("INT", 3, 30, 30), ("HIT", 17, 20, 2), ("CRIT", 18, 28, 2), ("HASTE", 19, 30, 3)],
    "melee":  [("AP", 14, 60, 60), ("STR", 0, 30, 30), ("AGI", 1, 30, 30), ("SP", 5, 40, 40), ("HIT", 17, 20, 2), ("CRIT", 18, 28, 2), ("HASTE", 19, 30, 3)],
    "tank":   [("AP", 14, 60, 60), ("STR", 0, 30, 30), ("AGI", 1, 30, 30), ("SP", 5, 40, 40), ("HIT", 17, 20, 2), ("CRIT", 18, 28, 2), ("HASTE", 19, 30, 3)],
}

downloaded = set()


def fetch_siml(repo_path: str):
    if repo_path in downloaded:
        return
    downloaded.add(repo_path)
    out = CACHE / repo_path
    out.parent.mkdir(parents=True, exist_ok=True)
    if not out.exists():
        url = "https://raw.githubusercontent.com/wowsims/forever/master/" + repo_path
        req = urllib.request.Request(url, headers={"User-Agent": "GearSimForever"})
        txt = urllib.request.urlopen(req, timeout=15).read().decode("utf-8")
        out.write_text(txt, encoding="utf-8")
    else:
        txt = out.read_text(encoding="utf-8")

    parts = repo_path.split("/")
    if "builds" in parts:
        idx = parts.index("builds")
        fetch_siml("/".join(parts[:idx]) + "/defaults.siml")

    base_dir = "/".join(parts[:-1])
    for m in re.finditer(r'use\s+"([^"]+)"', txt):
        rel = m.group(1)
        p_parts = base_dir.split("/")
        for seg in rel.split("/"):
            if seg == "..":
                p_parts.pop()
            elif seg and seg != ".":
                p_parts.append(seg)
        fetch_siml("/".join(p_parts))


def run_raid_req(req: dict, tag: str) -> float:
    f = CACHE / f"tmp_{tag}.json"
    f.write_text(json.dumps(req), encoding="utf-8")
    p = subprocess.run([str(CLI), "sim", "--infile", str(f)], capture_output=True, text=True)
    res = json.loads(p.stdout)
    if res.get("error") or not res.get("raidMetrics"):
        raise RuntimeError(str(res.get("error"))[:140])
    return float(res["raidMetrics"]["dps"]["avg"])


def calibrate_one(spec_tuple):
    cls, spec, rp, role, apl_rp = spec_tuple
    full_path = CACHE / rp
    p = subprocess.run([str(CLI), "siml", "parse", "--json", str(full_path)], capture_output=True, text=True)
    if p.returncode != 0:
        return cls, spec, None, f"parse err: {p.stderr[:140]}"
    solo = json.loads(p.stdout)

    # For builds/ files, merge with ../defaults.siml if player or encounter is partial
    if "builds/" in rp:
        def_path = CACHE / ("/".join(rp.split("/")[:rp.split("/").index("builds")]) + "/defaults.siml")
        if def_path.exists():
            pd = subprocess.run([str(CLI), "siml", "parse", "--json", str(def_path)], capture_output=True, text=True)
            if pd.returncode == 0:
                base_solo = json.loads(pd.stdout)
                for k in ("encounter", "raidBuffs", "partyBuffs", "debuffs"):
                    if not solo.get(k):
                        solo[k] = base_solo.get(k, {})
                if base_solo.get("player"):
                    bp = copy.deepcopy(base_solo["player"])
                    bp.update({k: v for k, v in (solo.get("player") or {}).items() if v is not None})
                    solo["player"] = bp

    if apl_rp:
        ap = subprocess.run([str(CLI), "siml", "parse", "--json", str(CACHE / apl_rp)], capture_output=True, text=True)
        if ap.returncode == 0:
            apl_obj = json.loads(ap.stdout)
            rot = (apl_obj.get("player") or {}).get("rotation") or apl_obj.get("rotation") or apl_obj
            if rot:
                solo["player"]["rotation"] = rot

    out = {}
    for mode_name, n_targets, dur in [("ST", 1, 180), ("AOE", 3, 45)]:
        enc = copy.deepcopy(solo.get("encounter") or {"duration": dur, "targets": [{"level": 63}]})
        enc["duration"] = dur
        if n_targets > 1 and enc.get("targets"):
            t0 = copy.deepcopy(enc["targets"][0])
            enc["targets"] = [copy.deepcopy(t0) for _ in range(n_targets)]
        base_req = {
            "raid": {
                "parties": [{"players": [copy.deepcopy(solo["player"])], "buffs": solo.get("partyBuffs", {})}],
                "buffs": solo.get("raidBuffs", {}),
                "debuffs": solo.get("debuffs", {}),
            },
            "encounter": enc,
            "simOptions": {"iterations": 2500, "randomSeed": 42},
        }
        try:
            base_dps = run_raid_req(base_req, f"{cls}_{spec}_{mode_name}_base")
        except Exception as e:
            out[mode_name] = {"err": str(e)}
            continue
        raw = {}
        for k, idx, amt, div in ROLE_TESTS[role]:
            r = copy.deepcopy(base_req)
            arr = [0.0] * 40
            arr[idx] = float(amt)
            r["raid"]["parties"][0]["players"][0]["bonusStats"] = {"stats": arr}
            d = run_raid_req(r, f"{cls}_{spec}_{mode_name}_{k}")
            raw[k] = max(0.0, (d - base_dps) / div)
        anchor = "SP" if role == "caster" else ("RAP" if role == "ranged" else "AP")
        norm = raw.get(anchor, 0.0)
        if norm <= 0.001:
            norm = max(raw.values()) or 1.0
        out[mode_name] = {
            "dps": round(base_dps, 1),
            "w": {k: round(v / norm, 2) for k, v in raw.items() if v / norm >= 0.05},
        }
    return cls, spec, out, None


def main():
    for _, _, rp, _, apl_rp in SPECS:
        fetch_siml(rp)
        if apl_rp:
            fetch_siml(apl_rp)

    results = {}
    with ThreadPoolExecutor(max_workers=4) as ex:
        for cls, spec, data, err in ex.map(calibrate_one, SPECS):
            if err:
                print(f"ERR {cls} {spec}: {err}")
            else:
                results[f"{cls}:{spec}"] = data
                st = data.get("ST", {})
                aoe = data.get("AOE", {})
                print(f"{cls:8s} {spec:14s} ST({st.get('dps')})={st.get('w')}")
                print(f"{'':23s} AOE({aoe.get('dps')})={aoe.get('w')}")

    out_path = CACHE / "calibrated_weights.json"
    out_path.write_text(json.dumps(results, indent=2), encoding="utf-8")
    print("Saved:", out_path)


if __name__ == "__main__":
    main()
