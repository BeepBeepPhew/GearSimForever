#!/usr/bin/env python3
"""
Generate GearDB.lua for GearSimForever directly from wowsims/forever's db.json.
Produces a compact, high-signal Lua table of dungeons, quests, raids, crafted items
(with profession & recipe info), reputation, and PvP upgrades across levels 15-60.
"""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DB_PATH = ROOT / "tools" / "cache" / "db.json"
CLASSIC_QDB_PATH = ROOT / "tools" / "cache" / "classicQuestDB.lua"
FOREVER_QDB_PATH = ROOT / "tools" / "cache" / "foreverQuestDB.lua"
FOREVER_BASE_Q_PATH = ROOT / "tools" / "cache" / "foreverBaseQuest.lua"
FOREVER_TRACE_Q_PATH = ROOT / "tools" / "cache" / "foreverQuestTraces.lua"
FOREVER_FIX_Q_PATH = ROOT / "tools" / "cache" / "foreverQuestFixes.lua"
AREA_MAP_PATH = ROOT / "tools" / "cache" / "areaIdToUiMapId.lua"
CLASSIC_NPC_PATH = ROOT / "tools" / "cache" / "classicNpcDB.lua"
FOREVER_NPC_PATH = ROOT / "tools" / "cache" / "foreverBaseNpc.lua"
OUT_PATH = ROOT / "GearDB.lua"

# Exact Classic + WoW Forever Dungeon level ranges & outdoor entrance coords:
# (minEntry, recMin, recMax, uiMapID, x, y)
DUNGEON_LEVELS = {
    "Ragefire Chasm":            (8,  13, 18, 1454, 52.8, 49.0),
    "The Hall of Thanes":        (10, 13, 18, 1426, 49.5, 45.0),
    "The Deadmines":             (10, 17, 24, 1436, 42.6, 71.7),
    "Wailing Caverns":           (10, 17, 24, 1413, 46.0, 35.7),
    "Ruins of Lordaeron":        (12, 15, 22, 1420, 61.8, 65.0),
    "Shadowfang Keep":           (14, 22, 30, 1421, 44.8, 67.8),
    "Blackfathom Deeps":         (15, 24, 32, 1440, 14.5, 14.2),
    "The Stockade":              (15, 24, 32, 1453, 50.5, 66.5),
    "Excavation Site: Wetlands": (20, 24, 30, 1437, 38.5, 52.0),
    "City of Dalaran":           (22, 25, 32, 1416, 15.5, 74.0),
    "Gnomeregan":                (19, 29, 38, 1426, 24.0, 39.8),
    "Razorfen Kraul":            (19, 29, 38, 1413, 42.0, 89.5),
    "Scarlet Monastery":         (21, 30, 45, 1420, 85.3, 32.2),
    "The Drowned City":          (30, 33, 40, 1434, 23.0, 22.0),
    "Razorfen Downs":            (25, 37, 46, 1413, 49.0, 94.0),
    "Krol'dok Stronghold":       (35, 39, 45, 1418, 42.0, 52.0),
    "Uldaman":                   (30, 41, 51, 1418, 42.8, 13.4),
    "Zul'Farrak":                (35, 44, 54, 1446, 38.8, 20.0),
    "Maraudon":                  (35, 46, 55, 1443, 29.1, 62.5),
    "Alcaz Prison":              (43, 47, 53, 1445, 76.5, 18.5),
    "The Temple of Atal'Hakkar": (40, 50, 56, 1435, 70.0, 53.0),
    "Sunken Temple":             (40, 50, 56, 1435, 70.0, 53.0),
    "Blackrock Depths":          (42, 52, 60, 1428, 29.4, 38.3),
    "Blackmaw Hold":             (50, 54, 59, 1447, 42.0, 24.0),
    "Blackrock Spire":           (45, 55, 60, 1428, 29.4, 38.3),
    "Lower Blackrock Spire":     (45, 55, 60, 1428, 29.4, 38.3),
    "Upper Blackrock Spire":     (50, 58, 60, 1428, 29.4, 38.3),
    "Dire Maul":                 (45, 56, 60, 1444, 59.0, 44.5),
    "Scholomance":               (45, 58, 60, 1422, 69.0, 73.0),
    "Stratholme":                (45, 58, 60, 1423, 30.8, 14.4),
    "The Shaper's Terrace":      (54, 58, 60, 1449, 50.0, 15.0),
    # Classic Raids
    "Molten Core":               (55, 60, 60, 1428, 29.4, 38.3),
    "Onyxia's Lair":             (55, 60, 60, 1445, 52.0, 76.0),
    "Blackwing Lair":            (58, 60, 60, 1428, 29.4, 38.3),
    "Zul'Gurub":                 (58, 60, 60, 1434, 53.9, 17.6),
    "Ruins of Ahn'Qiraj":        (58, 60, 60, 1451, 29.0, 92.5),
    "Ahn'Qiraj":                 (58, 60, 60, 1451, 29.0, 92.5),
    "Naxxramas":                 (58, 60, 60, 1423, 39.5, 25.5),
}


def load_area_to_uimap():
    """Parse QuestieDB areaIdToUiMapId.lua -> { areaID: uiMapID }."""
    res = {}
    if not AREA_MAP_PATH.exists():
        return res
    for line in AREA_MAP_PATH.read_text(encoding="utf-8", errors="replace").splitlines():
        m = re.match(r"^\s*\[(\d+)\]\s*=\s*(\d+)", line)
        if m:
            aid, uid = int(m.group(1)), int(m.group(2))
            if uid > 0:
                res[aid] = uid
    return res


def load_npc_spawns(area_to_uimap: dict):
    """Parse QuestieDB classicNpcDB.lua + foreverBaseNpc.lua -> { npcId: (uiMapID, x, y) }."""
    res = {}
    # 1. Classic NPCs: [id] = {name, minH, maxH, minL, maxL, rank, {[areaId]={{x,y},...}}, ...}
    if CLASSIC_NPC_PATH.exists():
        pat_sp = re.compile(r"\[(\d+)\]\s*=\s*\{\{\s*([0-9.]+)\s*,\s*([0-9.]+)")
        for line in CLASSIC_NPC_PATH.read_text(encoding="utf-8", errors="replace").splitlines():
            m = re.match(r"^\s*\[(\d+)\]\s*=\s*\{", line)
            if not m:
                continue
            nid = int(m.group(1))
            ms = pat_sp.search(line)
            if ms:
                aid = int(ms.group(1))
                uid = area_to_uimap.get(aid)
                if uid:
                    res[nid] = (uid, round(float(ms.group(2)), 1), round(float(ms.group(3)), 1))

    # 2. Forever custom NPCs: [id] = { ... [npcKeys.spawns] = {[areaId] = {{x, y}, ...}} ... }
    if FOREVER_NPC_PATH.exists():
        cur_nid = None
        pat_sp = re.compile(r"\[(\d+)\]\s*=\s*\{\{\s*([0-9.]+)\s*,\s*([0-9.]+)")
        for line in FOREVER_NPC_PATH.read_text(encoding="utf-8", errors="replace").splitlines():
            mn = re.match(r"^\s*\[(\d+)\]\s*=\s*\{", line)
            if mn:
                cur_nid = int(mn.group(1))
                continue
            if cur_nid is not None and "npcKeys.spawns" in line:
                ms = pat_sp.search(line)
                if ms:
                    aid = int(ms.group(1))
                    uid = area_to_uimap.get(aid)
                    if uid:
                        res[cur_nid] = (uid, round(float(ms.group(2)), 1), round(float(ms.group(3)), 1))
    return res


def load_quest_starters():
    """Extract first quest-giver NPC ID per quest from classicQuestDB + foreverBaseQuest."""
    res = {}
    if CLASSIC_QDB_PATH.exists():
        # [qid] = {"name", {{npcId1,...}, ...}, ...}
        pat = re.compile(r'^\s*\[(\d+)\]\s*=\s*\{(?:"(?:\\.|[^"])*"|\'(?:\\.|[^\'])*\')\s*,\s*\{\s*\{\s*(\d+)')
        for line in CLASSIC_QDB_PATH.read_text(encoding="utf-8", errors="replace").splitlines():
            m = pat.match(line)
            if m:
                res[int(m.group(1))] = int(m.group(2))
    if FOREVER_BASE_Q_PATH.exists():
        cur_qid = None
        pat_s = re.compile(r"\[questKeys\.startedBy\]\s*=\s*\{\s*\{\s*(\d+)")
        for line in FOREVER_BASE_Q_PATH.read_text(encoding="utf-8", errors="replace").splitlines():
            mq = re.match(r"^\s*\[(\d+)\]\s*=\s*\{", line)
            if mq:
                cur_qid = int(mq.group(1))
                continue
            if cur_qid is not None and "questKeys.startedBy" in line:
                ms = pat_s.search(line)
                if ms:
                    res[cur_qid] = int(ms.group(1))
    return res


