"""Prints the parameters of a named case for lanes.sqf: python3 -I cases.py NAME"""
import json
import sys

CANCELS = ["keep", "both", "dfNull", "cfNull", "ctNull", "cwNull", "dsfZero", "dsfNull", "fatNull", "dfSelf", "dfSelfBoth", "dtSelf",
           "ignore", "forget", "careless", "pulseFrame", "pulseLong", "regroup", "helper", "helperLocal", "helperLocalBoth", "helperTarget",
           "helperSimple", "helperKept", "helperKeptBoth"]


def width(order, n):
    """Hold-fire orders of every kind 2.5 s after the order to fire, and the same with no order."""
    lanes = []
    for name, first in (("order", [order]), ("none", [])):
        for mode in ("BLUE", "GREEN", "WHITE", "uBLUE", "uGREEN", "uWHITE", "lock"):
            squad = [["squad", True]] if mode[0] == "u" else []
            steps = [[0.1, *first]] if first else []
            steps += [[2.5, mode], [20, "unlock", "BLUE"] if mode == "lock" else [20, "YELLOW", "uYELLOW"]]
            lanes.append([f"{name} {mode}", n, steps, squad])
    # A lock and a hold-fire order together, then only the lock lifted.
    return lanes


def life(order, n):
    """What the order outlives, under BLUE."""
    do = [0.1, order]
    return [
        ["dead, second enemy", n, [do, [2.5, "kill"], [4, "BLUE"], [8, "second"]]],
        ["no order, second enemy", n, [[2.5, "kill"], [4, "BLUE"], [8, "second"]]],
        ["out of sight 60 s", n, [do, [2.5, "BLUE", "away"], [62.5, "back"]]],
        ["waypoint", n, [do, [2.5, "BLUE", "wp"]]],
        ["mission order replaced it", n, [do, [2.5, "second", "fireSecond"], [4, "BLUE"]]],
        ["stays yellow", n, [do]],
    ]


def orders(n):
    """What a way to end the order does to the soldier's other orders, under YELLOW. BLUE at 14 s shows whether it was ended."""
    lanes = []
    for what in ("", "stop", "domove", "bossgo"):
        for c in ("keep", "both", "dsfZero", "dsfUnder", "dsfUnderBoth", "helperKept", "helperKeptBoth", "helperLocalBoth", "light"):
            steps = [[0.1, "doFire"], *([[2, what]] if what else []), [5, c], [14, "BLUE"]]
            lanes.append([f"{what or 'free'} {c}", n, steps, [["squad", True]]])
    return lanes


def friend(n):
    """A soldier of his own side in the lane, 12 m in front of him, under YELLOW."""
    lanes = [["friend, no order", n, [[2.5, "friend"]]], ["friend, order", n, [[0.1, "doFire"], [2.5, "friend"]]]]
    for c in ("both", "helperKeptBoth", "dsfUnder"):
        lanes.append([f"friend, order {c}", n, [[0.1, "doFire"], [2.5, "friend"], [3, c]]])
        lanes.append([f"friend, lock 5 s, {c}", n, [[0.1, "doFire"], [2.5, "friend", "lock"], [5, c], [7.5, "unlock"]]])
    lanes.append(["friend, lock 5 s, no order", n, [[2.5, "friend", "lock"], [7.5, "unlock"]]])
    return lanes


def orders2(n):
    """The same for one way against none, with a soldier who never had an order."""
    lanes = []
    for what in ("", "domove", "bossgo", "stop"):
        for c in ("none", "keep", "both", "helperKeptBoth", "helperLocalBoth"):
            steps = [*([[0.1, "doFire"]] if c != "none" else []), *([[2, what]] if what else []), [5, "keep" if c == "none" else c]]
            lanes.append([f"{what or 'free'} {c}", n, steps, [["squad", True]]])
    return lanes


def near(first, n):
    """The same with him beside the line or farther out: does an order make the engine less careful?"""
    lanes = []
    for at in ([12, 0.35], [12, 0.6], [12, 0.9], [50, 0], [50, 0.6]):
        for name, order in (("no order", []), ("order", [[0.1, first]])):
            lanes.append([f"friend at {at}, {name}", n, [*order, [2.5, "friend"]], [["friendAt", at]]])
    return lanes


