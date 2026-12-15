#!/usr/bin/env python3
"""
GearSimForever — Level-60 WoWSims Forever Stat Weight Calibrator.

Uses the official `wowsimcli.exe` binary from https://github.com/wowsims/forever/releases
to compute REAL marginal stat weights for both Single Target (1 target) and AoE (N targets),
and prints ready-to-paste strings for GearSimForever -> Stat Weights -> Import Weights.

Usage:
  python calibrate_wowsim.py --cli wowsimcli.exe --base-sim base_request.json [--char-json char.json] [--role caster|melee|ranged] [--aoe-targets 3]
"""
import argparse
import copy
import json
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

# Exact Stat enum indices from github.com/wowsims/forever/proto/common.proto
STAT_ENUM = {
    "STR":   (0,  20.0, 20.0),   # (enum_idx, bonus_added, divisor_for_unit_weight)
    "AGI":   (1,  20.0, 20.0),
    "STA":   (2,  20.0, 20.0),
    "INT":   (3,  20.0, 20.0),
    "SP":    (5,  30.0, 30.0),
    "SPI":   (13, 20.0, 20.0),
    "AP":    (14, 40.0, 40.0),
    "RAP":   (15, 40.0, 40.0),
    "HIT":   (17, 10.0, 1.0),    # +10 Hit Rating ~= +1% Hit -> weight per 1% Hit
    "CRIT":  (18, 14.0, 1.0),    # +14 Crit Rating ~= +1% Crit -> weight per 1% Crit
    "HASTE": (19, 10.0, 1.0),    # +10 Haste Rating ~= +1% Haste -> weight per 1% Haste
    "MP5":   (31, 15.0, 15.0),
}

ROLE_STATS = {
    "caster": ["SP", "HIT", "CRIT", "HASTE", "INT", "SPI", "MP5"],
    "melee":  ["AP", "STR", "AGI", "HIT", "CRIT", "HASTE"],
    "ranged": ["RAP", "AP", "AGI", "HIT", "CRIT", "HASTE", "INT"],
}


def run_sim(cli_path: str, payload: dict) -> float:
    proc = subprocess.run(
        [cli_path],
        input=json.dumps(payload).encode("utf-8"),
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        check=True,
    )
    res = json.loads(proc.stdout.decode("utf-8"))
    dps = res.get("raidMetrics", {}).get("dps", {}).get("avg")
    if dps is None:
        raise ValueError(f"Unexpected wowsimcli output keys: {list(res.keys())}")
    return float(dps)


def merge_gear(base_req: dict, char_export: dict) -> dict:
    req = copy.deepcopy(base_req)
    items = char_export.get("gear", {}).get("items")
    if items:
        players = req.get("raid", {}).get("parties", [{}])[0].get("players", [])
        if players:
            players[0].setdefault("equipment", {})["items"] = items
    return req


def set_target_count(req: dict, count: int) -> dict:
    r = copy.deepcopy(req)
    targets = r.setdefault("encounter", {}).setdefault("targets", [])
    if targets:
        template = copy.deepcopy(targets[0])
        r["encounter"]["targets"] = [copy.deepcopy(template) for _ in range(count)]
    return r


def add_bonus_stat(req: dict, enum_idx: int, amount: float) -> dict:
    r = copy.deepcopy(req)
    player = r["raid"]["parties"][0]["players"][0]
    bonus = player.setdefault("bonusStats", {}).setdefault("stats", [0.0] * 40)
    if len(bonus) <= enum_idx:
        bonus.extend([0.0] * (enum_idx + 1 - len(bonus)))
    bonus[enum_idx] = float(bonus[enum_idx]) + amount
    return r


def calibrate_profile(cli_path: str, req: dict, role: str, workers: int) -> tuple[float, dict[str, float]]:
    base_dps = run_sim(cli_path, req)
    stats_to_test = ROLE_STATS[role]

    def eval_stat(stat_key: str) -> tuple[str, float]:
        enum_idx, added, unit_div = STAT_ENUM[stat_key]
        mod_req = add_bonus_stat(req, enum_idx, added)
        mod_dps = run_sim(cli_path, mod_req)
        per_unit = max(0.0, (mod_dps - base_dps) / unit_div)
        return stat_key, per_unit

    raw_weights: dict[str, float] = {}
    with ThreadPoolExecutor(max_workers=workers) as ex:
        for k, v in ex.map(eval_stat, stats_to_test):
            raw_weights[k] = v

    # Normalize to primary stat (SP = 1.0 for caster, AP/RAP = 1.0 for physical)
    anchor = "SP" if role == "caster" else ("RAP" if role == "ranged" else "AP")
    norm = raw_weights.get(anchor, 0.0)
    if norm <= 0.0001:
        norm = 1.0

    normalized = {k: round(v / norm, 2) for k, v in raw_weights.items() if v > 0.0001}
    return base_dps, normalized


def format_gsf_string(weights: dict[str, float]) -> str:
    return ", ".join(f"{k}={v:.2f}" for k, v in weights.items())


def main() -> int:
    parser = argparse.ArgumentParser(description="Calibrate GearSimForever ST & AoE stat weights via wowsimcli.")
    parser.add_argument("--cli", required=True, help="Path to wowsimcli.exe")
    parser.add_argument("--base-sim", required=True, help="Base RaidSimRequest JSON exported from wowsims.com/forever")
    parser.add_argument("--char-json", help="Optional character JSON exported from GearSimForever")
    parser.add_argument("--role", choices=["caster", "melee", "ranged"], default="caster", help="Stat set to calibrate")
    parser.add_argument("--iterations", type=int, default=2000, help="Iterations per sim (default: 2000)")
    parser.add_argument("--aoe-targets", type=int, default=3, help="Target count for AoE calibration (0 to skip)")
    parser.add_argument("--workers", type=int, default=4, help="Parallel wowsimcli workers (default: 4)")
    args = parser.parse_args()

    base_req = json.loads(Path(args.base_sim).read_text(encoding="utf-8"))
    if args.char_json:
        char_export = json.loads(Path(args.char_json).read_text(encoding="utf-8"))
        base_req = merge_gear(base_req, char_export)

    base_req.setdefault("simOptions", {})["iterations"] = args.iterations

    print(f"Running Single Target calibration ({args.iterations} iterations, role={args.role})...")
    st_req = set_target_count(base_req, 1)
    st_dps, st_weights = calibrate_profile(args.cli, st_req, args.role, args.workers)
    print(f"\n[Single Target] Baseline DPS: {st_dps:.2f}")
    print("Paste into GearSimForever -> Stat Weights -> Import Weights (Single Target):")
    print("  " + format_gsf_string(st_weights))

    if args.aoe_targets and args.aoe_targets > 1:
        print(f"\nRunning AoE calibration ({args.aoe_targets} targets, {args.iterations} iterations)...")
        aoe_req = set_target_count(base_req, args.aoe_targets)
        aoe_dps, aoe_weights = calibrate_profile(args.cli, aoe_req, args.role, args.workers)
        print(f"\n[AoE - {args.aoe_targets} Targets] Baseline DPS: {aoe_dps:.2f}")
        print("Paste into GearSimForever -> Stat Weights -> Import Weights (AoE):")
        print("  " + format_gsf_string(aoe_weights))

    return 0


if __name__ == "__main__":
    sys.exit(main())
