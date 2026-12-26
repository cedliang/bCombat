"""One real-time town mission per arm and slot. The observer is packed with the scene."""
import argparse
import hashlib
import importlib.util
import json
from pathlib import Path
import subprocess
import tempfile
import uuid

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
LIB = ROOT / "addons/main/lib"
spec = importlib.util.spec_from_file_location("town", HERE.parent / "town_corners/run.py")
town = importlib.util.module_from_spec(spec)
spec.loader.exec_module(town)
h = town.harness


LOOKS = ("bcombat_look_again", "bcombat_look_memory", "bcombat_look_corner")
# Seconds of quiet after the ten to settle, so the enemy is back 50, 80 and 115 s after he broke contact.
QUIET = (40, 70, 105)
QUIET_MARCH = 110


def function(lib, name):
    text = (LIB / (lib + ".sqf")).read_text()
    start = text.index(f"bcombat_fnc_{name} = {{")
    return text[start:text.index("\n};", start) + 3]


def copies():
    """Keep the live reservation list, counters, caches and halt epoch untouched."""
    sources = {
        "memory": ["memory_known"], "weapons": ["weapon_max_range"],
        "cover": ["cover_blacklist_purge", "cover_rises"],
        "corner": ["corner_free", "corner_offer"], "corner_watch": ["corner_lanes"],
        "owner": ["owner_may_act"], "grenade_evade": ["grenade_evading"],
        "movement": ["group_halt_state"], "halt": ["halt_block"],
    }
    chunks = []
    for lib, names in sources.items():
        for name in names:
            src = function(lib, name)
            if name == "cover_rises":
                src = src[:src.index("// A lean keeps")] + "[false, _age, _rises, _probes]\n};"
            chunks.append(src)
    src = "\n".join(chunks)
    for names in sources.values():
        for name in names:
            src = src.replace("bcombat_fnc_" + name, "QS_" + name)
    for old, new in (
        ("bcombat_cache_weapon_range", "QS_range"), ("bcombat_cache_optic_type", "QS_optic"),
        ('_grp setVariable ["bcombat_cover_blacklist", _filtered];', ""),
        ('_grp setVariable ["bcombat_halt", [_since, _epoch, _wpNow, _stood]];', ""),
        ('_evade set [2, time];', ""),
        ('if (!_active) then { _unit setVariable ["bcombat_grenade_evade", nil]; };', ""),
        ("[+_place, []] select (_old && { !_placed })", "+_place"),
        ("[_unit, _raw] call bcombat_fnc_opening_age", "0"),
    ):
        if old not in src:
            raise ValueError(f"source changed at {old}")
        src = src.replace(old, new)
    for word in ("setVariable", "bcombat_corner_frame", "random ", "bcombat_fnc_cover_blacklist_purge",
                 "bcombat_fnc_group_halt_state", "bcombat_fnc_grenade_evading", "bcombat_cache_"):
        if word in src:
            raise ValueError(f"unsafe observer copy {word}")
    return "QS_range = createHashMap; QS_optic = createHashMap;\n" + src