def blocked(n):
    """bCombat's own order, a friend in the lane, the task over, then hold fire and the friend gone."""
    return [["task, friend, over, BLUE, friend gone", n, [[0.1, "task"], [2.5, "friend"], [5, "clear", "mute"], [14, "BLUE"], [15, "friendGone"]]],
            ["task, friend stays", n, [[0.1, "task"], [2.5, "friend"]]],
            ["task, over, BLUE 8 s later", n, [[0.1, "task"], [2.5, "clear", "mute"], [10.5, "BLUE"]]]]


CLASSES = ["Land_HelipadEmpty_F", "Land_InvisibleBarrier_F", "Sign_Sphere10cm_F", "Land_ClutterCutter_small_F", "Land_PenBlack_F", "Land_Can_V1_F"]


def helpers(n):
    """Which kept object serves, and whether an object he already carries does."""
    lanes = [[f"class {c}", n, [[0.1, "doFire"], [2.5, "BLUE"], [4, f"kept {c}"], [18, "YELLOW"]]] for c in CLASSES]
    lanes += [[c, n, [[0.1, "doFire"], [2.5, "BLUE"], [4, c], [18, "YELLOW"]]] for c in ("uniform", "vest", "release")]
    # Does he turn towards the helper when he cannot see his enemy? And the mission's own doTarget over the old order.
    for c in ("keep", "both", "kept Land_InvisibleBarrier_F", "release"):
        lanes.append([f"enemy gone, {c}", n, [[0.1, "doFire"], [4, "away"], [7, c], [20, "keep"]]])
    lanes.append(["doTarget at the second, BLUE", n, [[0.1, "doFire"], [2.5, "second", "targetSecond"], [4, "BLUE"]]])
    lanes.append(["YELLOW release", n, [[0.1, "doFire"], [4, "release"], [14, "BLUE"]]])
    return lanes


def opening(n):
    """How soon and how much he fires: nothing, doTarget or doFire, with and without the fire task's AUTOTARGET lock."""
    lanes = []
    for rng, face in ((50, 0), (120, 0), (120, 150), (250, 0), (400, 0)):
        for name, acts in (("no order", []), ("doTarget", ["doTarget"]), ("doFire", ["doFire"]),
                           ("off, no order", ["autoOff"]), ("off, doTarget", ["autoOff", "doTarget"]), ("off, doFire", ["autoOff", "doFire"])):
            lanes.append([f"{rng} m, turned {face}: {name}", n, [[0, "keep", *acts]], [["rng", rng], ["face", face]]])
    return lanes


def compare(n, half):
    """doTarget against doFire where they might differ. AUTOTARGET is off, as in the fire task."""
    lanes = []
    scenes = [("250 m", [["rng", 250]], []), ("400 m", [["rng", 400]], []), ("unknown", [["known", False]], []), ("unknown, turned", [["known", False], ["face", 150]], []),
              ("low barrier 150 m", [["rng", 150], ["low", True]], []), ("rival nearer", [["rng", 150], ["rival", True]], []),
              ("machine gun 250 m", [["rng", 250], ["cls", "B_soldier_AR_F"]], []), ("member RED", [["squad", True]], ["RED"]),
              ("member YELLOW walking", [["squad", True]], ["bossgo"]), ("member RED walking", [["squad", True]], ["RED", "bossgo"])]
    for scene, options, before in scenes[5 * half:5 * half + 5]:
        for order in ("keep", "doTarget", "doFire"):
            lanes.append([f"{scene}: {order}", n, [[0, "autoOff", *before, order]], options])
    return lanes


