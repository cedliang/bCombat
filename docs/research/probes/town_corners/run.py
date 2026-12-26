"""Run the Altis survey, a numbered subset of the three-town panel or a static replay."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import uuid

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[3] / "tools"))
import run_tests as harness  # noqa: E402

REF = "40f687544421f96606e44537bdee08ce78df87eb"
ORIGINS = {"Sofia": (25690, 21270), "Neochori": (12465, 14335), "Kavala": (3400, 13150)}
# Each orientation swaps the sides. One control per orientation, three observed.
PLACE_ARMS = ("base", "halt", "fire", "all")
BODY_ARMS = ("none", "body", "all")
HALT_ARMS = ("off", "date", "own", "both")
PANEL = ("w", "e-", "e", "w", "w-", "e", "w", "e")
SCENE = harness.MISSION_SRC_DIR / "bench/bench_teamfight_altis.sqf"
POINT = re.compile(r"\[(25\d{3}), (21\d{3}), 0\]")


def anchors(town):
    x, y = ORIGINS[town]
    ox, oy = ORIGINS["Sofia"]
    return [[int(a) - ox + x, int(b) - oy + y, 0] for a, b in POINT.findall(SCENE.read_text())]


def passive_searches():
    """Evaluate candidate geometry against a private snapshot. Never maintain the live timers or reservations."""
    # This pinned collector expects a single result (or nil) per obstacle.
    copies = {"movement": ["group_halt_state"],
              "cover": ["cover_blacklist_purge", "cover_eval_outdoor", "cover_collect", "find_cover_pos"],
              "utility": ["cover_situation", "cover_pool", "cover_choose"], "position": ["position_moves"]}
    source = "TC_position_frame = -1; TC_position_scans = 0;\n"
    for lib, names in copies.items():
        module = subprocess.check_output(["git", "show", f"{REF}:addons/main/lib/{lib}.sqf"], text=True)
        for name in names:
            start = module.index(f"bcombat_fnc_{name} = {{")
            source += module[start:module.index("\n};", start) + 3] + "\n"
    for names in copies.values():
        for name in names:
            source = source.replace("bcombat_fnc_" + name, "TC_" + name)
    for old, new in [
        ('_grp setVariable ["bcombat_halt", [_since, _epoch, _wpNow, _stood]];', ''),
        ('_grp setVariable ["bcombat_cover_blacklist", _filtered];', ''),
        ("bcombat_debug_enable", "false"),
        ("bcombat_position_frame", "TC_position_frame"), ("bcombat_position_scans", "TC_position_scans"),
        ("[_unit, _priority] call bcombat_fnc_owner_may_act", "true"),
        ("[_unit] call bcombat_fnc_initiative_disposition", '_unit getVariable ["bcombat_disposition",0.5]'),
    ]:
        if old not in source:
            raise ValueError(f"cannot isolate {old}")
        source = source.replace(old, new)
    # Save the last successful stage in the private Contact comparison.
    for marker, code in [
        ("_pool set [4, (_pool select 4) select {",
         '_s set ["rawSlots",count (_pool select 4)];\n'
         '\t\t_s set ["longEnough",{ _unit distance2D ((_x select 1) select 0) >= bcombat_halt_min_travel } count (_pool select 4)];\n\t\t'),
        ("\t\t_pool\n\t};\n\tprivate _radius = bcombat_cover_radius;",
         '\t\t_s set ["filteredSlots",count (_pool select 4)];\n'),
    ]:
        if source.count(marker) != 1:
            raise ValueError("unexpected Contact pool")
        source = source.replace(marker, code + marker)
    if "setVariable" in source or "random " in source:
        raise ValueError("side effect in private search")
    return source.encode() + (HERE / "funnel.sqf").read_bytes()


def panel_searches():
    """Only the search and holder tests needed on this build. Never purge live claims."""
    source = ""
    for lib, names in (("cover", ("cover_blacklist_purge", "cover_collect")), ("corner", ("corner_free", "corner_offer"))):
        module = (HERE.parents[3] / "addons/main/lib" / (lib + ".sqf")).read_text()
        for name in names:
            start = module.index(f"bcombat_fnc_{name} = {{")
            source += module[start:module.index("\n};", start) + 3] + "\n"
    for name in ("cover_blacklist_purge", "cover_collect", "corner_free", "corner_offer"):
        source = source.replace("bcombat_fnc_" + name, "TC_" + name)
    for old, new in [
        ('_grp setVariable ["bcombat_cover_blacklist", _filtered];', ''),
        ('[_unit, "holdAt", []] call bcombat_fnc_cover_field', '_place'),
        ('bcombat_debug_enable', 'false'),
    ]:
        if old not in source:
            raise ValueError(f"cannot isolate {old}")
        source = source.replace(old, new)
    if "setVariable" in source or "random " in source:
        raise ValueError("side effect in private search")
    return source.encode() + (HERE / "panel.sqf").read_bytes()


def observer(activity=False, arm=None):
    # Matching the actual threat list matters when every point failed the cheap
    # line check. The normal weapon query warms two caches. Use private copies.
    source = "TC_optic = createHashMap; TC_range = createHashMap;\n"
    for lib, name in [("weapons", "weapon_max_range"), ("corner", "corner_threats"), ("corner", "corner_asks")]:
        if arm in BODY_ARMS:
            module = (HERE.parents[3] / "addons/main/lib" / (lib + ".sqf")).read_text()
        else:
            module = subprocess.check_output(["git", "show", f"{REF}:addons/main/lib/{lib}.sqf"], text=True)
        start = module.index(f"bcombat_fnc_{name} = {{")
        source += module[start:module.index("\n};", start) + 3] + "\n"
    for old, new in [("bcombat_cache_optic_type", "TC_optic"), ("bcombat_cache_weapon_range", "TC_range"),
                     ("bcombat_fnc_weapon_max_range", "TC_weapon"), ("bcombat_fnc_corner_threats", "TC_threats"),
                     ("bcombat_fnc_corner_asks", "TC_asks")]:
        source = source.replace(old, new)
    extra = (HERE / "activity.sqf").read_bytes() if activity else b""
    if arm:
        if arm in BODY_ARMS:
            extra += (HERE / "funnel.sqf").read_bytes() + panel_searches()
        else:
            extra += passive_searches()
    return source.encode() + (HERE / "observe.sqf").read_bytes() + extra


def fight(town, slot, arm=None, *, places=False):
    locations = anchors(town)
    if len(locations) != 11:
        raise ValueError("Altis scene anchors changed")
    it = iter(locations)
    source = POINT.sub(lambda _: str(next(it)), SCENE.read_text())
    variant = PANEL[slot - 1]
    scenario = "altis_village_24v24_" + variant[0]
    start = f'BCB_scenarioManifest = [[BCT_currentTest, "{scenario}"]];\n'
    if arm:
        start += 'bcombat_debug_levels = [0,4,30];\n'
        if arm in ("B", "D"):
            start += 'bcombat_allow_contact_cover = true;\n'
        if arm in ("C", "D"):
            start += 'bcombat_halt_radius = [20,20]; bcombat_halt_max_travel = 20;\n'
        if not places and arm in BODY_ARMS + HALT_ARMS:
            # The older observers replay scoring. Never let a replay charge the live frame.
            start += ("bcombat_cover_corner_worth = false; bcombat_cover_end_spots = false; "
                      "bcombat_cover_corner_fire = false;\n")
        if places:
            flags = {"bcombat_dev_body": True, "bcombat_dev_cover": True,
                     "bcombat_cover_corner_worth": arm in ("halt", "all"),
                     "bcombat_cover_end_spots": arm in ("halt", "all"),
                     "bcombat_cover_corner_fire": arm in ("fire", "all")}
            start += "".join(f"{k} = {str(v).lower()};\n" for k, v in flags.items())
        elif arm in BODY_ARMS:
            flags = {"bcombat_dev_body": arm != "none", "bcombat_dev_cover": arm == "all",
                     "bcombat_halt_squad_date": True, "bcombat_halt_own": True}
            start += "TC_bodyPanel = true;\n" + "".join(f"{k} = {str(v).lower()};\n" for k, v in flags.items())
        if arm in HALT_ARMS:
            flags = {"bcombat_dev_cover": arm != "off", "bcombat_halt_squad_date": arm != "own",
                     "bcombat_halt_own": arm != "date"}
            start += "TC_haltPanel = true;\n" + "".join(f"{k} = {str(v).lower()};\n" for k, v in flags.items())
    if not variant.endswith("-"):
        start += 'BCT_actionRecordsAsked = 2;\ncall compile preprocessFileLineNumbers "observe.sqf";\n'
        marker = "\t[createHashMapFromArray [\n"
        if source.count(marker) != 1:
            raise ValueError("unexpected Contact pool")
        source = source.replace(marker, "\t[_allUnits] call TC_start;\n" + marker)
        source = source.replace("]] call BTF_runObservedFight;", "]] call BTF_runObservedFight;\n\tcall TC_stop;")
    return (start + source + "\ntrue\n").encode()


def replay(directory, towns):
    import read
    jobs = {town: [] for town in towns}
    for f in read.panel(directory):
        town = f.meta["town"]
        if town not in jobs or not f.done:
            continue
        for ident, event in f.events.items():
            positions = [event["start"], event["point"], *event["spots"]]
            jobs[town].append([int(f.meta["slot"]), int(ident), read.key(event),
                               *[list(map(float, p)) for p in positions]])
    for town, events in jobs.items():
        if events:
            data = "[\n" + ",\n".join(json.dumps(event, allow_nan=False) for event in events) + "\n]"
            yield town, 0, ("TC_events = " + data + ";\n").encode() + (HERE / "replay.sqf").read_bytes()


def nearby(directory, towns):
    import activity
    import read
    jobs = {town: [] for town in towns}
    for (town, slot, sec, uid), row in activity.sample(read.panel(directory)):
        if town in jobs:
            start, point = row[-1][-2:]
            jobs[town].append([int(slot), int(sec), int(uid), read.key(row), list(map(float, start)), list(map(float, point))])
    for town, samples in jobs.items():
        if samples:
            data = "[\n" + ",\n".join(json.dumps(s, allow_nan=False) for s in samples) + "\n]"
            yield town, 0, ("TC_sample = " + data + ";\n").encode() + (HERE / "nearby.sqf").read_bytes()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=["survey", "fight", "replay", "nearby"])
    parser.add_argument("--fights", type=Path)
    parser.add_argument("--arm", choices=list("BCD"), help="also enables activity and search observations")
    parser.add_argument("--halt-panel", action="store_true", help="four Dev Cover arms from one working build")
    parser.add_argument("--body-panel", action="store_true", help="three Body and Cover arms from one working build")
    parser.add_argument("--places", action="store_true", help="four corner place arms from one working build")
    parser.add_argument("--activity", action="store_true", help="add the open-ground and movement observations")
    parser.add_argument("--town", choices=list(ORIGINS), action="append")
    parser.add_argument("--slots", nargs="+", type=int, choices=range(1, 9))
    parser.add_argument("--out", required=True, type=Path)
    args = parser.parse_args()
    if args.mode == "fight" and not args.slots:
        parser.error("name the fight slots to run")
    panel = PLACE_ARMS if args.places else BODY_ARMS if args.body_panel else HALT_ARMS if args.halt_panel else ()
    if panel and (args.arm or args.mode != "fight" or sum((args.halt_panel, args.body_panel, args.places)) > 1):
        parser.error("select one panel for fights without --arm")
    if args.places and (args.activity or not set(args.slots) <= {1, 3, 4, 6}):
        parser.error("--places uses its own observer and slots 1, 3, 4 and 6")
    args.activity = args.activity or bool(args.arm or (panel and not args.places))
    if args.activity and (args.mode != "fight" or any(PANEL[i - 1].endswith("-") for i in args.slots)):
        parser.error("--activity requires observed fight slots")
    args.out.mkdir(parents=True, exist_ok=True)
    towns = args.town or list(ORIGINS)
    if args.mode == "survey":
        grid = json.dumps([[town, anchors(town)] for town in towns])
        missions = [("survey", 0, ("TC_grid = " + grid + ";\n").encode() + (HERE / "survey.sqf").read_bytes())]
    elif args.mode in ("replay", "nearby"):
        if not args.fights:
            parser.error("supply --fights DIR to replay the recorded events")
        missions = list((nearby if args.mode == "nearby" else replay)(args.fights, towns))
        if not missions:
            parser.error("no events to replay")
    else:
        arms = panel or (args.arm,)
        flags = {"places": True} if args.places else {}
        missions = [(town, i, fight(town, i, arm, **flags)) for i in args.slots for town in towns for arm in arms]
    labels = list(panel) * (len(missions) // len(panel)) if panel else [args.arm] * len(missions)
    logs = [(args.out / arm if panel else args.out) / f"{town}-{i}.rpt"
            for (town, i, _), arm in zip(missions, labels)]
    for path in logs:
        path.parent.mkdir(exist_ok=True)
    if len(set(logs)) != len(logs) or any(log.exists() for log in logs):
        parser.error("duplicate mission or existing output")
    harness.check_docker_available()
    run = "town-" + uuid.uuid4().hex[:8]
    with tempfile.TemporaryDirectory(prefix="town-") as tmp:
        root = Path(tmp)
        ref = harness.WORKTREE_REF if panel else REF
        built = harness._prepare_ab_build("town", ref, root, harness.ab_checkout(), no_build=False)
        digest = hashlib.sha256((built.mod_dir / "addons/bcombat_main.pbo").read_bytes()).hexdigest()
        cfg = harness.frame_server_config(harness.SERVER_CFG_PATH, 60, root)
        cfg.write_bytes(cfg.read_bytes().replace(b"bcombat_test.VR", b"bcombat_test.Altis"))
        tasks, metadata = [], []
        if args.places:
            observed = (HERE / "places.sqf").read_bytes()
        else:
            observed = observer(args.activity, labels[0]) if args.mode == "fight" else None
        for n, (town, slot, script) in enumerate(missions, 1):
            files = {"initServer.sqf": (HERE / "server.sqf").read_bytes(), "town.sqf": script,
                     "mission.sqm": (harness.HARNESS_DIR / "worlds/Altis/mission.sqm").read_bytes(),
                     "cba_settings.sqf": b""}
            if slot and not PANEL[slot - 1].endswith("-"):
                files["observe.sqf"] = observed
            pbo = root / str(n) / "probe.Altis.pbo"
            packed = harness.pack_pbo(harness.MISSION_SRC_DIR, pbo, overrides=files)
            tasks.append((harness.ShardSpec(n, ["test_probe"], False, 240), pbo, f"t{n}", built.mod_dir))
            metadata.append(dict(run=run, build=built.revision, mod=digest, mission=packed, town=town,
                                 slot=slot, variant=PANEL[slot - 1] if slot else "", fps=60, activity=args.activity, arm=labels[n - 1]))
        ns = argparse.Namespace(image=harness.DEFAULT_IMAGE, volume=harness.DEFAULT_VOLUME, verbose=False,
                                timeout=600, jobs="auto")
        results = harness.dispatch(ns, run, tasks, world="Altis", server_cfg=cfg, max_live=12 if args.arm or panel else None)
        for path, result, meta in zip(logs, results, metadata):
            report = harness.merge_reports([result], expected_tests=["test_probe"])
            meta["ok"] = report.is_success() and report.passed == ["test_probe"]
            path.write_text(json.dumps(meta) + "\n" + "".join(result.captured_lines))
            print(run, path, "passed" if meta["ok"] else ("FAILED", report.script_errors[:4], report.failed))
    return int(not all(m["ok"] for m in metadata))


if __name__ == "__main__":
    sys.exit(main())
