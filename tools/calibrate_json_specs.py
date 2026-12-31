#!/usr/bin/env python3
"""
Calibrate the remaining JSON-preset DPS specs (Mage, Warlock, Rogue, Warrior)
using wowsimcli.exe v1.0.45 and official gear_sets + apls from github.com/wowsims/forever.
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
CACHE = ROOT / "tools" / "cache" / "json_specs"
CLI = ROOT / "tools" / "cache" / ("wowsimcli.exe" if os.name == "nt" else "wowsimcli")
CACHE.mkdir(parents=True, exist_ok=True)

RAW_BASE = "https://raw.githubusercontent.com/wowsims/forever/master/"


def fetch_text(repo_path: str) -> str:
    out = CACHE / repo_path.replace("/", "_")
    if not out.exists():
        req = urllib.request.Request(RAW_BASE + repo_path, headers={"User-Agent": "GearSimForever"})
        out.write_text(urllib.request.urlopen(req, timeout=20).read().decode("utf-8"), encoding="utf-8")
    return out.read_text(encoding="utf-8")


def extract_talent_from_presets(repo_path: str, var_name: str) -> str:
    txt = fetch_text(repo_path)
    # Support both PresetUtils.makePresetTalents('Label', '...') and legacy { talentsString: '...' }
    m = re.search(rf"{re.escape(var_name)}\s*=\s*PresetUtils\.makePresetTalents\([^,]+,\s*'([^']+)'", txt, re.S)
    if m:
        return m.group(1)
    m = re.search(rf"{re.escape(var_name)}.*?talentsString:\s*'([^']+)'", txt, re.S)
    return m.group(1) if m else ""


STANDARD_ENCOUNTER = {
    "duration": 180,
    "durationVariation": 15,
    "executeProportion20": 0.2,
    "executeProportion35": 0.35,
    "targets": [{
        "id": 10000,
        "name": "Raid Boss",
        "level": 63,
        "mobType": "MobTypeDragonkin",
        "stats": [0] * 40,
        "minBaseDamage": 1000,
        "swingSpeed": 2.0,
    }],
}
# Standard Classic raid boss armor (3731)
STANDARD_ENCOUNTER["targets"][0]["stats"][27] = 3731

STANDARD_RAID_BUFFS = {
    "arcaneIntellect": True,
    "prayerOfSpirit": True,
    "markOfTheWild": True,
    "powerWordFortitude": True,
    "moonkinAura": True,
    "leaderOfThePack": True,
}

STANDARD_DEBUFFS = {
    "sunderArmor": True,
    "faerieFire": True,
    "curseOfRecklessness": True,
    "curseOfElements": True,
    "judgementOfWisdom": True,
}

ROLE_TESTS = {
    "caster": [("SP", 5, 40, 40), ("INT", 3, 30, 30), ("SPI", 13, 30, 30), ("HIT", 17, 20, 2), ("CRIT", 18, 28, 2), ("HASTE", 19, 30, 3), ("MP5", 31, 20, 20)],
    "melee":  [("AP", 14, 60, 60), ("STR", 0, 30, 30), ("AGI", 1, 30, 30), ("HIT", 17, 20, 2), ("CRIT", 18, 28, 2), ("HASTE", 19, 30, 3)],
}


def run_sim(req: dict, tag: str) -> float:
    f = CACHE / f"tmp_{tag}.json"
    f.write_text(json.dumps(req), encoding="utf-8")
    p = subprocess.run([str(CLI), "sim", "--infile", str(f)], capture_output=True, text=True)
    res = json.loads(p.stdout)
    if res.get("error") or not res.get("raidMetrics"):
        raise RuntimeError(str(res.get("error"))[:140])
    return float(res["raidMetrics"]["dps"]["avg"])


def build_jobs():
    jobs = []
    # MAGE
    for sp, t_var, gear_p, apl_p, opt in [
        ("ARCANE", "ArcaneTalents", "ui/specs/mage/dps/gear_sets/preraid.gear.json", "ui/specs/mage/dps/apls/arcane.apl.json", {"mage": {"options": {"armor": "MageArmor"}}}),
        ("FIRE",   "FireTalents",   "ui/specs/mage/dps/gear_sets/preraidFire.gear.json", "ui/specs/mage/dps/apls/deepFire.apl.json", {"mage": {"options": {"armor": "MoltenArmor"}}}),
        ("FROST",  "FrostIncinTalents", "ui/specs/mage/dps/gear_sets/preraidFrost.gear.json", "ui/specs/mage/dps/apls/frost.apl.json", {"mage": {"options": {"armor": "MageArmor"}}}),
    ]:
        jobs.append(("MAGE", sp, "caster", "ClassMage", "RaceGnome",
                     extract_talent_from_presets("ui/specs/mage/dps/presets.ts", t_var),
                     json.loads(fetch_text(gear_p)), json.loads(fetch_text(apl_p)), opt))

    # WARLOCK (uses build.json which includes talents + rotation!)
    for sp, b_p, gear_p in [
        ("AFFLICTION",  "ui/specs/warlock/dps/builds/aff_wrack.build.json", "ui/specs/warlock/dps/gear_sets/aff_wrack.gear.json"),
        ("DEMONOLOGY",  "ui/specs/warlock/dps/builds/demo_shadow_brand.build.json", "ui/specs/warlock/dps/gear_sets/demo_shadow_brand.gear.json"),
        ("DESTRUCTION", "ui/specs/warlock/dps/builds/destro.build.json", "ui/specs/warlock/dps/gear_sets/destro.gear.json"),
    ]:
        b = json.loads(fetch_text(b_p))
        pl = b.get("player", {})
        jobs.append(("WARLOCK", sp, "caster", "ClassWarlock", pl.get("race", "RaceGnome"),
                     pl.get("talentsString", ""),
                     json.loads(fetch_text(gear_p)), pl.get("rotation", {}), {"warlock": pl.get("warlock", {"options": {}})}))

    # ROGUE
    rog_apl = json.loads(fetch_text("ui/specs/rogue/dps/apls/default.apl.json"))
    for sp, t_var, gear_p in [
        ("COMBAT",        "TALENTS_COMBAT_SS",      "ui/specs/rogue/dps/gear_sets/sinister/sinister_preraid.gear.json"),
        ("ASSASSINATION", "TALENTS_MUTILATE_ASN",   "ui/specs/rogue/dps/gear_sets/muti/muti_preraid.gear.json"),
        ("SUBTLETY",      "TALENTS_SUB_WITH_SLICE", "ui/specs/rogue/dps/gear_sets/hemo/hemo_preraid.gear.json"),
    ]:
        t = extract_talent_from_presets("ui/specs/rogue/dps/presets.ts", t_var)
        jobs.append(("ROGUE", sp, "melee", "ClassRogue", "RaceHuman", t,
                     json.loads(fetch_text(gear_p)), rog_apl, {"rogue": {"options": {}}}))

    # WARRIOR
    for sp, t_var, gear_p, apl_p, stance in [
        ("FURY", "FuryTalents", "ui/specs/warrior/dps/gear_sets/prebis_fury.gear.json", "ui/specs/warrior/dps/apls/fury.apl.json", "WarriorStanceBerserker"),
        ("ARMS", "ArmsTalents", "ui/specs/warrior/dps/gear_sets/prebis_arms.gear.json", "ui/specs/warrior/dps/apls/arms.apl.json", "WarriorStanceBattle"),
    ]:
        t = extract_talent_from_presets("ui/specs/warrior/dps/presets.ts", t_var)
        jobs.append(("WARRIOR", sp, "melee", "ClassWarrior", "RaceHuman", t,
                     json.loads(fetch_text(gear_p)), json.loads(fetch_text(apl_p)),
                     {"dpsWarrior": {"options": {"classOptions": {
                         "startingRage": 50,
                         "queueDelay": 250,
                         "useBattleShout": True,
                         "defaultStance": stance,
                         "stanceSnapshot": True,
                     }}}}))

    return jobs


def _load_siml_templates():
    """Load realistic raid/party/indiv buffs & consumables from cached SIML presets (with safe fallbacks)."""
    siml_dir = ROOT / "tools" / "cache" / "siml_specs"
    out = {}
    for role_key, fname in [("caster", "tmp_PRIEST_SHADOW_ST_base.json"), ("melee", "tmp_HUNTER_MARKSMANSHIP_ST_base.json")]:
        p = siml_dir / fname
        if p.exists():
            d = json.loads(p.read_text(encoding="utf-8"))
            pl = d["raid"]["parties"][0]["players"][0]
            out[role_key] = {
                "raidBuffs": d["raid"].get("buffs", STANDARD_RAID_BUFFS),
                "partyBuffs": d["raid"]["parties"][0].get("buffs", {}),
                "debuffs": d["raid"].get("debuffs", STANDARD_DEBUFFS),
                "buffs": pl.get("buffs", {}),
                "consumables": pl.get("consumables", {}),
            }
        else:
            out[role_key] = {
                "raidBuffs": STANDARD_RAID_BUFFS,
                "partyBuffs": {},
                "debuffs": STANDARD_DEBUFFS,
                "buffs": {},
                "consumables": {},
            }
    return out


def run_job(job):
    cls, sp, role, cls_enum, race, talents, gear, apl, spec_opt = job
    rot = apl if "type" in apl else {"type": "TypeAPL", "prepullActions": apl.get("prepullActions", []), "priorityList": apl.get("priorityList", [])}
    tpl = _load_siml_templates().get("caster" if role == "caster" else "melee")
    player = {
        "class": cls_enum,
        "race": race,
        "talentsString": talents,
        "equipment": gear,
        "rotation": rot,
        "reactionTimeMs": 200,
        "buffs": copy.deepcopy(tpl["buffs"]),
        "consumables": copy.deepcopy(tpl["consumables"]),
    }
    player.update(spec_opt)

    out = {}
    for mode_name, n_targets, dur in [("ST", 1, 180), ("AOE", 3, 45)]:
        enc = copy.deepcopy(STANDARD_ENCOUNTER)
        enc["duration"] = dur
        if n_targets > 1:
            t0 = copy.deepcopy(enc["targets"][0])
            enc["targets"] = [copy.deepcopy(t0) for _ in range(n_targets)]
        base_req = {
            "raid": {
                "parties": [{"players": [copy.deepcopy(player)], "buffs": copy.deepcopy(tpl["partyBuffs"])}],
                "buffs": copy.deepcopy(tpl["raidBuffs"]),
                "debuffs": copy.deepcopy(tpl["debuffs"]),
            },
            "encounter": enc,
            "simOptions": {"iterations": 2500, "randomSeed": 42},
        }
        if role == "melee":
            base_req["raid"]["parties"][0]["buffs"].setdefault("battleShout", 2)
        try:
            base_dps = run_sim(base_req, f"{cls}_{sp}_{mode_name}_base")
        except Exception as e:
            out[mode_name] = {"err": str(e)}
            continue
        if base_dps <= 1.0:
            out[mode_name] = {"dps": 0.0, "w": {}}
            continue
        raw = {}
        for k, idx, amt, div in ROLE_TESTS[role]:
            r = copy.deepcopy(base_req)
            arr = [0.0] * 40
            arr[idx] = float(amt)
            r["raid"]["parties"][0]["players"][0]["bonusStats"] = {"stats": arr}
            d = run_sim(r, f"{cls}_{sp}_{mode_name}_{k}")
            raw[k] = max(0.0, (d - base_dps) / div)
        anchor = "SP" if role == "caster" else "AP"
        norm = raw.get(anchor, 0.0) or max(raw.values()) or 1.0
        out[mode_name] = {
            "dps": round(base_dps, 1),
            "w": {k: round(v / norm, 2) for k, v in raw.items() if v / norm >= 0.05},
        }
    return cls, sp, out


def main():
    jobs = build_jobs()
    results = {}
    with ThreadPoolExecutor(max_workers=4) as ex:
        for cls, sp, data in ex.map(run_job, jobs):
            results[f"{cls}:{sp}"] = data
            st = data.get("ST", {})
            aoe = data.get("AOE", {})
            print(f"{cls:8s} {sp:14s} ST({st.get('dps', st.get('err'))})={st.get('w')}")
            print(f"{'':23s} AOE({aoe.get('dps', aoe.get('err'))})={aoe.get('w')}")
    out_path = CACHE / "calibrated_json_weights.json"
    out_path.write_text(json.dumps(results, indent=2), encoding="utf-8")
    print("Saved:", out_path)


if __name__ == "__main__":
    main()