def mission(place, slot, on, keep=False, quiet=None, trace=False):
    locations = town.anchors(place)
    assert len(locations) == 11
    _, _, a, _, d, _, _, _, goal, _, _ = locations
    prefix = f"""
bcombat_dev_body = true;
bcombat_dev_cover = true;
bcombat_halt_combat = {str(keep or on or quiet is not None).lower()};
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_allowed_sides = [west,east];
QS_config = [{a},{d},{goal},"{town.PANEL[slot - 1]}",{90 if place == "Kavala" else 70},{str(slot == 4).lower()}];
"""
    if keep:
        prefix += f"""
bcombat_halt_memory = true;
bcombat_halt_keep = {str(on).lower()};
"""
    if quiet is not None:
        # The looks are the part under test. Everything else is as both dev switches have it.
        prefix += f"QS_quiet = {quiet};\n" + "".join(f"{v} = {str(on).lower()};\n" for v in LOOKS)
    if trace:
        prefix += '[2, "looks"] call bcombat_fnc_action_set;\n'
    return (prefix + (HERE / "scene.sqf").read_text()).encode()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--town", choices=list(town.ORIGINS), nargs="+", default=list(town.ORIGINS))
    parser.add_argument("--slots", nargs="+", type=int, choices=[1, 3, 4], default=[1, 3, 4])
    parser.add_argument("--arm", choices=["off", "on"])
    parser.add_argument("--keep", action="store_true", help="vary quiet attack control with combat cover on")
    parser.add_argument("--look", action="store_true", help="vary the looks on memory, with an early return")
    parser.add_argument("--trace", action="store_true", help="with --look, also trace every comparison of a holder")
    parser.add_argument("--repeat", type=int, nargs="+", default=[1], help="numbers of the repeats, with --look")
    parser.add_argument("--resume", action="store_true", help="skip completed matching missions")
    args = parser.parse_args()
    if args.look and args.keep:
        parser.error("one comparison at a time")
    ref = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip()
    if args.keep or args.look:
        patch = subprocess.check_output(["git", "diff", "HEAD", "--", "addons"], cwd=ROOT)
        if patch:
            ref += "+" + hashlib.sha256(patch).hexdigest()[:12]
    elif subprocess.check_output(["git", "status", "--porcelain", "--", "addons", "tools"], cwd=ROOT):
        raise ValueError("runtime or harness changed")
    obs = "\n".join([copies(), (HERE / "angles.sqf").read_text(), (HERE / "observe.sqf").read_text()]).encode()
    h.check_docker_available()
    run = "lull-" + uuid.uuid4().hex[:8]
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        build = h._prepare_ab_build("town", h.WORKTREE_REF, root, h.ab_checkout(), no_build=False)
        digest = hashlib.sha256((build.mod_dir / "addons/bcombat_main.pbo").read_bytes()).hexdigest()
        cfg = h.frame_server_config(h.SERVER_CFG_PATH, 60, root)
        cfg.write_bytes(cfg.read_bytes().replace(b"bcombat_test.VR", b"bcombat_test.Altis"))
        tasks, reports = [], []
        cases = [(slot, None, 1) for slot in args.slots]
        if args.look:
            cases = [(slot, quiet, n) for n in args.repeat for slot in args.slots
                     for quiet in ([QUIET_MARCH] if slot == 4 else QUIET)]
        for slot, quiet, repeat in cases:
            for place in args.town:
                for arm in ([args.arm] if args.arm else ["off", "on"]):
                    path = args.out / arm / (f"{place}-{slot}" + (f"-{quiet}-{repeat}" if quiet else "") + ".rpt")
                    source = mission(place, slot, arm == "on", args.keep, quiet, args.trace)
                    key = dict(town=place, slot=slot, arm=arm, revision=ref, mod=digest,
                               keep=args.keep,
                               **(dict(look=True, quiet=quiet, repeat=repeat) if quiet else {}),
                               variant=town.PANEL[slot - 1], fixture=hashlib.sha256(source + obs).hexdigest())
                    if path.exists():
                        with path.open() as f:
                            old = json.loads(f.readline())
                        if args.resume and old["ok"] and key.items() <= old.items():
                            continue
                        raise ValueError(f"output exists {path}")
                    path.parent.mkdir(parents=True, exist_ok=True)
                    n = len(tasks) + 1
                    files = {"initServer.sqf": (town.HERE / "server.sqf").read_bytes(),
                             "mission.sqm": (h.HARNESS_DIR / "worlds/Altis/mission.sqm").read_bytes(),
                             "town.sqf": source, "observe.sqf": obs, "cba_settings.sqf": b""}
                    pbo = root / str(n) / "probe.Altis.pbo"
                    packed = h.pack_pbo(h.MISSION_SRC_DIR, pbo, overrides=files)
                    tasks.append((h.ShardSpec(n, ["test_probe"], False, 550), pbo, f"q{n}", build.mod_dir))
                    reports.append((path, dict(key, run=run, mission=packed)))
        print(run, digest, "missions", len(tasks), flush=True)
        if not tasks:
            return 0
        ns = argparse.Namespace(image=h.DEFAULT_IMAGE, volume=h.DEFAULT_VOLUME, verbose=False, timeout=950, jobs="auto")
        results = h.dispatch(ns, run, tasks, world="Altis", server_cfg=cfg, max_live=None if args.look else 12)
        for (path, meta), result in zip(reports, results, strict=True):
            verdict = h.merge_reports([result], expected_tests=["test_probe"])
            meta["ok"] = verdict.is_success() and verdict.passed == ["test_probe"]
            path.write_text(json.dumps(meta) + "\n" + "".join(result.captured_lines))
            print(path, "passed" if meta["ok"] else ("failed", verdict.script_errors[:3], verdict.failed))
        return int(not all(m["ok"] for _, m in reports))


if __name__ == "__main__":
    raise SystemExit(main())