def load_quest_chains():
    """Parse quest names and prerequisite links (preQuestSingle/preQuestGroup) across Classic + Forever."""
    names = {}
    prereqs = {}

    # 1. Classic tabular format: [qid] = {"name", startedBy, finishedBy, reqL, qL, races, classes, objT, trig, obj, srcItem, preGroup, preSingle, ...}
    if CLASSIC_QDB_PATH.exists():
        text = CLASSIC_QDB_PATH.read_text(encoding="utf-8", errors="replace")
        for line in text.splitlines():
            m = re.match(r"^\s*\[(\d+)\]\s*=\s*\{(.*)\},?\s*$", line)
            if not m:
                continue
            qid = int(m.group(1))
            body = m.group(2)
            fields, cur, depth, in_str, qch, esc = [], [], 0, False, "", False
            for ch in body:
                if esc:
                    cur.append(ch); esc = False; continue
                if in_str:
                    cur.append(ch)
                    if ch == "\\": esc = True
                    elif ch == qch: in_str = False
                    continue
                if ch in ('"', "'"):
                    in_str = True; qch = ch; cur.append(ch)
                elif ch == "{":
                    depth += 1; cur.append(ch)
                elif ch == "}":
                    depth -= 1; cur.append(ch)
                elif ch == "," and depth == 0:
                    fields.append("".join(cur).strip()); cur = []
                    if len(fields) >= 14:
                        break
                else:
                    cur.append(ch)
            if len(fields) < 14 and cur:
                fields.append("".join(cur).strip())
            if fields:
                nm = fields[0].strip()
                if len(nm) >= 2 and nm[0] in ('"', "'") and nm[-1] == nm[0]:
                    names[qid] = nm[1:-1].replace('\\"', '"').replace("\\'", "'")
            # Field 12 (0-based 11) = preQuestGroup, Field 13 (0-based 12) = preQuestSingle
            for idx in (12, 11):
                if len(fields) > idx and fields[idx] != "nil":
                    mp = re.search(r"(\d+)", fields[idx])
                    if mp:
                        prereqs[qid] = int(mp.group(1))
                        break

    # 2. Forever keyed tables (Base -> Traces -> Fixes)
    for path in (FOREVER_BASE_Q_PATH, FOREVER_TRACE_Q_PATH, FOREVER_FIX_Q_PATH):
        if not path.exists():
            continue
        text = path.read_text(encoding="utf-8", errors="replace")
        cur_qid = None
        for line in text.splitlines():
            mq = re.match(r"^\s*\[(\d+)\]\s*=\s*\{", line)
            if mq:
                cur_qid = int(mq.group(1))
                continue
            if cur_qid is not None:
                mn = re.search(r'\[questKeys\.name\]\s*=\s*"((?:\\.|[^"])*)"', line)
                if mn:
                    names[cur_qid] = mn.group(1).replace('\\"', '"')
                mp = re.search(r"\[questKeys\.(?:preQuestSingle|preQuestGroup)\]\s*=\s*\{\s*(\d+)", line)
                if mp:
                    prereqs[cur_qid] = int(mp.group(1))

    return names, prereqs


def resolve_chain(qid: int, names: dict, prereqs: dict, quest_starters: dict, npc_spawns: dict):
    """Walk prereqs back to Step 1 -> (immediate_pq, chain_len, start_name, sm, sx, sy) or None."""
    if not qid or qid not in prereqs:
        return None
    immediate_pq = prereqs[qid]
    cur = qid
    visited = {cur}
    steps = 1
    while cur in prereqs:
        nxt = prereqs[cur]
        if not nxt or nxt in visited or steps >= 20:
            break
        visited.add(nxt)
        cur = nxt
        steps += 1
    if steps < 2:
        return None
    start_name = names.get(cur) or f"Quest #{cur}"
    sm, sx, sy = None, None, None
    sn = quest_starters.get(cur)
    if sn and sn in npc_spawns:
        sm, sx, sy = npc_spawns[sn]
    return (immediate_pq, steps, start_name, sm, sx, sy)


def load_questie_levels():
    """Parse QuestieDB classicQuestDB.lua + foreverQuestDB.lua -> { questId: (requiredLevel, questLevel) }."""
    res = {}
    for path in (CLASSIC_QDB_PATH, FOREVER_QDB_PATH):
        if not path.exists():
            continue
        text = path.read_text(encoding="utf-8", errors="replace")
        for line in text.splitlines():
            m = re.match(r"^\s*\[(\d+)\]\s*=\s*\{(.*)\},?\s*$", line)
            if not m:
                continue
            qid = int(m.group(1))
            body = m.group(2)
            fields, cur, depth, in_str, qch, esc = [], [], 0, False, "", False
            for ch in body:
                if esc:
                    cur.append(ch); esc = False; continue
                if in_str:
                    cur.append(ch)
                    if ch == "\\": esc = True
                    elif ch == qch: in_str = False
                    continue
                if ch in ('"', "'"):
                    in_str = True; qch = ch; cur.append(ch)
                elif ch == "{":
                    depth += 1; cur.append(ch)
                elif ch == "}":
                    depth -= 1; cur.append(ch)
                elif ch == "," and depth == 0:
                    fields.append("".join(cur).strip()); cur = []
                    if len(fields) >= 6:
                        break
                else:
                    cur.append(ch)
            if len(fields) < 6 and cur:
                fields.append("".join(cur).strip())
            if len(fields) >= 5:
                try:
                    req_lvl = int(fields[3]) if fields[3] != "nil" else 0
                    q_lvl = int(fields[4]) if fields[4] != "nil" else 0
                    if req_lvl > 0 or q_lvl > 0:
                        res[qid] = (max(0, req_lvl), max(0, q_lvl))
                except ValueError:
                    pass

    # Layer WoW Forever custom quest tables ([qid] = { [questKeys.requiredLevel] = X, [questKeys.questLevel] = Y })
    for path in (FOREVER_BASE_Q_PATH, FOREVER_TRACE_Q_PATH, FOREVER_FIX_Q_PATH):
        if not path.exists():
            continue
        text = path.read_text(encoding="utf-8", errors="replace")
        cur_qid = None
        for line in text.splitlines():
            mq = re.match(r"^\s*\[(\d+)\]\s*=\s*\{", line)
            if mq:
                cur_qid = int(mq.group(1))
                continue
            if cur_qid is not None:
                mr = re.search(r"\[questKeys\.requiredLevel\]\s*=\s*(-?\d+)", line)
                ml = re.search(r"\[questKeys\.questLevel\]\s*=\s*(-?\d+)", line)
                if mr or ml:
                    prev_r, prev_l = res.get(cur_qid, (0, 0))
                    new_r = max(0, int(mr.group(1))) if mr else prev_r
                    new_l = max(0, int(ml.group(1))) if ml else prev_l
                    res[cur_qid] = (new_r, new_l)
    return res

PROF_NAMES = {
    1: "Alchemy",
    2: "Blacksmithing",
    3: "Enchanting",
    4: "Engineering",
    8: "Leatherworking",
    11: "Tailoring",
}

PROF_RECIPE_PREFIX = {
    1: "Recipe",
    2: "Plans",
    3: "Formula",
    4: "Schematic",
    8: "Pattern",
    11: "Pattern",
}

# Exact WoW Standing IDs used in wowsims/forever db.json
REP_LEVELS = {
    4: "Neutral",
    5: "Friendly",
    6: "Honored",
    7: "Revered",
    8: "Exalted",
}

RAID_ZONE_KEYWORDS = {
    "molten core", "onyxia", "blackwing lair", "zul'gurub",
    "ruins of ahn'qiraj", "temple of ahn'qiraj", "ahn'qiraj",
    "naxxramas", "karazhan", "emerald", "scarlet enclave",
    "hyjal summit", "the barrow deeps",
}

