"""Native actions on stationary soldiers, separate from contact and controller work."""
PANELS = {"action":24, "reverse":24, "move":24, "restricted":18, "cycles":19, "after":24}


def actors(panel, rotation):
    rows = []
    for pose in ("UP","MIDDLE"):
        for guard in (("path","stop") if panel=="restricted" else ("free",)):
            for token in ("Stop","AdjustL","AdjustR"):
                role = pose+"_"+token+"_"+guard
                verb = panel if panel in ("action","move") else "reverse"
                rows.append([role,pose,verb if token!="Stop" else "none",token,guard])
    if panel!="restricted":
        rows.append(["rise","MIDDLE","vertical","Up","free"])
    if rotation%2==0:
        rows.reverse()
    return rows
