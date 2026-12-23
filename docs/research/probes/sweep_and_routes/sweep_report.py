"""Tables from the [SW] lines of one or more run directories or logs: sweep_report.py PATH...

One mission is one log. Counts are pooled over the missions of a group (scenario and frame cap), and the spread between
missions stands beside the figures that matter.
"""
import collections
import pathlib
import re
import statistics as st
import sys


def quantiles(values, points=(0.5, 0.9, 1.0)):
    values = sorted(values)
    if not values:
        return "none"
    return " / ".join(f"{values[min(len(values) - 1, int(p * len(values)))]:.2f}" for p in points)


def pairs(words):
    return dict(zip(words[::2], words[1::2]))


def read(path):
    text = path.read_text(errors="replace")
    mission = collections.defaultdict(list)
    for line in text.splitlines():
        if "[SW] " not in line:
            continue
        words = line.split("[SW] ")[1].rstrip('"').split(" ")
        kind = words[0]
        if kind == "sweep":
            mission[kind].append({"at": float(words[2]), **{k: float(v) for k, v in pairs(words[3:]).items()}})
        elif kind == "man":
            row = pairs(words[3:])
            gaps = [float(g) for g in row.pop("gaps", "").split(",") if g]
            kept = {k: float(v) for k, v in (part.split("=") for part in row.pop("kept", "").split(";") if part)}
            mission[kind].append({"role": words[2], "gaps": gaps, "kept": kept, **{k: float(v) for k, v in row.items()}})
        elif kind in ("release", "review", "reassess", "wait", "leader"):
            row = pairs(words[4:])
            mission[kind].append({"at": float(words[1]), "man": words[2], "role": words[3], **{
                k: v if k in ("why", "shadow", "answer") else float(v) for k, v in row.items()}})
        elif kind == "orphanlog":
            mission[kind].append(" ".join(words[4:7]))
        elif kind == "orphan":
            mission[kind].append({k: float(v) for k, v in (part.split("=") for part in words[5].split(";"))})
        elif kind == "act":
            mission[kind].append({"at": float(words[1]), "man": words[2], "role": words[3], "what": words[4]})
        elif kind == "stop":
            mission["name"] = words[1]
            mission["seconds"] = float(words[3])
            mission["shadow"] = float(words[7])
            mission["fps"] = float(words[9])
    found = re.search(r"PERF bench\S* .*?fps=([\d.]+).*?ratiomin=([\d.]+).*?maxms=([\d.]+)", text)
    # On a Headless Client the server's PERF line says nothing about the machine under test.
    mission["perf"] = tuple(map(float, found.groups())) if found else (mission.get("fps", 0), "client", "client")
    return mission


groups = collections.defaultdict(list)
for argument in sys.argv[1:]:
    root = pathlib.Path(argument)
    for log in sorted(root.glob("*-s*.log")) if root.is_dir() else [root]:
        mission = read(log)
        if "name" not in mission:
            print("incomplete:", log)
            continue
        groups[mission["name"], round(mission["perf"][0] / 5) * 5].append(mission)