# Curated recipe acquisition hints for iconic crafted gear
CURATED_RECIPE_HINTS = {
    "Dreamweave Vest": "Tailoring Trainer (225)",
    "Dreamweave Gloves": "Tailoring Trainer (225)",
    "Dreamweave Circlet": "Tailoring Trainer (250)",
    "Truefaith Vestments": "Drop: Balnazzar (Stratholme Live)",
    "Robe of the Archmage": "Drop: Firebrand Pyromancer (LBRS)",
    "Robe of the Void": "Drop: Darkmaster Gandling (Scholomance)",
    "Robe of the Winter Night": "Drop: Cobalt Mageweaver (Winterspring)",
    "Felcloth Gloves": "World Drop (Lvl 52-60)",
    "Bloodvine Vest": "Vendor: Rin'wosho (Zandalar Tribe - Revered)",
    "Bloodvine Leggings": "Vendor: Rin'wosho (Zandalar Tribe - Honored)",
    "Bloodvine Boots": "Vendor: Rin'wosho (Zandalar Tribe - Friendly)",
    "Hide of the Wild": "Drop: Knot Thimblejack's Cache (Dire Maul North)",
    "Lionheart Helm": "World Drop / Raid Bosses (Lvl 58-60)",
    "Titanic Leggings": "World Drop / Raid Bosses (Lvl 60)",
    "Stronghold Gauntlets": "World Drop (Lvl 55-60)",
    "Devilsaur Leggings": "Drop: Ooze / Cloned Ooze (Un'Goro Crater)",
    "Devilsaur Gauntlets": "Drop: Ooze / Cloned Ooze (Un'Goro Crater)",
    "Corehound Boots": "Vendor: Lokhtos Darkbargainer (Thorium Brotherhood - Friendly)",
    "Flarecore Leggings": "Vendor: Lokhtos Darkbargainer (Thorium Brotherhood - Revered)",
    "Black Amnesty": "Vendor: Lokhtos Darkbargainer (Thorium Brotherhood - Exalted)",
    "Nightfall": "Vendor: Lokhtos Darkbargainer (Thorium Brotherhood - Exalted)",
    "Alchemist's Stone": "Quest / Vendor (Alchemy 300)",
    "Smoking Heart of the Mountain": "Drop: Lord Roccor (BRD)",
}


def lua_escape(s: str) -> str:
    return (
        s.replace("\\", "\\\\")
         .replace('"', '\\"')
         .replace("\n", " ")
         .replace("\r", "")
    )


def detect_faction(it: dict):
    """Return 'A' (Alliance only), 'H' (Horde only), or None (both factions)."""
    fr = it.get("factionRestriction")
    if fr == 1:
        return "A"
    if fr == 2:
        return "H"
    sources = it.get("sources") or []
    if not sources:
        return None
    factions_seen = set()
    has_neutral = False
    for s in sources:
        if "drop" in s or "crafted" in s:
            has_neutral = True
        else:
            for key in ("quest", "soldBy", "pvp"):
                if key in s:
                    fv = s[key].get("faction")
                    if fv in (1, 2):
                        factions_seen.add(fv)
                    else:
                        has_neutral = True
    if not has_neutral and len(factions_seen) == 1:
        return "A" if 1 in factions_seen else "H"

    # Fallback: detect faction-locked Classic/Forever PvP & BG item names when db.json omits faction
    nlow = (it.get("name") or "").lower()
    ALLY_PVP_PREFIXES = (
        "stormpike ", "silverwing ", "arathor ", "grand marshal's ", "field marshal's ",
        "marshal's ", "lieutenant commander's ", "knight-captain's ", "knight-lieutenant's ",
        "knight's ", "master sergeant's ", "sergeant's ", "corporal's ", "private's ",
    )
    HORDE_PVP_PREFIXES = (
        "frostwolf ", "warsong ", "defiler's ", "high warlord's ", "warlord's ",
        "general's ", "champion's ", "legionnaire's ", "blood guard's ", "stone guard's ",
        "senior sergeant's ", "first sergeant's ", "grunt's ", "scout's ",
    )
    if any(nlow.startswith(p) for p in ALLY_PVP_PREFIXES):
        return "A"
    if any(nlow.startswith(p) for p in HORDE_PVP_PREFIXES):
        return "H"
    return None


