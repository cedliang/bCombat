"""Reject wrong builds, incomplete runs, invalid controls and malformed rows."""
import json
from pathlib import Path
import sys

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from records import expected_engine, parse_rpt_log, verify_engine

HC_CASES = {"prior", "objectives", "grace", "recheck", "forward", "alignment"}
BASE = "9ad144b48a22e056dc0c54e07a79a71dbecd2601"
BUILDS = {"native": None, "base": BASE, "guard": "23b407c0533b89c8ca6e15c3facfe11c5a8486ce"}


def read(path):
    text = Path(path).read_text()
    lines = text.splitlines()
    meta = json.loads(lines[0])
    v = parse_rpt_log(lines)
    counts = v.reported_total, v.reported_passed, v.reported_failed, v.reported_skipped
    if meta["timeout"] or not v.suite_started or not v.is_success() or v.passed != ["test_probe"] or counts != (1, 1, 0, 0):
        raise ValueError(f"{path}: missing or invalid mission verdict")
    arm = meta["arm"]
    loaded = arm != "native"
    params = meta["params"]
    if (meta["topic"] != "movement_authority" or meta["baseline"] != BUILDS[arm] or
            meta["expected_engine"] != expected_engine() or meta["harness"] != BASE or
            params[0] != ("detail" if loaded else "native") or ("pbo" in meta) != loaded):
        raise ValueError(f"{path}: unexpected research setup")
    verify_engine(text)  # Shared console check. Its loaded bootstrap check belongs to v1.25.
    config, = (s.split("[BCR CONFIG] ", 1)[1] for s in lines if "[BCR CONFIG] " in s)
    product, fsm, cba, mod = config.split(" | ")
    major, minor, build = expected_engine().split(".")
    expected = ["Arma 3", "Arma3", int(major + minor), int(build), "Stable", loaded, "Linux", "x64"]
    addons = (r"x\bcombat\addons\main\fsm\danger.fsm", "[3,20,0,261124]", "1.26") if loaded else ("-", "[]", "")
    if json.loads(product)[:8] != expected or (fsm, cba, mod.strip()) != addons:
        raise ValueError(f"{path}: unexpected build {config}")
    rows = [json.loads(line.split("[BCR] ", 1)[1]) for line in lines if "[BCR] " in line]
    # Captures through 77d3fa4 always used formationTask where the scene read full state.
    flag = meta.get("formation_task", True)
    if type(flag) is not bool or (not flag and "Formation Task No longer supported" in text):
        raise ValueError(f"{path}: unexpected formationTask diagnostic")
    if any((row[5][12]=="unread") == flag for row in rows if row[0]=="sample"):
        raise ValueError(f"{path}: inconsistent formation task reads")
    setups = [r for r in rows if r[0] == "setup"]
    settings = ["true", "true", "true", "-1", "[]"] if loaded else []
    if (not rows or setups != [rows[0]] or rows[0][11:] != [settings] or rows[0][1:7] != [*params[:4], 2, params[4]] or
            rows[0][8:11] != [loaded] * 3 or rows[1][0] != "roster" or rows[-1] != ["end", params[1]]):
        raise ValueError(f"{path}: setup or end marker mismatch")
    roster, = [row[1] for row in rows if row[0] == "roster"]
    if any(unit[1] != "B_Soldier_F" or unit[3:] != [False, True] or
           sum((p-1011)**2 for p in unit[2][:2]) > 144 for unit in roster):
        raise ValueError(f"{path}: unexpected stock actor")
    owner_hc = params[4] and params[1] in HC_CASES
    boots = [json.loads(s.split("[MA OWNER] ",1)[1]) for s in lines if "[MA OWNER] " in s]
    ack = [json.loads(s.split("[MA ACK] ",1)[1]) for s in lines if "[MA ACK] " in s]
    if owner_hc:
        boot, = boots
        if (boot[0] <= 2 or boot[1:4] != [False, False, True] or boot[4][:8] != expected or
                boot[5:] != [json.loads(cba),mod.strip(),settings,params[1]] or
                ack != [[boot[0],params[1],True,[]]]):
            raise ValueError(f"{path}: HC identity or verdict")
    elif boots or ack:
        raise ValueError(f"{path}: unexpected HC run")
    if params[4] != (owner_hc or params[1] in {"peers","remote"}) or (params[2] and params[1] not in {"march","still"}):
        raise ValueError(f"{path}: wrong HC or observer mode")
    if params[1] != "inventory" and rows[-2] != ["rows", len(rows) - 4]:
        raise ValueError(f"{path}: corrupt row count")
    return meta, rows
