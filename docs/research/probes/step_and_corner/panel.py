"""The runs behind the report docs/research/step_and_corner.md, by the names it uses.

    python3 docs/research/probes/step_and_corner/panel.py                   the list
    python3 docs/research/probes/step_and_corner/panel.py NAME [NAME ...]   run them and read them
    python3 docs/research/probes/step_and_corner/panel.py --read NAME ...   read the records that are there
    python3 docs/research/probes/step_and_corner/panel.py --show NAME ...   print the two commands

The records go to .hemttout/sc/NAME, which is not tracked. The scenes have grown since the first of these runs: a repeat has the same
lanes and settings and today's tool.
"""
import argparse
from pathlib import Path
import shlex
import subprocess
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
OUT = ".hemttout/sc"

# name: (scene and missions, what is set in front of the scene, how it is read, what it is)
RUNS = {
    "survey60": ('survey 2 --fps 60 --plain', '', 'survey', 'every stride at every moment of stopping'),
    "survey30": ('survey 2 --fps 30 --plain', '', 'survey', ''),
    "stop_pilot": ('stop 2 --fps 60 --plain', 'SC_reps=2;', 'stop', 'nine ways of stopping a stride'),
    "stop_client": ('stop 1 --fps 60 --plain --client idle', 'SC_reps=3;SC_ways=["move","switch","both"];SC_whens=["jump3"];', 'stop', 'the same as another machine sees them'),
    "step60f": ('step 2 --fps 60 --plain', '', 'step --by stance --min-dist 0.4', 'the step tool, 24 marks by three stances, stopped by playMoveNow'),
    "step30f": ('step 2 --fps 30 --plain', '', 'step --by stance --min-dist 0.4', ''),
    "step_idle_nearf": ('step 1 --fps 60 --plain --client idle', 'SC_reps=2;SC_origin=[945,965,0];', 'step --by stance --min-dist 0.4', ''),
    "step_idle_farf": ('step 1 --fps 60 --plain --client idle', 'SC_reps=2;SC_origin=[2000,2000,0];', 'step --by stance --min-dist 0.4', ''),
    "step_owner_nearf": ('step 1 --fps 60 --plain --client owner', 'SC_reps=2;SC_origin=[945,965,0];', 'step --by stance --min-dist 0.4', ''),
    "step_owner_farf": ('step 1 --fps 60 --plain --client owner', 'SC_reps=2;SC_origin=[2000,2000,0];', 'step --by stance --min-dist 0.4', ''),
    "step_turnsf": ('step 1 --fps 60 --plain', 'SC_turns=5;SC_dists=[0.3,0.6,1.0];SC_bearings=[-90,90,180];', 'step --by stance', ''),
    "step_arms": ('step 1 --fps 60 --plain', 'SC_reps=2;SC_classes=["B_soldier_AR_F","B_soldier_LAT_F"];SC_stances=["kneel","stand"];SC_dists=[0.3,0.6,1.0,1.5];SC_bearings=[-90,90,180];', 'step --by stance', ''),
    "step_switch": ('step 2 --fps 60 --plain', 'SC_stopBy="switch";', 'step --by stance --min-dist 0.4', 'the step tool stopped by switchMove'),
    "step_switch_near": ('step 1 --fps 60 --plain --client idle', 'SC_stopBy="switch";SC_reps=2;SC_origin=[945,965,0];', 'step --by stance --min-dist 0.4', ''),
    "step_check": ('step 1 --fps 60 --plain', 'SC_reps=1;SC_bearings=[-90,90,180,-135,0,45];SC_dists=[0.2,0.45,0.8,1.25];', 'step --by stance --min-dist 0.4', 'a small panel of the step tool'),
    "guards3": ('guards 1 --fps 60 --plain', '', 'guards', 'locks, orders, weapons, walls; the step in a squad'),
    "fire60": ('fire 2 --fps 60 --plain', '', 'fire', 'does he fire during a stride'),
    "fire30": ('fire 2 --fps 30 --plain', '', 'fire', ''),
    "fire_ways": ('fire 2 --fps 60 --plain', 'SC_reps=6;SC_drives=["off","switch","action","trigger","walk"];SC_strides=[["stand",["none","AmovPercMwlkSrasWrflDl","AmovPercMwlkSrasWrflDr","AmovPercMwlkSrasWrflDb"]],["kneel",["none","AmovPknlMwlkSrasWrflDl","AmovPknlMwlkSrasWrflDr","AmovPknlMwlkSrasWrflDb"]]];', 'fire', 'other ways to have him fire on the move'),
    "lean3": ('lean 1 --fps 60 --plain', '', 'lean', 'ten leans, with and without a step back'),
    "leanwall": ('leanwall 1 --fps 60 --plain', '', 'leanwall', 'how near a wall may be ahead of a lean'),
    "anchor2": ('resight 2 --fps 60 --plain', 'SC_reps=4;SC_mode="YELLOW";SC_squad="solo";SC_aids=["none"];SC_hides=[6];SC_enemies=["quiet"];SC_methods=["lean"];SC_stances=["kneel","stand"];SC_mirrors=[1,-1];SC_perWave=32;SC_anchors=[[0.1,0.8],[0.2,0.8],[0.3,0.8],[0.4,0.8],[0.1,1.0],[0.2,1.0],[0.3,1.0],[0.4,1.0],[0.1,1.2],[0.2,1.2],[0.3,1.2],[0.4,1.2],[0.1,1.4],[0.2,1.4],[0.3,1.4],[0.4,1.4],[0.1,1.7],[0.2,1.7],[0.3,1.7],[0.4,1.7]];', 'resight --by stance,side,face,inside', 'where the anchor lies for a lean'),
    "stepout": ('resight 4 --fps 60 --plain', 'SC_reps=4;SC_mode="YELLOW";SC_squad="solo";SC_aids=["none"];SC_hides=[6];SC_enemies=["quiet"];SC_methods=["step"];SC_stances=["kneel","stand"];SC_mirrors=[1,-1];SC_perWave=36;SC_anchors=[[0.35,0.8,0.1],[0.35,0.8,0.2],[0.35,0.8,0.3],[0.35,0.8,0.45],[0.35,0.8,0.6],[0.35,1.2,0.1],[0.35,1.2,0.2],[0.35,1.2,0.3],[0.35,1.2,0.45],[0.35,1.2,0.6],[0.35,1.6,0.3],[0.35,1.6,0.45],[0.35,0.5,0.3],[0.2,1.2,0.3],[0.5,1.2,0.3]];', 'resight --by stance,side,face,inside,out', 'where the anchor and the place out lie for a step'),
    "stepout_switch": ('resight 1 --fps 60 --plain', 'SC_mode="YELLOW";SC_squad="solo";SC_aids=["none"]; SC_reps=4;SC_hides=[6];SC_enemies=["quiet"];SC_methods=["step"];SC_stances=["kneel","stand"];SC_mirrors=[1,-1];SC_perWave=32;SCT_stop_by="switch";SC_anchors=[[0.35,1.2,0.3],[0.35,1.2,0.45]];', 'resight --by stance,side,out', ''),
    "trace_lean": ('resight 1 --fps 60 --plain', 'SC_reps=4;SC_mode="YELLOW";SC_squad="solo";SC_aids=["none"];SC_hides=[6];SC_enemies=["quiet"];SC_methods=["lean"];SC_stances=["kneel","stand"];SC_mirrors=[1,-1];SC_perWave=32;SC_trace_on=true;SC_anchors=[[0.15,1.2],[0.35,1.2]];', 'resight --by stance,side,inside', 'the late first round of a lean to the left, standing'),
    "trace_wall": ('resight 1 --fps 60 --plain', 'SC_mode="YELLOW";SC_squad="solo";SC_aids=["none"];SC_reps=1;SC_hides=[3,6,12];SC_enemies=["quiet"];SC_methods=["lean"];SC_stances=["stand"];SC_mirrors=[1,-1];SC_trace_on=true;SC_anchors=[[0.15,1.3],[0.2,1.3],[0.25,1.3],[0.3,1.3],[0.35,1.3]];', 'resight --by side,inside,hide', ''),
    "trace_corner": ('resight 1 --fps 60 --plain', 'SC_mode="YELLOW";SC_squad="solo";SC_aids=["none"];SC_reps=1;SC_hides=[3,6,12];SC_enemies=["quiet"];SC_methods=["lean"];SC_stances=["stand"];SC_mirrors=[1,-1];SC_trace_on=true;SC_anchors=[[0.15,1.3],[0.2,1.3],[0.25,1.3],[0.3,1.3],[0.35,1.3]]; SC_kind="corner";', 'resight --by side,inside,hide', ''),
    "hide12": ('resight 1 --fps 60 --plain', 'SC_mode="YELLOW";SC_squad="solo";SC_aids=["none"];SC_reps=3;SC_hides=[1,4,10,25];SC_enemies=["quiet","firing"];SC_stances=["kneel"];SC_mirrors=[1,-1];SC_perWave=48;SC_anchors=[[0.35,1.2]];', 'resight --by method,hide,enemy', 'out again after a time hidden: lean and step'),
    "hide12_switch": ('resight 1 --fps 60 --plain', 'SC_mode="YELLOW";SC_squad="solo";SC_aids=["none"];SC_reps=3;SC_hides=[1,4,10,25];SC_enemies=["quiet","firing"];SC_stances=["kneel"];SC_mirrors=[1,-1];SC_perWave=48;SC_anchors=[[0.35,1.2]]; SC_methods=["step"];SCT_stop_by="switch";', 'resight --by hide,enemy', ''),
    "left_wall": ('resight 1 --fps 60 --plain', 'SC_reps=4;SC_mode="YELLOW";SC_squad="solo";SC_aids=["none"];SC_hides=[4,10];SC_enemies=["quiet"];SC_methods=["lean"];SC_stances=["kneel","stand"];SC_mirrors=[-1];SC_perWave=40;SC_anchors=[[0.15,1.3],[0.2,1.3],[0.25,1.3],[0.3,1.3],[0.35,1.3]];', 'resight --by stance,inside', 'a lean to the left by how far inside the edge he hides'),
    "left_corner": ('resight 1 --fps 60 --plain', 'SC_reps=4;SC_mode="YELLOW";SC_squad="solo";SC_aids=["none"];SC_hides=[4,10];SC_enemies=["quiet"];SC_methods=["lean"];SC_stances=["kneel","stand"];SC_mirrors=[-1];SC_perWave=40;SC_anchors=[[0.15,1.3],[0.2,1.3],[0.25,1.3],[0.3,1.3],[0.35,1.3]]; SC_kind="corner";', 'resight --by stance,inside', ''),
    "left_0.25": ('arms 1 --fps 30 --plain', 'SC_kinds=["corner","wall"];SC_mirrors=[-1];SC_stances=["kneel"];SC_enemies=["quiet","firing"];SC_knows=["seen"];SC_time=60;SC_reps=7;SC_perWave=28;SC_arms=["lean+hush"]; SCC_spots=createHashMapFromArray [["kneel R",[0.35,0.3]],["kneel L",[0.25,0.45]],["stand R",[0.42,0.3]],["stand L",[0.35,0.45]]];', 'arms', 'the same in the routine, kneeling'),
    "left_0.30": ('arms 1 --fps 30 --plain', 'SC_kinds=["corner","wall"];SC_mirrors=[-1];SC_stances=["kneel"];SC_enemies=["quiet","firing"];SC_knows=["seen"];SC_time=60;SC_reps=7;SC_perWave=28;SC_arms=["lean+hush"]; SCC_spots=createHashMapFromArray [["kneel R",[0.35,0.3]],["kneel L",[0.30,0.45]],["stand R",[0.42,0.3]],["stand L",[0.35,0.45]]];', 'arms', ''),
    "left_0.35": ('arms 1 --fps 30 --plain', 'SC_kinds=["corner","wall"];SC_mirrors=[-1];SC_stances=["kneel"];SC_enemies=["quiet","firing"];SC_knows=["seen"];SC_time=60;SC_reps=7;SC_perWave=28;SC_arms=["lean+hush"]; SCC_spots=createHashMapFromArray [["kneel R",[0.35,0.3]],["kneel L",[0.35,0.45]],["stand R",[0.42,0.3]],["stand L",[0.35,0.45]]];', 'arms', ''),
    "stand_left_0.6": ('arms 1 --fps 60 --plain', 'SC_kinds=["corner","wall"];SC_mirrors=[-1];SC_stances=["stand"];SC_enemies=["quiet","firing"];SC_knows=["seen"];SC_time=60;SC_reps=4;SC_perWave=32;SC_arms=["step+hush+pulse","step+switch+hush+pulse"];SCC_spots=createHashMapFromArray [["kneel R",[0.35,0.3]],["kneel L",[0.3,0.45]],["stand R",[0.42,0.3]],["stand L",[0.35,0.6]]];', 'arms --by arm,enemy,kind', 'the step to the left, standing, 0.6 m past the edge'),
    "stand_left_0.45": ('arms 1 --fps 60 --plain', 'SC_kinds=["corner","wall"];SC_mirrors=[-1];SC_stances=["stand"];SC_enemies=["quiet","firing"];SC_knows=["seen"];SC_time=60;SC_reps=4;SC_perWave=32;SC_arms=["step+hush+pulse","step+switch+hush+pulse"];SCC_spots=createHashMapFromArray [["kneel R",[0.35,0.3]],["kneel L",[0.3,0.45]],["stand R",[0.42,0.3]],["stand L",[0.35,0.45]]];', 'arms --by arm,enemy,kind', 'the same 0.45 m past it'),
    "shapes": ('shapes 1 --fps 60 --plain', '', '', 'do rays tell the shape of a thing'),
    "detect9": ('detect 1 --fps 60 --plain', '', 'detect', 'the recogniser: the lanes and 30 things'),
    "bodies8": ('bodies 1 --fps 60 --plain', '', 'bodies', 'the recogniser checked with bodies'),
    "bodies9s": ('bodies 1 --fps 60 --plain', 'SC_stance="stand"', 'bodies', ''),
    "seat1": ('seat 1 --fps 60 --plain', 'SCT_stop_by="switch";SCR_lean_back="action";', 'seat', 'the catchment and the word to stop'),
    "seat2": ('seat 1 --fps 60 --plain', 'SCT_stop_by="switch";SCR_lean_back="step";', 'seat', ''),
    "seat3": ('seat 1 --fps 60 --plain', 'SCT_stop_by="switch";SCR_lean_back="step";SCR_back_gait="tac";', 'seat', ''),
    "arms_p2": ('arms 1 --fps 60 --plain', 'SC_reps=2;SC_time=60;SC_mode="RED";SC_kinds=["wall"];SC_enemies=["quiet"];SC_knows=["seen"];SC_mirrors=[1];SC_arms=["plain","lean","lean+accept","lean+restop","lean+pulse","lean+yellow","lean+speed","lean+path","lean+move"];', 'arms', 'a first look at seven ways of keeping him in RED, alone'),
    "arms_red_solo": ('arms 2 --fps 60 --plain', 'SC_mode="RED";SC_kinds=["corner","wall"];SC_mirrors=[1,-1];SC_stances=["kneel"];SC_enemies=["quiet","firing"];SC_knows=["seen"];SC_time=60;SC_arms=["plain","lean","step+switch","lean+pulse","lean+yellow","lean+speed","lean+path","lean+move"]; SC_reps=2;SC_squad="solo";', 'arms', 'eight ways of keeping him in RED'),
    "arms_red_led": ('arms 2 --fps 60 --plain', 'SC_mode="RED";SC_kinds=["corner","wall"];SC_mirrors=[1,-1];SC_stances=["kneel"];SC_enemies=["quiet","firing"];SC_knows=["seen"];SC_time=60;SC_arms=["plain","lean","step+switch","lean+pulse","lean+yellow","lean+speed","lean+path","lean+move"]; SC_reps=2;SC_squad="led";', 'arms', ''),
    "final_plain": ('arms 4 --fps 60 --plain', 'SC_kinds=["corner","wall"];SC_mirrors=[1,-1];SC_enemies=["quiet","firing"];SC_knows=["seen"];SC_time=90;SC_perWave=32; SC_stances=["kneel","stand"];SC_reps=4;SC_arms=["plain","lean+hush+pulse","step+hush+pulse","step+switch+hush+pulse"];', 'arms --by arm,enemy,stance,side', 'the three arms: plain Arma and the prototype'),
    "final_mod": ('arms 1 --fps 60', 'SC_kinds=["corner","wall"];SC_mirrors=[1,-1];SC_enemies=["quiet","firing"];SC_knows=["seen"];SC_time=90;SC_perWave=32; SC_stances=["kneel"];SC_reps=6;SC_lean=false;', 'arms --by arm,enemy,kind', 'the three arms: bCombat'),
    "final_mod_lean": ('arms 1 --fps 60', 'SC_kinds=["corner","wall"];SC_mirrors=[1,-1];SC_enemies=["quiet","firing"];SC_knows=["seen"];SC_time=90;SC_perWave=32; SC_stances=["kneel"];SC_reps=6;SC_lean=true;', 'arms --by arm,enemy,kind', ''),
    "final_red": ('arms 1 --fps 60 --plain', 'SC_mode="RED";SC_kinds=["corner","wall"];SC_mirrors=[1,-1];SC_stances=["kneel"];SC_enemies=["quiet","firing"];SC_knows=["seen"];SC_time=60;SC_perWave=32;SC_squad="led"; SC_reps=4;SC_arms=["plain","lean+hush","lean+hush+pulse","step+switch+hush+pulse"];', 'arms', 'the arms in RED'),
    "final_red_mod": ('arms 1 --fps 60', 'SC_mode="RED";SC_kinds=["corner","wall"];SC_mirrors=[1,-1];SC_stances=["kneel"];SC_enemies=["quiet","firing"];SC_knows=["seen"];SC_time=60;SC_perWave=32;SC_squad="led"; SC_reps=4;SC_lean=false;', 'arms', ''),
    "red_hidden": ('arms 1 --fps 60 --plain', 'SC_mode="RED";SC_kinds=["corner","wall"];SC_mirrors=[1,-1];SC_stances=["kneel"];SC_enemies=["quiet","firing"];SC_knows=["seen"];SC_time=60;SC_perWave=32;SC_squad="led";SC_reps=4;SC_arms=["lean+hush+pulse","lean+hush+hidden","step+switch+hush+hidden"];', 'arms', 'the pulse only while he is hidden'),
    "hush": ('arms 1 --fps 30 --plain', 'SC_kinds=["corner"];SC_mirrors=[1,-1];SC_stances=["kneel","stand"];SC_enemies=["quiet"];SC_knows=["seen"];SC_time=60;SC_reps=2;SC_perWave=32;SC_arms=["lean","lean+hush","step+switch+hush","auto+switch+hush+pulse"];', 'arms', 'holding fire while hidden'),
    "auto2": ('arms 1 --fps 60 --plain', 'SC_kinds=["corner","wall","crate","crateE","jog"];SC_mirrors=[1,-1];SC_stances=["kneel","stand"];SC_enemies=["firing"];SC_knows=["seen"];SC_time=60;SC_reps=2;SC_perWave=40;SC_arms=["auto+switch+hush+pulse"];', 'arms', "the maintainer's cases, lean or step by its own choice"),
    "blocked2": ('arms 1 --fps 60 --plain', 'SCC_standoffs=[0.9];SCC_lean_free=0;SC_kinds=["corner","wall"];SC_mirrors=[1,-1];SC_stances=["kneel","stand"];SC_enemies=["firing"];SC_knows=["seen"];SC_time=45;SC_reps=3;SC_perWave=24;SC_arms=["auto+switch+hush+pulse"];', 'arms', 'a lean that a wall keeps from moving'),
    "reported": ('arms 2 --fps 60 --plain', 'SC_kinds=["corner","wall"];SC_mirrors=[1,-1];SC_stances=["kneel","stand"];SC_enemies=["quiet"];SC_knows=["reported"];SC_time=60;SC_reps=2;SC_perWave=24;SC_arms=["plain","lean+hush+pulse","step+hush+pulse"];', 'arms', 'he knows the enemy from his leader only'),
    "throw2": ('throw 1 --fps 60', '', '', "bCombat's throw at walls (rows W, no reader)"),
    "throw_on": ('arms 1 --fps 60', 'SC_kinds=["wall"];SC_mirrors=[1,-1];SC_stances=["kneel"];SC_enemies=["quiet"];SC_knows=["seen"];SC_time=20;SC_reps=4;SC_perWave=8;SC_lean=false;', 'arms', 'the first throw at a wall'),
    "throw_off": ('arms 1 --fps 60', 'SC_kinds=["wall"];SC_mirrors=[1,-1];SC_stances=["kneel"];SC_enemies=["quiet"];SC_knows=["seen"];SC_time=20;SC_reps=4;SC_perWave=8;SC_lean=false; SC_grenades=false;', 'arms', ''),
    "watch_end": ('watch 1 --fps 60 --plain', '', '', 'every scene of the mission to watch, without a screen'),
    "watch_sqm": ('watch 1 --fps 60 --sqm', 'SC_steps=["kneel"];SC_kinds=["corner","house"];SC_cases=[["kneel",1]];', '', 'the mission to watch loaded by its own mission file'),
    "watch_endmod": ('watch 1 --fps 60', 'SC_cases=[["kneel",1],["stand",-1]];', '', ''),
}


