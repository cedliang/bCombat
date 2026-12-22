"""A test-only config addon that gives soldiers in every stock formation the fifth slot value. File and Diamond ship it at 0.

The value is undocumented. Without it, followers in COMBAT leave their slots to move from cover to cover on their own.
"""
# The game's own rows (dta/bin.pbo, cfgFormations >> West). Other sides inherit from West.
STOCK = {
    "formColumnFixed": {"Fixed": [(-1, 0, 0, 0), (0, 0, -1, 0.7853982), (1, 0, -1, -0.7853982), (2, 0, -1, 3.1415927)],
                        "Pattern": [(-1, 0, -1, 0), (0, 0, -1, 0.7853982), (1, 0, -1, -0.7853982), (2, 0, -1, 3.1415927)]},
    "Staggered": {"Fixed": [(-1, 0, 0, 0), (0, 1, -1, 0.7853982), (1, -1, -1, -0.7853982), (2, 1, -1, 3.1415927)],
                  "Pattern": [(-1, -1, -1, 0), (0, 1, -1, 0.7853982), (1, -1, -1, -0.7853982), (2, 1, -1, 3.1415927)]},
    "Wedge": {"Fixed": [(-1, 0, 0, 0), (0, 1, -1, 0.7853982)],
              "Pattern": [(-2, -1, -1, -0.7853982), (-1, 1, -1, 0.7853982)]},
    "EchelonLeft": {"Fixed": [(-1, 0, 0, 0), (0, -1, -1, -0.7853982), (1, -1, -1, -0.7853982), (2, -1, -1, -1.5707964)],
                    "Pattern": [(-1, -1, -1, 0), (0, -1, -1, -0.7853982), (1, -1, -1, -0.7853982), (2, -1, -1, -1.5707964)]},
    "EcholonRight": {"Fixed": [(-1, 0, 0, 0), (0, 1, -1, 0.7853982), (1, 1, -1, 0.7853982), (2, 1, -1, 1.5707964)],
                     "Pattern": [(-1, 1, -1, 0), (0, 1, -1, 0.7853982), (1, 1, -1, 0.7853982), (2, 1, -1, 1.5707964)]},
    "Vee": {"Fixed": [(-1, 0, 0, -0.7853982), (0, 1, 0, 0.7853982)],
            "Pattern": [(-2, -1, 1, -0.7853982), (-1, 1, 1, 0.7853982)]},
    "Line": {"Fixed": [(-1, 0, 0, 0), (0, 1, 0, 0)], "Pattern": [(-2, -1, 0, 0), (-1, 1, 0, 0)]},
}


def config(value, leader):
    """leader also gives the value to the first fixed place, which is the squad leader's."""
    out = ['class CfgPatches { class town_slots { units[] = {}; weapons[] = {}; requiredVersion = 2.22;'
           ' requiredAddons[] = {"A3_Data_F_Decade_Loadorder"}; }; };', "class cfgFormations { class West {"]
    for name, parts in STOCK.items():
        out.append(f"class {name} {{")
        for part, rows in parts.items():
            out.append(f"class {part} {{")
            for i, row in enumerate(rows, 1):
                cells = row if part == "Fixed" and i == 1 and not leader else (*row, value)
                out.append(f"FormationPositionInfo{i}[] = {{{', '.join(map(str, cells))}}};")
            out.append("};")
        out.append("};")
    return "\n".join(out + ["}; };", ""]).encode()