def build_source(it: dict, zones: dict, raid_zone_ids: set, npcs: dict, factions: dict, quest_levels: dict, area_to_uimap: dict, npc_spawns: dict, quest_starters: dict, quest_names: dict, quest_prereqs: dict):
    """Return (category, source_str, prof_name, recipe_name, recipe_src, rep_req, q_min, q_lvl, map_id, mx, my, qid, chain_info) or None."""
    sources = it.get("sources") or []
    if not sources:
        return None

    name = it.get("name", "")

    # Always extract Reputation requirement if present (even alongside crafted/soldBy/pvp!)
    rep_req = None
    for s in sources:
        if "rep" in s:
            r = s["rep"]
            fname = factions.get(r.get("repFactionId"), "Reputation")
            rlvl = REP_LEVELS.get(r.get("repLevel"), "Reputation")
            rep_req = f"{fname} ({rlvl})"
            break

    # Priority: crafted > drop > quest > rep > pvp > soldBy
    for s in sources:
        if "crafted" in s:
            c = s["crafted"]
            pid = c.get("profession", 0)
            prof = PROF_NAMES.get(pid, "Crafted")
            prefix = PROF_RECIPE_PREFIX.get(pid, "Recipe")
            recipe_name = f"{prefix}: {name}"
            recipe_src = CURATED_RECIPE_HINTS.get(name)
            return ("CRAFTED", f"{prof} (Crafted)", prof, recipe_name if recipe_src else None, recipe_src, rep_req, None, None, None, None, None, None, None)

    for s in sources:
        if "drop" in s:
            d = s["drop"]
            zid = d.get("zoneId")
            zname = zones.get(zid, "")
            nid = d.get("npcId")
            nname = npcs.get(nid, d.get("otherName", ""))
            is_raid = (
                (zid in raid_zone_ids)
                or (d.get("difficulty") == 2)
                or any(rk in zname.lower() for rk in RAID_ZONE_KEYWORDS)
            )
            cat = "RAID" if is_raid else "DUNGEON"
            if zname and nname:
                src = f"{zname} ({nname})"
            elif zname:
                src = zname
            elif nname:
                src = f"Drop: {nname}"
            else:
                src = "World Drop"
            # Resolve map pin: Dungeon/Raid entrance > outdoor NPC spawn > zone map
            mid, mx, my = None, None, None
            if zname in DUNGEON_LEVELS:
                _, _, _, mid, mx, my = DUNGEON_LEVELS[zname]
            elif nid and nid in npc_spawns:
                mid, mx, my = npc_spawns[nid]
            elif zid and zid in area_to_uimap:
                mid = area_to_uimap[zid]
            return (cat, src, None, None, None, rep_req, None, None, mid, mx, my, None, None)

    for s in sources:
        if "quest" in s:
            q = s["quest"]
            qname = q.get("name", "Quest")
            zid = q.get("zoneId")
            zname = zones.get(zid, "")
            src = f"Quest: {qname}" + (f" ({zname})" if zname else "")
            qid = q.get("id")
            q_min, q_lvl = quest_levels.get(qid, (None, None))
            mid, mx, my = None, None, None
            starter_npc = quest_starters.get(qid)
            if starter_npc and starter_npc in npc_spawns:
                mid, mx, my = npc_spawns[starter_npc]
            elif zname in DUNGEON_LEVELS:
                _, _, _, mid, mx, my = DUNGEON_LEVELS[zname]
            elif zid and zid in area_to_uimap:
                mid = area_to_uimap[zid]
            chain_info = resolve_chain(qid, quest_names, quest_prereqs, quest_starters, npc_spawns)
            return ("QUEST", src, None, None, None, rep_req, q_min, q_lvl, mid, mx, my, qid, chain_info)

    if rep_req:
        return ("DUNGEON", f"Rep: {rep_req}", None, None, None, rep_req, None, None, None, None, None, None, None)

    for s in sources:
        if "pvp" in s:
            nlow = name.lower()
            PVP_PREFIX_RANKS = (
                ("grand marshal's", "PvP Rank 14 (Grand Marshal)"),
                ("high warlord's", "PvP Rank 14 (High Warlord)"),
                ("field marshal's", "PvP Rank 13 (Field Marshal)"),
                ("warlord's", "PvP Rank 13 (Warlord)"),
                ("marshal's", "PvP Rank 12 (Marshal)"),
                ("general's", "PvP Rank 12 (General)"),
                ("lieutenant commander's", "PvP Rank 10 (Lt. Commander)"),
                ("champion's", "PvP Rank 10 (Champion)"),
                ("knight-captain's", "PvP Rank 8 (Knight-Captain)"),
                ("legionnaire's", "PvP Rank 8 (Legionnaire)"),
                ("knight-lieutenant's", "PvP Rank 7 (Knight-Lieutenant)"),
                ("blood guard's", "PvP Rank 7 (Blood Guard)"),
                ("knight's", "PvP Rank 6 (Knight)"),
                ("stone guard's", "PvP Rank 6 (Stone Guard)"),
                ("master sergeant's", "PvP Rank 4 (Master Sergeant)"),
                ("senior sergeant's", "PvP Rank 4 (Senior Sergeant)"),
                ("sergeant's", "PvP Rank 3 (Sergeant)"),
                ("first sergeant's", "PvP Rank 3 (First Sergeant)"),
            )
            pvp_req = rep_req or next((lbl for pref, lbl in PVP_PREFIX_RANKS if nlow.startswith(pref)), None)
            if not pvp_req:
                if nlow.startswith("stormpike "): pvp_req = "Stormpike Guard (AV)"
                elif nlow.startswith("frostwolf "): pvp_req = "Frostwolf Clan (AV)"
                elif nlow.startswith("silverwing "): pvp_req = "Silverwing Sentinels (WSG)"
                elif nlow.startswith("warsong "): pvp_req = "Warsong Outriders (WSG)"
                elif nlow.startswith("arathor "): pvp_req = "League of Arathor (AB)"
                elif nlow.startswith("defiler's "): pvp_req = "The Defilers (AB)"
                else: pvp_req = "PvP / Honor Vendor"
            return ("VENDOR", "PvP Vendor", None, None, None, pvp_req, None, None, None, None, None, None, None)

    # SoldBy (handle dual-faction vendors cleanly so Alliance gets Ironforge/Stormwind and Horde gets Orgrimmar/TB!)
    sold_list = [s["soldBy"] for s in sources if "soldBy" in s]
    if sold_list:
        PVP_RANK_VENDORS = {
            "sergeant major clate", "lieutenant jackspring", "master sergeant biggins", "officer areyn",
            "lady palanseer", "brave stonehide", "first sergeant hola'mahi", "stone guard zarg",
            "captain o'neal", "marshal mcbryde", "blood guard hini'wana", "legionnaire teena",
        }
        BG_REP_VENDORS = {
            "illiyana moonblaze": "Silverwing Sentinels (WSG)",
            "kelm hargunth": "Warsong Outriders (WSG)",
            "samuel hawke": "League of Arathor (AB)",
            "rutherford twyn": "The Defilers (AB)",
            "gaelden hammersmith": "Stormpike Guard (AV)",
            "thanthaldis snowgleam": "Stormpike Guard (AV)",
            "grunnda wolfheart": "Frostwolf Clan (AV)",
            "jekyll flandring": "Frostwolf Clan (AV)",
        }

        def fmt_vendor(sb):
            nid = sb.get("npcId")
            nname = sb.get("npcName") or npcs.get(nid, "Vendor")
            zid = sb.get("zoneId")
            zname = zones.get(zid, "")
            s_str = f"Vendor: {nname}" + (f" ({zname})" if zname else "")
            vmid, vmx, vmy = None, None, None
            if nid and nid in npc_spawns:
                vmid, vmx, vmy = npc_spawns[nid]
            elif zid and zid in area_to_uimap:
                vmid = area_to_uimap[zid]
            return s_str, vmid, vmx, vmy, nname.lower()

        horde_v = next((v for v in sold_list if v.get("faction") == 2), None)
        ally_v  = next((v for v in sold_list if v.get("faction") == 1), None)
        primary_v = horde_v or sold_list[0]
        src, mid, mx, my, p_low = fmt_vendor(primary_v)
        alt_ally = None
        a_low = ""
        if ally_v and ally_v is not primary_v:
            sa, ma, xa, ya, a_low = fmt_vendor(ally_v)
            alt_ally = (sa, ma, xa, ya)

        # Infer exact BG Reputation Standing (Honored/Revered/Exalted) or exact PvP Rank (Rank 3-14)
        if not rep_req:
            nlow = name.lower()
            qual = it.get("quality", 1)
            itype = it.get("type", 0)
            # 1. Exact PvP Rank from Classic/Forever rank-title prefixes
            PVP_PREFIX_RANKS = (
                ("grand marshal's", "PvP Rank 14 (Grand Marshal)"),
                ("high warlord's", "PvP Rank 14 (High Warlord)"),
                ("field marshal's", "PvP Rank 13 (Field Marshal)"),
                ("warlord's", "PvP Rank 13 (Warlord)"),
                ("marshal's", "PvP Rank 12 (Marshal)"),
                ("general's", "PvP Rank 12 (General)"),
                ("lieutenant commander's", "PvP Rank 10 (Lt. Commander)"),
                ("champion's", "PvP Rank 10 (Champion)"),
                ("knight-captain's", "PvP Rank 8 (Knight-Captain)"),
                ("legionnaire's", "PvP Rank 8 (Legionnaire)"),
                ("knight-lieutenant's", "PvP Rank 7 (Knight-Lieutenant)"),
                ("blood guard's", "PvP Rank 7 (Blood Guard)"),
                ("knight's", "PvP Rank 6 (Knight)"),
                ("stone guard's", "PvP Rank 6 (Stone Guard)"),
                ("master sergeant's", "PvP Rank 4 (Master Sergeant)"),
                ("senior sergeant's", "PvP Rank 4 (Senior Sergeant)"),
                ("sergeant's", "PvP Rank 3 (Sergeant)"),
                ("first sergeant's", "PvP Rank 3 (First Sergeant)"),
            )
            matched_rank = next((lbl for pref, lbl in PVP_PREFIX_RANKS if nlow.startswith(pref)), None)
            if matched_rank:
                rep_req = matched_rank
            else:
                bg_fac = BG_REP_VENDORS.get(p_low) or BG_REP_VENDORS.get(a_low)
                if bg_fac:
                    if "(WSG)" in bg_fac:
                        standing = "Exalted" if qual >= 4 else ("Revered" if itype in (13, 14) else "Honored")
                    elif "(AB)" in bg_fac:
                        standing = "Exalted" if qual >= 4 else ("Revered" if itype in (10, 4) else "Honored")
                    else:  # (AV)
                        standing = "Exalted" if qual >= 4 else ("Revered" if itype in (13, 14, 11, 12) else "Honored")
                    rep_req = f"{bg_fac} - {standing}"
                elif p_low in PVP_RANK_VENDORS or a_low in PVP_RANK_VENDORS or any("pvp" in s for s in sources):
                    rep_req = "PvP Rank / Honor"

        return ("VENDOR", src, None, None, None, rep_req, None, None, mid, mx, my, None, None, alt_ally)

    return None


