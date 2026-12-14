"""Config-only controls for disposable, derived soldiers. The stock classes stay unmodified."""
from hashlib import sha256
import json

# Each path is an inherited config entry under CfgFSMs / Formation / States.
ENTRIES = (
    ("Start/Links/Combat/to", "Combat", "Excluded"),
    ("Combat/Links/Leader_near_tgt/to", "Leader", "Search_path__Covering"),
    ("Search_path__Covering/Links/Cover_reached/to", "Provide_cover__Out", "Clean_up"),
    ("Search_path__No/Links/Cover_reached/to", "Provide_cover__Out", "Clean_up"),
    ("Search_path__No_1/Links/Cover_reached/to", "Provide_cover__Out", "Clean_up"),
    ("Provide_cover__Out/Init/function", "formationProvideCover", "nothing"),
    ("Hide_in_cover__Hidden/Init/function", "formationHideInCover", "nothing"),
)
STATES = {
    "Formation": (),
    "BCR_Clone": (),
    "BCR_Exit": (2, 3, 4),
    "BCR_Exclude": (0,),
    "BCR_ExcludeExit": (0, 2, 3, 4),
    "BCR_Provide": (5,),
    "BCR_Hide": (6,),
    "BCR_Actions": (5, 6),
    "BCR_Member": (1,),
}
# Each treatment is local to new test types. All types keep the same inventory.
TYPES = {
    "B_Soldier_F": ("Formation", False),
    **{"BCR_S_" + k[4:]: (k, False) for k in STATES if k != "Formation"},
    "BCR_S_None": ("", False),
    "BCR_S_Danger": ("Formation", True),
    "BCR_S_Neither": ("", True),
    "BCR_S_ExitDanger": ("BCR_Exit", True),
}
MATRICES = {
    "machine": list(TYPES)[:9],
    "machineCue": [
        "B_Soldier_F", "BCR_S_Clone", "BCR_S_None", "BCR_S_Danger",
        "BCR_S_Neither", "BCR_S_ExitDanger", "B_Soldier_F", "BCR_S_Danger", "B_Soldier_F",
    ],
}
MATRICES["machineBend"] = MATRICES["machine"]
MATRICES["machineCueBend"] = MATRICES["machineCue"]
MATRICES["shortOrder"] = [
    "B_Soldier_F", "BCR_S_Clone", "BCR_S_Exit", "BCR_S_Exclude", "BCR_S_ExcludeExit",
    "BCR_S_Actions", "BCR_S_None", "B_Soldier_F", "B_Soldier_F",
]
MATRICES["farOrder"] = MATRICES["shortOrder"]
MATRICES["farKnown"] = MATRICES["shortOrder"]


# Explicitly inherit each named state. A bare States subclass failed at actor creation.
# Enumerate the sibling links in every Links class that the tests reopen.
LINKS = {
    "Init": "Always",
    "Combat": "Leader_near_tgt Always",
    "Test_reload": "Reload No_cover",
    "Search_path__Covering": "Cover_reached No_cover",
    "Next_target__Out": "Abort_Vehicle Abort_No_combat Reload Stop_covering Random_delay",
    "Start": "Vehicle Combat No_combat",
    "Provide_cover__Out": "Abort_Vehicle Abort_No_combat Reload Stop_covering Random_delay",
    "Clean_up": "Always",
    "Leader": "Always",
    "Search_path__No": "Cover_reached No_cover",
    "Drop_to_ground": "Always",
    "Reload": "No_cover",
    "Excluded": "Always",
    "Reload__Hiden_": "Always",
    "Search_path__No_1": "Cover_reached No_cover",
    "Hide_in_cover__Hidden": "Abort_Vehicle Abort_No_combat Reload Stop_covering Random_delay",
    "Hide_or_Out_": "Random Otherwise",
    "Drop_to_ground_1": "Always",
}


def inherited(changes):
    edits = {ENTRIES[i][0]: ENTRIES[i][2] for i in changes}
    parts = []
    for state, links in LINKS.items():
        parts.append(f"class {state}: {state} {{")
        init = edits.get(f"{state}/Init/function")
        if init:
            parts.append(f'class Init: Init {{ function = "{init}"; }};')
        if any(path.startswith(state + "/Links/") for path in edits):
            parts.append("class Links: Links {")
            for link in links.split():
                dest = edits.get(f"{state}/Links/{link}/to")
                body = f'to = "{dest}";' if dest else ""
                parts.append(f"class {link}: {link} {{ {body} }};")
            parts.append("};")
        parts.append("};")
    return "\n".join(parts)


def references():
    """Declare the nested bases without supplying any values on the stock classes."""
    declarations = []
    for state, links in LINKS.items():
        fields = [path for path, _, _ in ENTRIES if path.startswith(state + "/")]
        content = ""
        if any("/Init/" in path for path in fields):
            content += "class Init;"
        if any("/Links/" in path for path in fields):
            labels = " ".join(f"class {link};" for link in links.split())
            content += f"class Links {{ {labels} }};"
        declarations.append(f"class {state} {{ {content} }};" if content else f"class {state};")
    return "class Formation { class States { " + " ".join(declarations) + " }; };"


def config():
    lines = [
        'class CfgPatches { class BCR_Controls { requiredVersion = 2.22;',
        'requiredAddons[] = {"A3_Characters_F","bcombat"};',
        'units[] = {' + ",".join(json.dumps(k) for k in TYPES if k != "B_Soldier_F") + "}; weapons[] = {}; }; };",
        'class CfgFSMs {', references(),
    ]
    for name, changes in STATES.items():
        if name != "Formation":
            lines.append(f"class {name}: Formation {{ class States: States {{ {inherited(changes)} }}; }};")
    lines.append("}; class CfgVehicles { class B_Soldier_F;")
    for soldier, (machine, danger) in TYPES.items():
        if soldier != "B_Soldier_F":
            lines.append(f'class {soldier}: B_Soldier_F {{ scope = 1; fsmFormation = "{machine}";')
            if danger:
                lines.append('fsmDanger = "-";')
            lines.append("};")
    lines.append("};")
    return ("\n".join(lines) + "\n").encode()


def manifest(panel, data):
    controls = []
    for soldier in MATRICES[panel]:
        machine, danger = TYPES[soldier]
        values = []
        if machine:
            values = [changed if i in STATES[machine] else base
                      for i, (_, base, changed) in enumerate(ENTRIES)]
        controls.append([soldier, machine, danger, values])
    return json.dumps([sha256(data).hexdigest(), [k.split("/") for k, _, _ in ENTRIES], controls])
