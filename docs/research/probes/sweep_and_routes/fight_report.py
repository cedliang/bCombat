"""Route answers in fights, from the [RC] lines of `ab` run directories: fight_report.py DIRECTORY..."""
import collections
import pathlib
import statistics as st
import sys


def q(values, *points):
    values = sorted(values)
    return "/".join(f"{values[min(len(values) - 1, int(p * len(values)))]:.0f}" for p in points) if values else "-"


for argument in sys.argv[1:]:
    builds = collections.defaultdict(lambda: collections.defaultdict(list))
    for log in sorted(pathlib.Path(argument).glob("*-s*.log")):
        build = "head" if "head" in log.name else "base"
        b = builds[build]
        b["missions"].append(log.name)
        for line in log.read_text(errors="replace").splitlines():
            if "[RC] " in line:
                kind, man, at, *rest = line.split("[RC] ")[1].rstrip('"').split(" ")
                b[kind].append({"key": (log.name, man, at), **dict(zip(rest[::2], rest[1::2]))})
    for build, b in sorted(builds.items()):
        answers = {a["key"]: a for a in b["answer"]}
        for held, label in (("0", "before the first step"), ("1", "already walking")):
            asks = [a for a in b["ask"] if a["held"] == held and (a["open"] == "1" or a["key"] in answers)]
            lost = [a for a in asks if a["key"] not in answers]
            print(f"{argument.split('/')[-1]} {build}, {len(b['missions'])} missions, {label}: planners asked {len(asks)}, never answered {len(lost)},"
                  f" answered but no longer read {sum(answers[a['key']]['read'] == '0' for a in asks if a['key'] in answers)};"
                  f" scripts at work {q([int(a['scripts']) for a in asks], .5, .9, 1)}")
        walks = [w for w in b["walk"] if w["held"] == "0"]
        planned = [w for w in walks if not (w["ms"] == "0" and w["result"] != "none")]
        none = [w for w in planned if w["result"] == "none"]
        why = collections.Counter(w["result"] for w in planned if not w["result"].startswith("route"))
        print(f"    walks that asked {len(walks)}, of which waited for a planner {len(planned)}: without an answer {len(none)}, route"
              f" {sum(w['result'].startswith('route') for w in planned)}, {dict(why)}; wait ms 50/90/longest {q([int(w['ms']) for w in planned], .5, .9, 1)}")