def commands(name):
    how, setting, reader, _ = RUNS[name]
    scene, *rest = how.split()
    run = ["python3", "docs/research/probes/step_and_corner/run.py", scene + ".sqf", *rest, "--timeout", "1500"]
    run += ["--set", setting] if setting else []
    run += ["--out", f"{OUT}/{name}"]
    what, *options = reader.split() or [""]
    read = ["python3", "-I", "docs/research/probes/step_and_corner/read.py", what, f"{OUT}/{name}", *options] if what else ["grep", "-rhF", "[SC]", f"{OUT}/{name}"]
    return run, read


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("names", nargs="*", metavar="NAME")
    parser.add_argument("--read", action="store_true")
    parser.add_argument("--show", action="store_true")
    args = parser.parse_args()
    unknown = [n for n in args.names if n not in RUNS]
    if unknown:
        parser.error("no such run: " + ", ".join(unknown))
    if not args.names:
        for name, (how, _, _, what) in RUNS.items():
            print(f"{name:18} {how:52} {what}")
        return 0
    failed = 0
    for name in args.names:
        run, read = commands(name)
        if args.show:
            print(shlex.join(run), shlex.join(read), sep="\n")
            continue
        if not args.read and subprocess.run(run, cwd=ROOT).returncode:
            print(f"{name}: the run failed")
            failed = 1
            continue
        failed |= subprocess.run(read, cwd=ROOT).returncode != 0
    return int(failed)


if __name__ == "__main__":
    sys.exit(main())