def main():
    data = json.loads(DB_PATH.read_text(encoding="utf-8"))
    zones = {z["id"]: z["name"] for z in data.get("zones", []) if "id" in z and "name" in z}
    raid_zone_ids = {z["id"] for z in data.get("zones", []) if "id" in z and z.get("instanceType") == 2}
    npcs = {n["id"]: n["name"] for n in data.get("npcs", []) if "id" in n and "name" in n}
    factions = {f["id"]: f["name"] for f in data.get("factions", []) if "id" in f and "name" in f}
    quest_levels = load_questie_levels()
    area_to_uimap = load_area_to_uimap()
    npc_spawns = load_npc_spawns(area_to_uimap)
    quest_starters = load_quest_starters()
    quest_names, quest_prereqs = load_quest_chains()

    entries = []
    seen_ids = set()
    exact_q_matched = 0
    pinned_count = 0
    chain_count = 0

    for it in data.get("items", []):
        iid = it.get("id")
        if not iid or iid in seen_ids:
            continue
        quality = it.get("quality", 1)
        # Skip grey/white items
        if quality < 2:
            continue
        info = build_source(it, zones, raid_zone_ids, npcs, factions, quest_levels, area_to_uimap, npc_spawns, quest_starters, quest_names, quest_prereqs)
        if not info:
            continue
        cat, src, prof, rname, rsrc, rep_req, q_min, q_lvl, mid, mx, my, qid, chain_info = info[:13]
        alt_ally = info[13] if len(info) > 13 else None

        # Exact level priority: item reqLvl > Questie questLevel > ilvl - 5
        ilvl = 0
        scaling = it.get("scalingOptions") or {}
        if "0" in scaling:
            ilvl = scaling["0"].get("ilvl", 0)
        lvl = it.get("reqLvl") or (q_lvl if (q_lvl and q_lvl > 0) else max(1, ilvl - 5))
        if lvl < 10:
            continue

        # Keep ALL Rare+ (quality >= 3) with sources, Crafted/Quest/Vendor Uncommon (quality == 2),
        # plus Lvl 10-19 Dungeon/PvP Uncommon staples for the 19 Twink bracket.
        if quality == 2 and cat not in ("CRAFTED", "QUEST", "VENDOR") and not (lvl <= 19 and cat in ("DUNGEON", "PVP")):
            continue

        seen_ids.add(iid)
        phase = int(it.get("phase") or 1)
        fcode = detect_faction(it)
        if q_min or q_lvl:
            exact_q_matched += 1
        if mid:
            pinned_count += 1
        if chain_info:
            chain_count += 1
        entries.append((iid, cat, src, min(60, int(lvl)), phase, prof, rname, rsrc, rep_req, fcode, q_min, q_lvl, mid, mx, my, qid, chain_info, alt_ally))

    # Sort by level ascending, then itemID
    entries.sort(key=lambda x: (x[3], x[0]))

    cat_counts = {}
    for e in entries:
        cat_counts[e[1]] = cat_counts.get(e[1], 0) + 1

    lines = [
        "-- GearSimForever: WoW Forever Upgrade Source & Crafted Recipe Database",
        f"-- Auto-generated from github.com/wowsims/forever db.json + QuestieDB ({len(entries)} items, {exact_q_matched} exact quest levels, {chain_count} quest chains, {pinned_count} map pins).",
        "-- Actual stats & icons are fetched live from the client so stats are never stale.",
        "local _, GSF = ...",
        "",
        "GSF.GearDB = {}",
        "local GDB = GSF.GearDB",
        "",
        "-- Exact Classic + WoW Forever Dungeon & Raid level ranges + entrance coordinates",
        "GDB.DUNGEON_LEVELS = {",
    ]
    for dname, (dmin, rmin, rmax, dmap, dx, dy) in sorted(DUNGEON_LEVELS.items()):
        lines.append(f'    ["{lua_escape(dname.lower())}"] = {{ name = "{lua_escape(dname)}", min = {dmin}, recMin = {rmin}, recMax = {rmax}, map = {dmap}, x = {dx}, y = {dy} }},')
    lines.extend([
        "}",
        "",
        "-- Fields: id, c, s, l, f, qid, qm/ql, pq/cl/cn/sm/sx/sy (chain), m/x/y (pin), ph, p/rn/rs (craft)",
        "GDB.ITEMS = {",
    ])

    for iid, cat, src, lvl, phase, prof, rname, rsrc, rep_req, fcode, q_min, q_lvl, mid, mx, my, qid, chain_info, alt_ally in entries:
        ph_part = f",ph={phase}" if phase > 1 else ""
        f_part = f',f="{fcode}"' if fcode else ""
        qid_part = f",qid={int(qid)}" if qid else ""
        qm_part = f",qm={int(q_min)}" if (q_min and q_min > 0) else ""
        ql_part = f",ql={int(q_lvl)}" if (q_lvl and q_lvl > 0) else ""
        chain_part = ""
        if chain_info:
            pq, cl, cn, sm, sx, sy = chain_info
            sm_part = f",sm={int(sm)}" + (f",sx={sx},sy={sy}" if (sx is not None and sy is not None) else "") if sm else ""
            chain_part = f',pq={int(pq)},cl={int(cl)},cn="{lua_escape(cn)}"{sm_part}'
        map_part = f",m={int(mid)}" + (f",x={mx},y={my}" if (mx is not None and my is not None) else "") if mid else ""
        ally_part = ""
        if alt_ally:
            sa, ma, xa, ya = alt_ally
            ma_part = f",ma={int(ma)}" + (f",xa={xa},ya={ya}" if (xa is not None and ya is not None) else "") if ma else ""
            ally_part = f',sa="{lua_escape(sa)}"{ma_part}'
        rep_part = f',rep="{lua_escape(rep_req)}"' if rep_req else ""
        extra = f"{f_part}{qid_part}{qm_part}{ql_part}{chain_part}{map_part}{ally_part}{ph_part}{rep_part}"
        if prof and rname and rsrc:
            lines.append(
                f'    {{id={iid},c="{cat}",s="{lua_escape(src)}",l={lvl}{extra},'
                f'p="{lua_escape(prof)}",rn="{lua_escape(rname)}",rs="{lua_escape(rsrc)}"}},'
            )
        elif prof:
            lines.append(
                f'    {{id={iid},c="{cat}",s="{lua_escape(src)}",l={lvl}{extra},p="{lua_escape(prof)}"}},'
            )
        else:
            lines.append(
                f'    {{id={iid},c="{cat}",s="{lua_escape(src)}",l={lvl}{extra}}},'
            )

    lines.extend([
        "}",
        "",
        "-- Pre-index items by level and by itemID once at load time for fast O(1)/O(band) lookups",
        "local itemsByLevel = {}",
        "local itemsByID = {}",
        "for _, rec in ipairs(GDB.ITEMS) do",
        "    itemsByID[rec.id] = rec",
        "    local bucket = itemsByLevel[rec.l]",
        "    if not bucket then",
        "        bucket = {}",
        "        itemsByLevel[rec.l] = bucket",
        "    end",
        "    table.insert(bucket, rec)",
        "end",
        "",
        "-- Track requested itemIDs with timestamp so in-flight requests (<10s) still count as pending,",
        "-- fixing the final-batch deadlock while never re-requesting dead/unimplemented IDs!",
        "local requestedAt = {}",
        "",
        "local function ClampLevelBounds(minLvl, maxLvl)",
        "    local lvl = GSF.GetPlayerLevel()",
        "    minLvl = tonumber(minLvl) or math.max(1, lvl - 6)",
        "    maxLvl = tonumber(maxLvl) or math.min(60, lvl + 6)",
        "    if minLvl < 1 then minLvl = 1 end",
        "    if maxLvl > 60 then maxLvl = 60 end",
        "    if minLvl > maxLvl then minLvl, maxLvl = maxLvl, minLvl end",
        "    return minLvl, maxLvl",
        "end",
        "",
        "-- Fast instant pre-filter using GetItemInfoInstant before touching GetItemInfo/Extract",
        "local function InstantClassMayEquip(itemID, effectiveLvl, classToken)",
        "    local _, itemType, itemSubType, equipLoc = GSF.API.GetItemInfoInstant(itemID)",
        "    if not equipLoc or equipLoc == '' then return true end",
        "    return GSF.StatExtractor.CanClassEquip({ itemType = itemType, itemSubType = itemSubType, equipLoc = equipLoc }, classToken or GSF.GetPlayerClass(), effectiveLvl or GSF.GetPlayerLevel(), true)",
        "end",
        "",
        "-- Return all faction-valid quest zones within [minLvl, maxLvl], sorted by level tier (even 0-upgrade zones)",
        "function GDB.GetQuestZonesForLevelRange(minLvl, maxLvl)",
        "    minLvl, maxLvl = ClampLevelBounds(minLvl, maxLvl)",
        "    local hideUnreleased = (GearSimForeverDB and GearSimForeverDB.hideUnreleased ~= false)",
        "    local pFac = UnitFactionGroup and UnitFactionGroup('player')",
        "    local myF = (pFac == 'Alliance' and 'A') or (pFac == 'Horde' and 'H') or nil",
        "",
        "    local byZone = {}",
        "    local scanTop = math.min(60, maxLvl + 8)",
        "    for lvl = minLvl, scanTop do",
        "        local bucket = itemsByLevel[lvl]",
        "        if bucket then",
        "            for _, rec in ipairs(bucket) do",
        "                local inRange = (lvl <= maxLvl) or (rec.c == 'QUEST' and rec.qm and rec.qm >= minLvl and rec.qm <= maxLvl)",
        "                if inRange and rec.c == 'QUEST'",
        "                   and (not rec.f or not myF or rec.f == myF)",
        "                   and (not hideUnreleased or (rec.ph or 1) <= 1)",
        "                   and rec.s and not rec.s:find('^Vendor:') then",
        "                    local zone = rec.s:match('%(([^%(%)]+)%)%s*$')",
        "                    if zone and zone ~= '' then",
        "                        local qLvl = rec.qm or rec.ql or rec.l or lvl",
        "                        local z = byZone[zone]",
        "                        if not z then",
        "                            z = { name = zone, minL = qLvl, maxL = qLvl }",
        "                            byZone[zone] = z",
        "                        else",
        "                            if qLvl < z.minL then z.minL = qLvl end",
        "                            if qLvl > z.maxL then z.maxL = qLvl end",
        "                        end",
        "                    end",
        "                end",
        "            end",
        "        end",
        "    end",
        "",
        "    local out = {}",
        "    for _, z in pairs(byZone) do table.insert(out, z) end",
        "    table.sort(out, function(a, b)",
        "        if a.minL ~= b.minL then return a.minL < b.minL end",
        "        return a.name < b.name",
        "    end)",
        "    return out",
        "end",
        "",
        "-- Track 4: Official Feb 4, 2027 Hardcore & Self-Found source filtering",
        "local function IsBlockedByHCRules(rec, isHC, isSF)",
        "    if isHC then",
        "        -- Battlegrounds & Battlemasters are completely disabled on Hardcore realms",
        "        if rec.s == 'PvP Vendor' then return true end",
        "        if rec.rep and (rec.rep:find('^PvP')",
        "            or rec.rep:find('Warsong') or rec.rep:find('Silverwing')",
        "            or rec.rep:find('Arathi') or rec.rep:find('Defilers') or rec.rep:find('League of Arathor')",
        "            or rec.rep:find('Alterac') or rec.rep:find('Stormpike') or rec.rep:find('Frostwolf')) then",
        "            return true",
        "        end",
        "    end",
        "    if isSF then",
        "        -- Self-Found disables Auction House & player trading: hide AH-only World Drops",
        "        if rec.s and rec.s:find('^World Drop') then return true end",
        "    end",
        "    return false",
        "end",
        "",
        "-- Return ranked upgrades (or full Bracket BiS when bisMode == true) for active spec, mode, category & level range",
        "-- Optional targetSnap evaluates against a cached alt snapshot instead of the logged-in player!",
        "function GDB.FindRecommendedUpgrades(mode, specKey, categoryFilter, minLvl, maxLvl, bisMode, targetSnap)",
        "    mode = mode or (targetSnap and targetSnap.mode) or GSF.GetActiveMode()",
        "    specKey = specKey or (targetSnap and targetSnap.spec) or GSF.GetActiveSpec()",
        "    minLvl, maxLvl = ClampLevelBounds(minLvl, maxLvl)",
        "",
        "    local now = GetTime()",
        "    local results = {}",
        "    local newlyRequested = 0",
        "    local pendingCount = 0",
        "    local classToken = (targetSnap and targetSnap.class) or GSF.GetPlayerClass()",
        "    local specCfg = GSF.GetSpecConfig(classToken, specKey)",
        "    local weights = targetSnap",
        "        and GSF.GetWeights(classToken, specKey, mode, targetSnap.customWeights, true)",
        "        or GSF.GetWeights(classToken, specKey, mode)",
        "    local baseLvl = (targetSnap and targetSnap.level) or GSF.GetPlayerLevel()",
        "    local effLvl = bisMode and maxLvl or math.max(baseLvl, maxLvl)",
        "",
        "    local altMember = nil",
        "    if targetSnap then",
        "        altMember = {",
        "            classFile     = classToken,",
        "            level         = effLvl,",
        "            specKey       = specKey,",
        "            mode          = mode,",
        "            slots         = targetSnap.slots or {},",
        "            customWeights = targetSnap.customWeights,",
        "            strictLevel   = false,",
        "        }",
        "    end",
        "",
        "    local hideUnreleased = (GearSimForeverDB and GearSimForeverDB.hideUnreleased ~= false)",
        "    local isHC = (not targetSnap) and GSF.IsHardcoreActive and GSF.IsHardcoreActive() or false",
        "    local isSF = (not targetSnap) and GSF.IsSelfFoundActive and GSF.IsSelfFoundActive() or false",
        "    local pFac = (targetSnap and targetSnap.faction) or (UnitFactionGroup and UnitFactionGroup('player'))",
        "    local myF = (pFac == 'Alliance' and 'A') or (pFac == 'Horde' and 'H') or nil",
        "    -- Always peek up to +8 levels for quest rewards whose exact pickup level (qm) falls inside [minLvl, maxLvl]!",
        "    local scanTop = math.min(60, maxLvl + 8)",
        "    for lvl = scanTop, minLvl, -1 do",
        "        local bucket = itemsByLevel[lvl]",
        "        if bucket then",
        "            for _, rec in ipairs(bucket) do",
        "                local inRange = (lvl <= maxLvl) or (rec.c == 'QUEST' and rec.qm and rec.qm >= minLvl and rec.qm <= maxLvl)",
        "                if inRange",
        "                   and (not rec.f or not myF or rec.f == myF)",
        "                   and (not hideUnreleased or (rec.ph or 1) <= 1)",
        "                   and (not IsBlockedByHCRules(rec, isHC, isSF))",
        "                   and (not categoryFilter or categoryFilter == 'ALL' or rec.c == categoryFilter)",
        "                   and InstantClassMayEquip(rec.id, effLvl, classToken) then",
        "                    local _, link = GSF.API.GetItemInfo(rec.id)",
        "                    if not link then",
        "                        local prev = requestedAt[rec.id]",
        "                        if not prev then",
        "                            pendingCount = pendingCount + 1",
        "                            if newlyRequested < 8 then",
        "                                requestedAt[rec.id] = now",
        "                                GSF.API.RequestLoadItemDataByID(rec.id)",
        "                                newlyRequested = newlyRequested + 1",
        "                            end",
        "                        elseif (now - prev) < 8 then",
        "                            pendingCount = pendingCount + 1",
        "                        end",
        "                    else",
        "                        local item = GSF.StatExtractor.Extract(link)",
        "                        if item and GSF.StatExtractor.CanClassEquip(item, classToken, effLvl, true) then",
        "                            if bisMode then",
        "                                local req = item.reqLevel or 0",
        "                                local questOk = (rec.c ~= 'QUEST') or (not rec.qm) or (rec.qm <= maxLvl)",
        "                                if req <= maxLvl and questOk then",
        "                                    local role = 'NORMAL'",
        "                                    if item.equipLoc == 'INVTYPE_2HWEAPON' then role = 'TWOHAND'",
        "                                    elseif item.equipLoc == 'INVTYPE_WEAPON' or item.equipLoc == 'INVTYPE_WEAPONMAINHAND' then role = 'MH'",
        "                                    elseif item.equipLoc == 'INVTYPE_WEAPONOFFHAND' or item.equipLoc == 'INVTYPE_SHIELD' or item.equipLoc == 'INVTYPE_HOLDABLE' then role = 'OH' end",
        "                                    local rawScore = GSF.Scorer.ScoreItem(item, weights, specCfg, role, specKey, classToken) or 0",
        "                                    if rawScore > 0.5 then",
        "                                        local cmp = (altMember",
        "                                            and GSF.Scorer.CompareItemForMember(link, altMember, mode, true)",
        "                                            or GSF.Scorer.CompareItem(link, mode, specKey, true)) or {",
        "                                            delta = 0, pct = nil, verdict = 'SIDEGRADE',",
        "                                            summaryLabel = 'Bracket BiS Target', statDiffs = {}, capAlerts = {}, specialNotes = {},",
        "                                        }",
        "                                        local effSrc = (myF == 'A' and rec.sa) or rec.s",
        "                                        local effM = (myF == 'A' and rec.sa) and rec.ma or rec.m",
        "                                        local effX = (myF == 'A' and rec.sa) and rec.xa or rec.x",
        "                                        local effY = (myF == 'A' and rec.sa) and rec.ya or rec.y",
        "                                        table.insert(results, {",
        "                                            item       = item,",
        "                                            comparison = cmp,",
        "                                            rawScore   = rawScore,",
        "                                            isBiS      = true,",
        "                                            source     = effSrc,",
        "                                            category   = rec.c,",
        "                                            recLevel   = rec.l,",
        "                                            qMin       = rec.qm,",
        "                                            qLvl       = rec.ql,",
        "                                            qid        = rec.qid,",
        "                                            pq         = rec.pq,",
        "                                            chainLen   = rec.cl,",
        "                                            chainStart = rec.cn,",
        "                                            startMapID = rec.sm,",
        "                                            startMapX  = rec.sx,",
        "                                            startMapY  = rec.sy,",
        "                                            mapID      = effM,",
        "                                            mapX       = effX,",
        "                                            mapY       = effY,",
        "                                            profession = rec.p,",
        "                                            recipeName = rec.rn,",
        "                                            recipeSrc  = rec.rs,",
        "                                            repReq     = rec.rep,",
        "                                        })",
        "                                    end",
        "                                end",
        "                            else",
        "                                local cmp = altMember",
        "                                    and GSF.Scorer.CompareItemForMember(link, altMember, mode, true)",
        "                                    or GSF.Scorer.CompareItem(link, mode, specKey, true)",
        "                                if cmp and cmp.verdict == 'UPGRADE' then",
        "                                    local effSrc = (myF == 'A' and rec.sa) or rec.s",
        "                                    local effM = (myF == 'A' and rec.sa) and rec.ma or rec.m",
        "                                    local effX = (myF == 'A' and rec.sa) and rec.xa or rec.x",
        "                                    local effY = (myF == 'A' and rec.sa) and rec.ya or rec.y",
        "                                    table.insert(results, {",
        "                                        item       = item,",
        "                                        comparison = cmp,",
        "                                        source     = effSrc,",
        "                                        category   = rec.c,",
        "                                        recLevel   = rec.l,",
        "                                        qMin       = rec.qm,",
        "                                        qLvl       = rec.ql,",
        "                                        qid        = rec.qid,",
        "                                        pq         = rec.pq,",
        "                                        chainLen   = rec.cl,",
        "                                        chainStart = rec.cn,",
        "                                        startMapID = rec.sm,",
        "                                        startMapX  = rec.sx,",
        "                                        startMapY  = rec.sy,",
        "                                        mapID      = effM,",
        "                                        mapX       = effX,",
        "                                        mapY       = effY,",
        "                                        profession = rec.p,",
        "                                        recipeName = rec.rn,",
        "                                        recipeSrc  = rec.rs,",
        "                                        repReq     = rec.rep,",
        "                                    })",
        "                                end",
        "                            end",
        "                        end",
        "                    end",
        "                end",
        "            end",
        "        end",
        "    end",
        "",
        "    if bisMode then",
        "        table.sort(results, function(a, b) return (a.rawScore or 0) > (b.rawScore or 0) end)",
        "    else",
        "        table.sort(results, function(a, b) return a.comparison.delta > b.comparison.delta end)",
        "    end",
        "",
        "    return results, pendingCount",
        "end",
        "",
        "-- =============================================================================",
        "-- INCREMENTAL TIME-SLICED SCANNER (Zero FPS hitches on Pre-BiS / 60 BiS!)",
        "-- =============================================================================",
        "local activeScan = nil",
        "",
        "local function BuildResultRecord(scan, rec, item, cmp, rawScore)",
        "    local myF = scan.myF",
        "    local effSrc = (myF == 'A' and rec.sa) or rec.s",
        "    local effM = (myF == 'A' and rec.sa) and rec.ma or rec.m",
        "    local effX = (myF == 'A' and rec.sa) and rec.xa or rec.x",
        "    local effY = (myF == 'A' and rec.sa) and rec.ya or rec.y",
        "    return {",
        "        item       = item,",
        "        comparison = cmp,",
        "        rawScore   = rawScore,",
        "        isBiS      = scan.bisMode and true or nil,",
        "        source     = effSrc,",
        "        category   = rec.c,",
        "        recLevel   = rec.l,",
        "        qMin       = rec.qm,",
        "        qLvl       = rec.ql,",
        "        qid        = rec.qid,",
        "        pq         = rec.pq,",
        "        chainLen   = rec.cl,",
        "        chainStart = rec.cn,",
        "        startMapID = rec.sm,",
        "        startMapX  = rec.sx,",
        "        startMapY  = rec.sy,",
        "        mapID      = effM,",
        "        mapX       = effX,",
        "        mapY       = effY,",
        "        profession = rec.p,",
        "        recipeName = rec.rn,",
        "        recipeSrc  = rec.rs,",
        "        repReq     = rec.rep,",
        "    }",
        "end",
        "",
        "local function EvaluateScanRecord(scan, rec, link)",
        "    if not rec or not link or scan.seenIDs[rec.id] then return false end",
        "    scan.seenIDs[rec.id] = true",
        "    local item = GSF.StatExtractor.Extract(link)",
        "    if not item or not GSF.StatExtractor.CanClassEquip(item, scan.classToken, scan.effLvl, true) then",
        "        return false",
        "    end",
        "    if scan.bisMode then",
        "        local req = item.reqLevel or 0",
        "        local questOk = (rec.c ~= 'QUEST') or (not rec.qm) or (rec.qm <= scan.maxLvl)",
        "        if req <= scan.maxLvl and questOk then",
        "            local role = 'NORMAL'",
        "            if item.equipLoc == 'INVTYPE_2HWEAPON' then role = 'TWOHAND'",
        "            elseif item.equipLoc == 'INVTYPE_WEAPON' or item.equipLoc == 'INVTYPE_WEAPONMAINHAND' then role = 'MH'",
        "            elseif item.equipLoc == 'INVTYPE_WEAPONOFFHAND' or item.equipLoc == 'INVTYPE_SHIELD' or item.equipLoc == 'INVTYPE_HOLDABLE' then role = 'OH' end",
        "            local rawScore = GSF.Scorer.ScoreItem(item, scan.weights, scan.specCfg, role, scan.specKey, scan.classToken) or 0",
        "            if rawScore > 0.5 then",
        "                local cmp = (scan.altMember",
        "                    and GSF.Scorer.CompareItemForMember(link, scan.altMember, scan.mode, true)",
        "                    or GSF.Scorer.CompareItem(link, scan.mode, scan.specKey, true)) or {",
        "                    delta = 0, pct = nil, verdict = 'SIDEGRADE',",
        "                    summaryLabel = 'Bracket BiS Target', statDiffs = {}, capAlerts = {}, specialNotes = {},",
        "                }",
        "                table.insert(scan.results, BuildResultRecord(scan, rec, item, cmp, rawScore))",
        "                scan.dirty = true",
        "                return true",
        "            end",
        "        end",
        "    else",
        "        local cmp = scan.altMember",
        "            and GSF.Scorer.CompareItemForMember(link, scan.altMember, scan.mode, true)",
        "            or GSF.Scorer.CompareItem(link, scan.mode, scan.specKey, true)",
        "        if cmp and cmp.verdict == 'UPGRADE' then",
        "            table.insert(scan.results, BuildResultRecord(scan, rec, item, cmp, nil))",
        "            scan.dirty = true",
        "            return true",
        "        end",
        "    end",
        "    return false",
        "end",
        "",
        "function GDB.InvalidateScan()",
        "    activeScan = nil",
        "end",
        "",
        "-- Merge a single newly-cached item directly into activeScan without rescanning the DB!",
        "function GDB.OnItemInfoReceived(itemID)",
        "    if not activeScan or not itemID then return false end",
        "    local w = activeScan.waiting[itemID]",
        "    if not w then return false end",
        "    local _, link = GSF.API.GetItemInfo(itemID)",
        "    if not link then return false end",
        "    activeScan.waiting[itemID] = nil",
        "    activeScan.waitingCount = math.max(0, (activeScan.waitingCount or 0) - 1)",
        "    EvaluateScanRecord(activeScan, w.rec, link)",
        "    return true",
        "end",
        "",
        "-- Start or advance an incremental time-sliced scan (<= budgetMs per frame, never re-scores evaluated items)",
        "function GDB.StartOrStepScan(queryKey, mode, specKey, minLvl, maxLvl, bisMode, targetSnap, excludeRaid, budgetMs)",
        "    mode = mode or (targetSnap and targetSnap.mode) or GSF.GetActiveMode()",
        "    specKey = specKey or (targetSnap and targetSnap.spec) or GSF.GetActiveSpec()",
        "    minLvl, maxLvl = ClampLevelBounds(minLvl, maxLvl)",
        "    budgetMs = budgetMs or 4.0",
        "",
        "    if not activeScan or activeScan.key ~= queryKey then",
        "        local classToken = (targetSnap and targetSnap.class) or GSF.GetPlayerClass()",
        "        local specCfg = GSF.GetSpecConfig(classToken, specKey)",
        "        local weights = targetSnap",
        "            and GSF.GetWeights(classToken, specKey, mode, targetSnap.customWeights, true)",
        "            or GSF.GetWeights(classToken, specKey, mode)",
        "        local baseLvl = (targetSnap and targetSnap.level) or GSF.GetPlayerLevel()",
        "        local effLvl = bisMode and maxLvl or math.max(baseLvl, maxLvl)",
        "        local altMember = nil",
        "        if targetSnap then",
        "            altMember = {",
        "                classFile     = classToken,",
        "                level         = effLvl,",
        "                specKey       = specKey,",
        "                mode          = mode,",
        "                slots         = targetSnap.slots or {},",
        "                customWeights = targetSnap.customWeights,",
        "                strictLevel   = false,",
        "            }",
        "        end",
        "        local hideUnreleased = (GearSimForeverDB and GearSimForeverDB.hideUnreleased ~= false)",
        "        local isHC = (not targetSnap) and GSF.IsHardcoreActive and GSF.IsHardcoreActive() or false",
        "        local isSF = (not targetSnap) and GSF.IsSelfFoundActive and GSF.IsSelfFoundActive() or false",
        "        local pFac = (targetSnap and targetSnap.faction) or (UnitFactionGroup and UnitFactionGroup('player'))",
        "        local myF = (pFac == 'Alliance' and 'A') or (pFac == 'Horde' and 'H') or nil",
        "",
        "        local queue = {}",
        "        local scanTop = math.min(60, maxLvl + 8)",
        "        for lvl = scanTop, minLvl, -1 do",
        "            local bucket = itemsByLevel[lvl]",
        "            if bucket then",
        "                for _, rec in ipairs(bucket) do",
        "                    local inRange = (lvl <= maxLvl) or (rec.c == 'QUEST' and rec.qm and rec.qm >= minLvl and rec.qm <= maxLvl)",
        "                    if inRange",
        "                       and (not excludeRaid or rec.c ~= 'RAID')",
        "                       and (not rec.f or not myF or rec.f == myF)",
        "                       and (not hideUnreleased or (rec.ph or 1) <= 1)",
        "                       and (not IsBlockedByHCRules(rec, isHC, isSF)) then",
        "                        table.insert(queue, rec)",
        "                    end",
        "                end",
        "            end",
        "        end",
        "",
        "        activeScan = {",
        "            key          = queryKey,",
        "            mode         = mode,",
        "            specKey      = specKey,",
        "            minLvl       = minLvl,",
        "            maxLvl       = maxLvl,",
        "            bisMode      = bisMode,",
        "            classToken   = classToken,",
        "            specCfg      = specCfg,",
        "            weights      = weights,",
        "            effLvl       = effLvl,",
        "            altMember    = altMember,",
        "            myF          = myF,",
        "            queue        = queue,",
        "            cursor       = 1,",
        "            results      = {},",
        "            seenIDs      = {},",
        "            waiting      = {},",
        "            waitingCount = 0,",
        "            dirty        = false,",
        "            done         = false,",
        "        }",
        "    end",
        "",
        "    local scan = activeScan",
        "    local now = GetTime()",
        "    local t0 = debugprofilestop and debugprofilestop() or 0",
        "    local processed = 0",
        "    local qLen = #scan.queue",
        "",
        "    -- 1. Process next time-sliced chunk of the candidate queue (including InstantClassMayEquip)",
        "    while scan.cursor <= qLen do",
        "        local rec = scan.queue[scan.cursor]",
        "        scan.cursor = scan.cursor + 1",
        "        processed = processed + 1",
        "        if not scan.seenIDs[rec.id] and not scan.waiting[rec.id] and InstantClassMayEquip(rec.id, scan.effLvl, scan.classToken) then",
        "            local _, link = GSF.API.GetItemInfo(rec.id)",
        "            if link then",
        "                EvaluateScanRecord(scan, rec, link)",
        "            else",
        "                scan.waiting[rec.id] = { rec = rec, reqAt = 0 }",
        "                scan.waitingCount = scan.waitingCount + 1",
        "            end",
        "        end",
        "        if (processed % 5 == 0) and debugprofilestop and (debugprofilestop() - t0) >= budgetMs then",
        "            break",
        "        end",
        "    end",
        "",
        "    -- 2. Drain any newly-cached waiting items, politely request next batch of 25, and drop dead IDs (>4.5s)",
        "    local newlyRequested = 0",
        "    if scan.waitingCount > 0 then",
        "        local toRemove = nil",
        "        for id, w in pairs(scan.waiting) do",
        "            local _, link = GSF.API.GetItemInfo(id)",
        "            if link then",
        "                EvaluateScanRecord(scan, w.rec, link)",
        "                toRemove = toRemove or {}",
        "                table.insert(toRemove, id)",
        "            elseif w.reqAt == 0 then",
        "                if newlyRequested < 25 then",
        "                    w.reqAt = now",
        "                    GSF.API.RequestLoadItemDataByID(id)",
        "                    newlyRequested = newlyRequested + 1",
        "                end",
        "            elseif (now - w.reqAt) >= 4.5 then",
        "                toRemove = toRemove or {}",
        "                table.insert(toRemove, id)",
        "            end",
        "        end",
        "        if toRemove then",
        "            for _, id in ipairs(toRemove) do",
        "                if scan.waiting[id] then",
        "                    scan.waiting[id] = nil",
        "                    scan.waitingCount = math.max(0, scan.waitingCount - 1)",
        "                end",
        "            end",
        "        end",
        "    end",
        "",
        "    if scan.dirty then",
        "        if scan.bisMode then",
        "            table.sort(scan.results, function(a, b) return (a.rawScore or 0) > (b.rawScore or 0) end)",
        "        else",
        "            table.sort(scan.results, function(a, b) return a.comparison.delta > b.comparison.delta end)",
        "        end",
        "        scan.dirty = false",
        "    end",
        "",
        "    local remainingQueue = math.max(0, qLen - scan.cursor + 1)",
        "    local pendingTotal = remainingQueue + scan.waitingCount",
        "    scan.done = (pendingTotal == 0)",
        "    return scan.results, pendingTotal, (remainingQueue > 0)",
        "end",
        "",
        "-- Fast O(wishlist) lookup: ONLY evaluates pinned items, never scans all 5,247 items!",
        "function GDB.FindWishlistItems(mode, specKey)",
        "    mode = mode or GSF.GetActiveMode()",
        "    specKey = specKey or GSF.GetActiveSpec()",
        "    local results = {}",
        "    local pendingCount = 0",
        "    local wl = GearSimForeverCharDB and GearSimForeverCharDB.wishlist",
        "    if not wl then return results, 0 end",
        "    local pFac = UnitFactionGroup and UnitFactionGroup('player')",
        "    local myF = (pFac == 'Alliance' and 'A') or (pFac == 'Horde' and 'H') or nil",
        "",
        "    for itemID, pinned in pairs(wl) do",
        "        if pinned then",
        "            local rec = itemsByID[itemID]",
        "            local _, link = GSF.API.GetItemInfo(itemID)",
        "            if not link then",
        "                if not requestedAt[itemID] then",
        "                    requestedAt[itemID] = GetTime()",
        "                    GSF.API.RequestLoadItemDataByID(itemID)",
        "                    pendingCount = pendingCount + 1",
        "                elseif (GetTime() - requestedAt[itemID]) < 8 then",
        "                    pendingCount = pendingCount + 1",
        "                end",
        "            else",
        "                local item = GSF.StatExtractor.Extract(link)",
        "                if item then",
        "                    local cmp = GSF.Scorer.CompareItem(link, mode, specKey, true) or {",
        "                        delta = 0, pct = nil, verdict = 'SIDEGRADE',",
        "                        summaryLabel = 'Pinned Wishlist Item', statDiffs = {}, capAlerts = {}, specialNotes = {},",
        "                    }",
        "                    local effSrc = rec and ((myF == 'A' and rec.sa) or rec.s) or 'Wishlist'",
        "                    local effM   = rec and ((myF == 'A' and rec.sa) and rec.ma or rec.m) or nil",
        "                    local effX   = rec and ((myF == 'A' and rec.sa) and rec.xa or rec.x) or nil",
        "                    local effY   = rec and ((myF == 'A' and rec.sa) and rec.ya or rec.y) or nil",
        "                    table.insert(results, {",
        "                        item       = item,",
        "                        comparison = cmp,",
        "                        source     = effSrc,",
        "                        category   = (rec and rec.c) or 'WISHLIST',",
        "                        recLevel   = (rec and rec.l) or (item.reqLevel or 1),",
        "                        qMin       = rec and rec.qm,",
        "                        qLvl       = rec and rec.ql,",
        "                        qid        = rec and rec.qid,",
        "                        pq         = rec and rec.pq,",
        "                        chainLen   = rec and rec.cl,",
        "                        chainStart = rec and rec.cn,",
        "                        startMapID = rec and rec.sm,",
        "                        startMapX  = rec and rec.sx,",
        "                        startMapY  = rec and rec.sy,",
        "                        mapID      = effM,",
        "                        mapX       = effX,",
        "                        mapY       = effY,",
        "                        profession = rec and rec.p,",
        "                        recipeName = rec and rec.rn,",
        "                        recipeSrc  = rec and rec.rs,",
        "                        repReq     = rec and rec.rep,",
        "                    })",
        "                end",
        "            end",
        "        end",
        "    end",
        "",
        "    table.sort(results, function(a, b)",
        "        return (a.comparison.delta or 0) > (b.comparison.delta or 0)",
        "    end)",
        "    return results, pendingCount",
        "end",
        "",
    ])

    OUT_PATH.write_text("\n".join(lines), encoding="utf-8")
    print(f"Generated {OUT_PATH} with {len(entries)} items: {cat_counts}")


if __name__ == "__main__":
    main()
