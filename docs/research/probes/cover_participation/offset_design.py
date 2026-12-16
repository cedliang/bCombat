"""Fixed mission treatments for the practical displacement comparison."""
CASES = ("offset", "offsetDuel", "offsetAuto", "offsetSide", "offsetLong", "offsetStock", "offsetOrder",
         "offsetBrief", "offsetBriefDuel")
TRIALS = {
    "stay": [],
    "once": [[12, 16]],
    "twice": [[12, 16], [22, 26]],
    "three": [[12, 16], [22, 26], [32, 36]],
    "long": [[12, 36]],
    "leave": [[12, -1]],
    "short": [[12, 13]],
}


def agenda(case):
    events = [(t, stage) for a, b in TRIALS["three"] for t, stage in ((a, "adjust"), (b, "return"))]
    if case == "offsetOrder":
        return events[:2] + [(32, "order"), (36, "gone")]
    if case in ("offsetBrief", "offsetBriefDuel"):
        events = [(12, "adjust"), (13, "return"), (16, "return")]
    if case in ("offsetDuel", "offsetBriefDuel"):
        events.extend([(10, "oppose"), (43, "lull")])
    return sorted(events + [(48, "gone"), (52, "order")])


def layout(case, lane, concrete, barrier):
    sites = [("inner", 2.30, "MIDDLE"), ("middle", 2.57, "MIDDLE"), ("outer", 2.65, "MIDDLE")]
    treatments = ("stay", "once", "three")
    if case in ("offsetBrief", "offsetBriefDuel"):
        treatments = ("stay", "short", "once")
    if case == "offsetAuto":
        sites = [(label, x, "AUTO") for label, x, _ in sites]
    if case == "offsetSide":
        sites = [("left", -2.43, "MIDDLE"), ("stand", 2.30, "UP"), ("far", -2.65, "MIDDLE")]
    if case == "offsetOrder":
        treatments = ("stay", "once", "leave")
    if case == "offsetLong":
        treatments = ("stay", "twice", "long")
    if case == "offsetStock":
        sites = [("wall", 2.15, "AUTO"), ("slope", .2, "UP"), ("auto", .2, "AUTO")]
    result = []
    for label, x, pose in sites:
        for arm in treatments:
            name = label + "-" + arm
            side = "AdjustL" if x < 0 else "AdjustR"
            if case == "offsetStock":
                # Ordinary maintenance chooses the point here, with no nominated offer.
                raised = label != "wall"
                row = lane(name, barrier if raised else concrete, (x, -6.8 if raised else -6.38),
                           pose=pose, mode="free", tilt=12 if raised else 0,
                           wall=(0, 0, .06 if raised else 0), action=side)
            else:
                row = lane(name, concrete, (x, -1.38), pose=pose, mode="admit",
                           start=(2.15 if x > 0 else -2.15, -6.38), action=side)
            result.append(row + [TRIALS[arm]])
    return result