def overwatch(n):
    """doTarget against doFire with TARGET off and the soldier held, as in the fire task's overwatch pause."""
    scenes = [("mg 250 m", [["rng", 250], ["cls", "B_soldier_AR_F"]], []), ("mg 120 m", [["cls", "B_soldier_AR_F"]], []),
              ("mg member walking", [["squad", True], ["cls", "B_soldier_AR_F"]], ["bossgo"]), ("rifle member walking", [["squad", True]], ["bossgo"])]
    lanes = []
    for scene, options, before in scenes:
        for order in ("keep", "doTarget", "doFire"):
            lanes.append([f"{scene}, TARGET off, held: {order}", n, [[0, "autoOff", "targetOff", "hold", *before, order]], options])
    # The earlier measurement again, with only AUTOTARGET off.
    for order in ("doTarget", "doFire"):
        lanes.append([f"mg 250 m, AUTOTARGET off only: {order}", n, [[0, "autoOff", order]], [["rng", 250], ["cls", "B_soldier_AR_F"]]])
    return lanes


def mission(n):
    """The mission's own order to fire while bCombat's fire task runs: at another enemy, and together with hold fire."""
    return [["second enemy, YELLOW", n, [[0.1, "task"], [2.5, "second", "fireSecond"], [8, "BLUE"]]],
            ["second enemy, BLUE at once", n, [[0.1, "task"], [2.4, "second"], [2.5, "BLUE", "fireSecond"]]],
            ["same enemy, BLUE at once", n, [[0.1, "task"], [2.5, "BLUE", "doFire"]]]]


def first(n, ours):
    """The mission's own order to fire comes first, then ours at the same enemy: does his order still outrank hold fire?"""
    return [["doFire, ours, BLUE", n, [[0.1, "doFire"], [2.5, ours], [6, "BLUE"]]],
            ["doFire under BLUE, ours never", n, [[0.1, "BLUE", "doFire"], [6, "keep"]]],
            ["doFire, BLUE", n, [[0.1, "doFire"], [6, "BLUE"]]],
            ["doFire at second, ours at first, BLUE", n, [[0.1, "second", "fireSecond"], [3, ours], [6, "BLUE"]]],
            ["doFire, ours, over, BLUE", n, [[0.1, "doFire"], [2.5, ours], [5, "clear" if ours == "task" else "keep", "mute"], [8, "BLUE"]]]]


def main():
    name = sys.argv[1]
    if name == "native1":
        half = [[c, 6, [[0.1, "doFire"], [2.5, "BLUE"], [4, c], [22, "YELLOW"]]] for c in CANCELS]
        waves = [[28, width("doFire", 6)], [28, half[:13]], [28, half[13:]]]
    elif name == "native2":
        waves = [[30, orders(4)], [25, friend(8)], [90, life("doFire", 6)]]
    elif name == "native3":
        waves = [[25, orders2(10)], [22, near("doFire", 8)]]
    elif name == "native4":
        waves = [[28, helpers(6)], [16, opening(10)]]
    elif name == "overwatch":
        lanes = overwatch(10)
        waves = [[20, lanes[:7]], [20, lanes[7:]]]
    elif name == "native5":
        waves = [[16, compare(10, 0)], [20, compare(10, 1)], [28, width("doTarget", 6)[:7]]]
    elif name == "safety":
        # bcombat_allow_lof_safety is off by default. After the six seconds of its own lock, hold fire, then a free lane.
        waves = [[34, [["friend, over, friend gone, BLUE", 8, [[0.1, "task"], [2.5, "friend"], [5, "clear", "mute"], [14, "friendGone", "BLUE"]]],
                       ["friend, over, BLUE, friend gone", 8, [[0.1, "task"], [2.5, "friend"], [5, "clear", "mute"], [14, "BLUE"], [15, "friendGone"]]],
                       ["friend stays, task runs", 8, [[0.1, "task"], [2.5, "friend"]]],
                       ["no friend", 8, [[0.1, "task"]]]]]]
    elif name in ("first_native", "first_task"):
        waves = [[24, first(12, "doTarget" if name == "first_native" else "task")]]
    elif name == "mission":
        waves = [[20, mission(24)]]
    elif name == "mod1":
        waves = [[28, width("task", 6)], [30, blocked(8)], [90, life("task", 6)]]
    print(json.dumps([waves, [["bcombat_allow_lof_safety", True]] if name == "safety" else []]))


if __name__ == "__main__":
    main()