for (name, fps), missions in sorted(groups.items()):
    rows = lambda kind: [row for m in missions for row in m[kind]]
    print(f"\n== {name} at {fps} fps, {len(missions)} missions; fps, ratiomin, maxms:", [m["perf"] for m in missions])
    sweeps = rows("sweep")
    print("S by mission, median s:", [round(st.median(s["sim"] for s in m["sweep"]), 3) for m in missions])
    print("S, s, median / 90% / longest:", quantiles([s["sim"] for s in sweeps]), "over", len(sweeps), "sweeps")
    print("  frames:", quantiles([s["frames"] for s in sweeps]), " scans:", quantiles([s["scans"] for s in sweeps]),
          " ms in decisions:", quantiles([s["work"] for s in sweeps]))
    for low, high in ((41, 99), (31, 40), (21, 30), (0, 20)):
        part = [s["sim"] for s in sweeps if low <= s["visited"] <= high]
        if part:
            print(f"  {low}-{high} soldiers: S {quantiles(part)} over {len(part)}")
    for role, label in (("f", "followers"), ("l", "leaders")):
        men = [m for m in rows("man") if m["role"] == role]
        gaps = [g for m in men for g in m["gaps"]]
        print(f"{label}: gap between visits {quantiles(gaps)} over {len(gaps)}")
    men = rows("man")
    alive = sum(m["sampled"] for m in men) / 60
    held = sum(m["hold"] for m in men) / 60
    late = sum(m["late"] for m in men) / 60
    print(f"soldier minutes {alive:.0f}, in a hold {held:.1f}, in a hold already due {late:.2f}"
          f" = {late * 60 / alive:.2f} s a soldier minute, {100 * late / max(held, 1e-9):.1f}% of hold time")
    for m in missions:
        a, h, d = (sum(x[k] for x in m["man"]) for k in ("sampled", "hold", "late"))
        print(f"    mission: {60 * d / a:.2f} s a soldier minute, {100 * d / max(h, 1e-9):.1f}% of hold time")
    led = [m["lateLed"] for m in men]
    print(f"  of it while leading {sum(led) / 60:.2f} min; waiting for cover not begun {sum(m['waiting'] for m in men) / 60:.2f} min;"
          f" due and lapsed unseen {sum(m['lapsed'] for m in men):.0f}")
    kept = collections.Counter()
    for m in men:
        kept.update(m["kept"])
    paced = late * 60 - sum(kept.values())
    print(f"  split: not asked yet {paced / alive:.2f} s a soldier minute, asked and kept {sum(kept.values()) / alive:.2f}:",
          {k: round(v / alive, 2) for k, v in kept.most_common()})
    for role in "fl":
        minutes = [(m["late"] - sum(m["kept"].values())) * 60 / m["sampled"] for m in men if m["role"] == role and m["sampled"] > 20 and m["hold"] > 0]
        print(f"  not asked yet, s a soldier minute, {'followers' if role == 'f' else 'leaders'} who held:", quantiles(minutes, (0.25, 0.5, 0.75, 0.9, 1.0)), "over", len(minutes))
    per = [60 * m["late"] / m["sampled"] for m in men if m["sampled"] > 20 and m["hold"] > 0]
    print("  late seconds a soldier minute, soldiers who held:", quantiles(per, (0.25, 0.5, 0.75, 0.9, 1.0)), "over", len(per))
    first = [r for r in rows("reassess") if r["first"] == 1]
    answers = collections.Counter(r["answer"] for r in first)
    pace = sum(r["answer"] == "resume:late" and not r["task"] for r in first)
    print(f"first reassessments {len(first)}: {dict(answers)}; late by pace {pace}, late behind a task"
          f" {answers['resume:late'] - pace}; after the cap {quantiles([r['after'] for r in first if not r['task']])}")
    for role in "fl":
        released = [r for r in rows("release") if r["role"] == role]
        table = collections.defaultdict(list)
        for r in released:
            table[r["why"] + ("+ext" if r["ext"] else ""), int(r["sweep"])].append((r["late"], r["pace"]))
        print(f"releases, {'followers' if role == 'f' else 'leaders'}: {len(released)}")
        for (why, sweep), values in sorted(table.items(), key=lambda x: -len(x[1])):
            print(f"  {len(values):4} {why:28} {'sweep' if sweep else 'event'}  pace {quantiles([p for _, p in values])}"
                  f"  kept {quantiles([v - p for v, p in values])}  kept over 3 s {sum(v - p > 3 for v, p in values)}")
    looks = [r for r in rows("review") if r["sweep"]]
    print("reviews by the sweep:", len(looks), " late:", quantiles([r["late"] for r in looks]), " mean",
          round(st.mean([r["late"] for r in looks]), 2) if looks else "-",
          " spacing in one hold:", quantiles([r["gap"] for r in looks if r["gap"] >= 0], (0.1, 0.5, 0.9, 1.0)),
          f"over {sum(r['gap'] >= 0 for r in looks)}, over 5 s {sum(r['gap'] > 5 for r in looks)}")
    # A squad with nobody left has no leader to name.
    dead = [r for r in rows("leader") if r["alive"]]
    print(f"squads under a dead leader {len(dead)}, seconds until another was named {quantiles([r['seconds'] for r in dead if not r['open']])},"
          f" still dead at the end {[r['seconds'] for r in dead if r['open']]}")
    does = collections.Counter()
    for man in rows("orphan"):
        does.update(man)
    total = sum(does.values())
    print(f"  men under them {len(rows('orphan'))}, {total:.0f} s in all, seconds each {quantiles([sum(m.values()) for m in rows('orphan')])}:",
          {k: f"{100 * v / total:.0f}%" for k, v in does.most_common()} if total else "")
    print("  their cover log:", dict(collections.Counter(rows("orphanlog")).most_common(14)))
    acts = rows("act")
    print("actions from the sweep:", dict(collections.Counter(a["what"] for a in acts)), f"= {len(acts) / alive:.2f} a soldier minute")
    print("shadow check, ms a mission:", [m["shadow"] for m in missions])
