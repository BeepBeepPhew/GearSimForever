#!/usr/bin/env python3
"""
GearSimForever — 1-Command Data & Simulator Refresh Pipeline.

Refreshes cached upstream data for new WoW Forever phases or class patches:
  1. Downloads latest db.json from github.com/wowsims/forever
  2. Downloads latest Classic + Forever quest, NPC, and zone map tables from github.com/Questie/QuestieDB
  3. Regenerates GearDB.lua (items, factions, exact quest levels, quest chains, and map pins)
  4. Optionally (--with-sim) downloads the latest wowsimcli.exe release and runs batch ST/AoE calibration

Usage:
  python tools/update_all.py             # Refresh GearDB.lua only (~5 seconds)
  python tools/update_all.py --with-sim  # Also update wowsimcli.exe & run ST/AoE calibration (~45 seconds)
"""
import argparse
import json
import os
import platform
import stat
import subprocess
import sys
import urllib.request
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TOOLS = ROOT / "tools"
CACHE = TOOLS / "cache"
CACHE.mkdir(parents=True, exist_ok=True)

HEADERS = {"User-Agent": "GearSimForever-Updater"}

DATA_DOWNLOADS = {
    "db.json":                "https://raw.githubusercontent.com/wowsims/forever/master/assets/database/db.json",
    "classicQuestDB.lua":     "https://raw.githubusercontent.com/Questie/QuestieDB/master/data/Classic/classicQuestDB.lua",
    "foreverQuestDB.lua":     "https://raw.githubusercontent.com/Questie/QuestieDB/master/data/Forever/foreverQuestDB.lua",
    "foreverBaseQuest.lua":   "https://raw.githubusercontent.com/Questie/QuestieDB/master/src/corrections/Forever/generated/foreverBaseQuest.lua",
    "foreverQuestTraces.lua": "https://raw.githubusercontent.com/Questie/QuestieDB/master/src/corrections/Forever/traces/foreverQuestTraces.lua",
    "foreverQuestFixes.lua":  "https://raw.githubusercontent.com/Questie/QuestieDB/master/src/corrections/Forever/foreverQuestFixes.lua",
    "areaIdToUiMapId.lua":    "https://raw.githubusercontent.com/Questie/QuestieDB/master/support/Forever/Zones/areaIdToUiMapId.lua",
    "classicNpcDB.lua":       "https://raw.githubusercontent.com/Questie/QuestieDB/master/data/Classic/classicNpcDB.lua",
    "foreverBaseNpc.lua":     "https://raw.githubusercontent.com/Questie/QuestieDB/master/src/corrections/Forever/generated/foreverBaseNpc.lua",
}


def download(url: str, dest: Path):
    print(f"  Fetching {dest.name} ...")
    req = urllib.request.Request(url, headers=HEADERS)
    with urllib.request.urlopen(req, timeout=60) as r:
        dest.write_bytes(r.read())


def _wowsimcli_asset_and_binary():
    sys_name = platform.system().lower()
    mach = platform.machine().lower()
    arch = "arm64" if mach in ("arm64", "aarch64") else "amd64"
    if sys_name == "darwin":
        return f"wowsimcli_darwin_{arch}.zip", "wowsimcli"
    if sys_name == "linux":
        return f"wowsimcli_linux_{arch}.zip", "wowsimcli"
    return f"wowsimcli_windows_{arch}.zip", "wowsimcli.exe"


def update_wowsimcli():
    print("[3/4] Checking latest wowsimcli release from github.com/wowsims/forever ...")
    req = urllib.request.Request("https://api.github.com/repos/wowsims/forever/releases/latest", headers=HEADERS)
    rel = json.loads(urllib.request.urlopen(req, timeout=20).read().decode("utf-8"))
    tag = rel.get("tag_name", "unknown")
    asset_name, bin_name = _wowsimcli_asset_and_binary()
    asset = next((a for a in rel.get("assets", []) if a.get("name") == asset_name), None)
    if not asset:
        print(f"  WARNING: {asset_name} not found in release {tag}")
        return
    zpath = CACHE / asset_name
    download(asset["browser_download_url"], zpath)
    with zipfile.ZipFile(zpath) as zf:
        zf.extractall(CACHE)
    cli_path = CACHE / bin_name
    if cli_path.exists() and os.name != "nt":
        cli_path.chmod(cli_path.stat().st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)
    print(f"  Updated {bin_name} to {tag}")


def main():
    parser = argparse.ArgumentParser(description="Refresh GearSimForever data & optional WoWSims calibration.")
    parser.add_argument("--with-sim", action="store_true", help="Also download latest wowsimcli and re-run ST/AoE calibration")
    parser.add_argument("--skip-download", action="store_true", help="Regenerate from existing cached files without downloading")
    parser.add_argument("--download-only", action="store_true", help="Only download upstream files (and wowsimcli if --with-sim) into tools/cache")
    args = parser.parse_args()

    if not args.skip_download:
        print("[1/4] Downloading latest WoWSims Forever & QuestieDB upstream files ...")
        for fname, url in DATA_DOWNLOADS.items():
            download(url, CACHE / fname)
        if args.with_sim:
            update_wowsimcli()
    else:
        print("[1/4] Skipping downloads (--skip-download).")

    if args.download_only:
        print("Download complete (--download-only).")
        return

    print("[2/4] Regenerating GearDB.lua & EnchantDB.lua ...")
    subprocess.run([sys.executable, str(TOOLS / "generate_geardb.py")], check=True)
    subprocess.run([sys.executable, str(TOOLS / "generate_enchantdb.py")], check=True)

    if args.with_sim:
        print("[4/4] Running batch ST & AoE stat-weight calibration ...")
        subprocess.run([sys.executable, str(TOOLS / "batch_calibrate_siml.py")], check=True)
        subprocess.run([sys.executable, str(TOOLS / "calibrate_json_specs.py")], check=True)
        print("Calibration complete! Review tools/cache/siml_specs/calibrated_weights.json and tools/cache/json_specs/calibrated_json_weights.json.")
    else:
        print("Done! (Pass --with-sim to also refresh wowsimcli.exe and re-run stat-weight sims.)")


if __name__ == "__main__":
    main()
