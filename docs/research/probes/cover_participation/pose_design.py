"""Native actions on stationary soldiers, separate from contact and controller work."""
PANELS = {"action":24, "reverse":24, "move":24, "restricted":18, "cycles":19, "after":24}


FINE = ("finePose", "fineRepeat", "fineLock", "leanPose", "fineMove", "fineAfter")
PANELS.update(dict.fromkeys(FINE,24))


def actors(panel, rotation):
    if panel in FINE:
        rows = []
        for pose in ("UP","MIDDLE"):
            tokens = ["Stop","AdjustF","AdjustB","AdjustR"]
            if panel=="leanPose":
                tokens = ["Stop","LeanLeft","LeanRight","LeanLeftToggle","LeanRightToggle","AdjustL"]
            for guard in (("path","stop") if panel=="fineLock" else ("free",)):
                for token in tokens:
                    verb = "none" if token=="Stop" else "move" if panel=="fineMove" else "native"
                    rows.append(["_".join((pose,token,guard)),pose,verb,token,guard])
        if panel!="fineLock":
            rows.append(["rise","MIDDLE","vertical","Up","free"])
        return rows[::-1] if rotation%2==0 else rows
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
