"""Insert four mission-only observation points in the pinned helper."""
from hashlib import sha256
from pathlib import Path


def trace():
    src = Path(__file__).resolve().parents[4] / "addons/main/lib/maintenance.sqf"
    blob = src.read_bytes()
    if sha256(blob).hexdigest() != "a9b1ef1af5934e4cb8c3785c3d31ed73d0a643f6e3d6f549baa6027b8f48770b":
        raise ValueError("maintenance body changed")
    body = blob.decode().split("bcombat_fnc_unstuck_unit = ", 1)[1].split("\nbcombat_fnc_can_chase_pos", 1)[0]
    body = "BCR_body = " + body
    observed = body
    hooks = []
    start = 0
    for command, tag in [("doFollow _follow", "member"), ("doMove _destPos", "retry"),
                         ("doFollow _fl", "sentinel"), ("doFollow _fl", "near")]:
        pos = observed.index(f"_unit {command};", start)
        hook = f'[_unit, "site", ["{tag}", {command.split()[-1]} isEqualTo _unit]] call BCR_snapshot; '
        if tag == "retry":
            hook = '[_unit, "site", ["retry", false]] call BCR_snapshot; '
        hooks.append(hook)
        observed = observed[:pos] + hook + observed[pos:]
        start = pos + len(hook) + len(command) + 7
    stripped = observed
    for hook in hooks:
        stripped = stripped.replace(hook, "")
    if stripped != body or observed.count("_unit do") != 4:
        raise ValueError("unexpected trace change")
    return observed.encode()
