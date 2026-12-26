"""Rebuild the descriptive tables and individual ledgers from validated missions."""
import argparse
from collections import Counter
from pathlib import Path
from statistics import quantiles

from read import panel, state, opportunities, ARMS


def frac(n, d):
    return f"{100 * n / d:.1f}%" if d else "–"


def num(x):
    return "–" if x is None else f"{x:.1f}"


def stats(values):
    values = list(values)
    if len(values) < 2:
        return num(values[0] if values else None)
    return " / ".join(map(num, quantiles(values, n=4, method="inclusive")))


def table(head, rows):
    print("| " + " | ".join(head.split(";")) + " |")
    print("|" + " --- |" * len(head.split(";")))
    for row in rows:
        print("| " + " | ".join(map(str, row)) + " |")
    print()


def posture(men):
    p = Counter(m.pose for m in men)
    return [p[k] for k in ("PRONE", "CROUCH", "STAND")]


def clean(f):
    enemies = [r for r in f.data["shot"] if r[1] >= 8]
    defenders = [r for r in f.data["shot"] if r[1] < 8]
    first = f.data["withdraw"][0][0]
    before = [sum(x[0] < first for x in team) for team in (defenders, enemies)]
    quiet = [sum(f.lull <= x[0] < f.after for x in team) for team in (defenders, enemies)]
    ages = [f.seconds[s][2] for s in (0, f.n - 1)]
    newer = f.latest(f.after, f.recent if f.recent is not None else -1)
    return [f.name, " / ".join(map(str, before)), len(f.snapshot), f.seconds[f.n - 1][-2], f.n - len(f.near),
            " / ".join(map(str, quiet)), f.looking, f.possible, num(ages[0] if ages[0] >= 0 else None),
            num(f.recent), num(newer if newer >= 0 else None)]


def census(fights, last=False):
    rows = []
    for arm in ARMS:
        records = [(f, m) for f in fights if f.arm == arm and not (last and f.march) for m in f.samples.values()
                   if not last or m.sec == 299]
        if not records:
            continue
        men = [m for _, m in records]
        where = Counter(state(m) for m in men)
        origins = Counter((m.epoch >= 0, f.holds[m.hold].origin) for f, m in records if m.hold)
        rows.append([arm, len(men), sum(m.behaviour == "COMBAT" for m in men), where["hold"],
                     frac(where["hold"], len(men)), *(origins[halt, k] for halt in (True, False) for k in ("trip", "here")),
                     where["task"], where["moving"], where["idle"]])
    table("Variable;Alive;COMBAT;Hold;Share;Halt trip;Halt here;Other trip;Other here;Task outside;Moving;Idle", rows)


def whereabouts(fights, last=False):
    rows = []
    for arm in ARMS:
        records = [(f, m) for f in fights if f.arm == arm for m in f.samples.values()
                   if m.hold and (not last or m.sec == 299)]
        for spot in (True, False):
            group = [(f, m) for f, m in records if m.spot == spot]
            men = [m for _, m in group]
            rows.append([arm, "yes" if spot else "no", len(group), *posture(men), sum(m.screen for m in men),
                         sum(m.command == "ATTACK" for m in men), sum(m.retained == "squad stopped" for m in men),
                         sum(m.at >= f.holds[m.hold].deadline(m.at) for f, m in group)])
    table("Variable;At spot;Held;Prone;Kneeling;Standing;Screen;ATTACK;Squad stopped;Past cap", rows)


def by_site(fights):
    rows = []
    for f in fights:
        men = list(f.samples.values())
        held = [m for m in men if m.hold]
        idle = [m for m in men if state(m) == "idle"]
        rows.append([f.name, len(men), len(held), frac(len(held), len(men)),
                     sum(m.spot for m in held), frac(sum(m.spot for m in held), len(men)),
                     sum(m.epoch >= 0 and m.spot for m in held),
                     sum(m.screen for m in idle), sum(not m.screen for m in idle)])
    table("Fight;Alive;Held;Share;At spot;Share;Halt at spot;Idle screened;Idle open", rows)


def idle(fights, last=False):
    rows = []
    for arm in ARMS:
        men = [m for f in fights if f.arm == arm and not (last and f.march) for m in f.samples.values()
               if state(m) == "idle" and (not last or m.sec == 299)]
        for protected in (True, False):
            sub = [m for m in men if m.screen == protected]
            rows.append([arm, "screen" if protected else "open", len(sub), *posture(sub),
                         sum(m.basis == "estimate" for m in sub), sum(m.basis == "last" for m in sub),
                         sum(m.basis == "column" for m in sub), sum(m.command == "ATTACK" for m in sub)])
    table("Variable;Idle;Count;Prone;Kneeling;Standing;Estimate;Last sight;Start only;ATTACK", rows)


def poses(fights):
    rows = []
    for minute in range(5):
        for arm in ARMS:
            held = [m for f in fights if f.arm == arm for m in f.samples.values() if m.sec//60 == minute and m.hold]
            kneel = [m for m in held if m.pose == "CROUCH"]
            rows.append([minute + 1, arm, len(held), *posture(held), sum(m.eye for m in kneel),
                         sum(m.eye and not m.prone for m in kneel), sum(m.view for m in kneel),
                         sum(m.spot for m in held)])
    table("Minute;Variable;Held;Prone;Kneeling;Standing;Knee clear;Only knee clear;Full view;At spot", rows)


def wall(fights):
    rows = []
    for arm in ARMS:
        group = [m for f in fights if f.arm == arm for m in f.samples.values()
                 if m.hold and m.epoch >= 0 and f.quiet_stop(m)]
        for label, lo, hi in (("Low", False, True), ("High", False, False), ("Prone clear", True, None)):
            men = [m for m in group if m.prone == lo and (hi is None or m.eye == hi)]
            rows.append([arm, label, len(men), *posture(men), sum(m.screen for m in men),
                         sum(m.basis == "held" for m in men), sum(m.pose == "CROUCH" and m.view for m in men)])
    table("Variable;Screen;Quiet Halt;Prone;Kneeling;Standing;Hard;Held point;Kneel sees point", rows)


def estimate_rows(fights):
    rows = []
    for arm in ARMS:
        tk = [f.tk[m.sec, m.uid, m.foe] for f in fights if f.arm == arm for m in f.samples.values()
              if m.hold and m.foe >= 0]
        for lo, hi in [(-1, 0), (0, 30), (30, 60), (60, 120), (120, 180), (180, 240), (240, 300), (300, 1e9)]:
            sub = [k for k in tk if k.alive and lo <= k.since < hi]
            if not sub:
                continue
            valid = [k for k in sub if k.place]
            rows.append([arm, "unknown" if lo < 0 else f"{lo}+" if hi == 1e9 else f"{lo}–{hi}", len(sub), len(valid),
                         sum(k.ok for k in sub), sum(k.age < 0 for k in valid),
                         stats(k.age for k in valid if k.age >= 0), stats(k.error for k in valid),
                         stats(k.drift for k in valid if k.drift >= 0), stats(k.miss for k in valid)])
    table("Variable;Sight age;Live;Place;Accepted;Undated;Knowledge age;Error m;Drift m;Actual miss m", rows)


def track(fights):
    rows = []
    for arm in ARMS:
        pairs = [row for f in fights if f.arm == arm and not f.march for row in f.cohort()]
        for s in (0, 59, 119, 179, 239, 299):
            ks = [row[s] for row in pairs]
            rows.append([arm, s + 1, len(ks), sum(k.known for k in ks), sum(k.place for k in ks), sum(k.ok for k in ks),
                         stats(k.since for k in ks), stats(k.drift for k in ks if k.drift >= 0),
                         stats(k.miss for k in ks if k.place)])
    table("Variable;Second;Pairs;Known;Place;Accepted;Time since sight;Drift m;Actual miss m", rows)


def losses(fights):
    rows = []
    for f in fights:
        group = list(f.follow(False))
        if not group:
            continue
        failed = []
        for row in group:
            j = next((i for i, k in enumerate(row) if k is None or not k.ok), None)
            if j is not None:
                failed.append((j, row[j - 1]))
        ages = [k.age for j, k in failed if k.age >= 0]
        rows.append([f.name, len(group), len(failed), ", ".join(map(str, sorted({k.foe for j, k in failed}))) or "–",
                     ", ".join(map(str, sorted({j for j, k in failed}))) or "–",
                     len(failed) - len(ages), num(min(ages, default=None)), num(max(ages, default=None))])
    table("Fight;Pairs;Lost;Enemy;First missing second;No date;Min age;Max age", rows)


def opportunities_at_cover(fights):
    rows = []
    for label in ("All", "At spot", "Quiet STOP", "Newer dates"):
        counts = Counter()
        for f in fights:
            if f.arm != "on":
                continue
            for m in f.samples.values():
                if not m.hold or (label in ("At spot", "Quiet STOP") and not m.spot):
                    continue
                if label == "Quiet STOP" and not f.quiet_stop(m):
                    continue
                if label == "Newer dates":
                    m = m._replace(age=f.latest(m.at, m.age))
                result = opportunities(m, f.angles[m.sec, m.hold])
                counts["all"] += 1
                if result["window"]:
                    counts.update(result)
        rows.append([label, counts["all"], counts["window"], frac(counts["window"], counts["all"]),
                     counts["both"], counts["rise"], counts["lane"], counts["angle"], counts["man"], counts["newNamed"]])
    table("Holds;Seconds;Window;Share;With memory;Rise;Lane;Either;Any man;New named", rows)


def caps(fights):
    rows = []
    for arm in ARMS:
        for kind in ("halt", "other"):
            lives = [(f, h) for f in fights if f.arm == arm for h in f.quiet_holds()
                     if (h.kind == "halt") == (kind == "halt")]
            due = [(f, h, t, result) for f, h in lives for t, _, result in h.due() if f.lull <= t < f.after]
            end = Counter("censored" if h.end >= f.after else h.reason for f, h in lives)
            rows.append([arm, kind, len(lives), sum(h.begin >= f.lull for f, h in lives),
                         sum(h.deadline(f.lull) < f.lull for f, h in lives), len({(f, h.hid) for f, h, _, _ in due}),
                         len(due), len({(f, h.hid) for f, h, _, k in due if k == "renewed"}),
                         sum(k == "renewed" for * _, k in due), end["censored"]])
    table("Variable;Kind;Lives;New;Already due;Reach cap;Deadlines;Renewing lives;Renewals;At end", rows)


def lifecycle(fights):
    rows = []
    for f in fights:
        for h in f.quiet_holds():
            at = lambda t: num(t - f.lull)
            fail = [at(t) + " " + result for t, _, result in h.due() if result != "renewed"]
            who = str(h.uid) + ("*" if h.leader else "")
            trigger = h.trigger + (" (Halt)" if h.epoch >= 0 and h.trigger != "halt" else "")
            why = h.reason
            if why == "superseded":
                replacement = next((r[3] for r in f.data["owner"] if r[1] == h.uid and r[2] == "moving"
                                    and abs(r[0] - h.end) < .15), None)
                if replacement:
                    why += " by " + replacement
            rows.append([f.name, who, h.hid, trigger + " " + h.origin, at(h.begin), at(h.first_cap),
                         ", ".join(map(at, h.renewals)) or "–", ", ".join(fail) or "–", at(h.end), why])
    table("Fight;Man;Hold;Origin;Began;First cap;Renewed;Due without renewal;End;Reason", rows)


def return_rows(fights):
    rows = []
    for f in fights:
        if f.march:
            continue
        line, tall, see, shot = f.return_times()
        rel = lambda t, origin: num(t - origin if t is not None and origin is not None else None)
        hits = f.hits(line)
        rows.append([f.name, rel(tall, f.after), rel(line, f.after), rel(see, line), rel(shot, line),
                     sum(t >= f.after and i < 8 for t, i in f.data["shot"]),
                     sum(t >= f.after and i >= 8 for t, i in f.data["shot"]), len(hits)])
    table("Fight;Stand;Line;Sight lag;Shot lag;Post shots;Column shots;Hits", rows)


def hits(fights):
    rows = []
    for arm in ARMS:
        records = [r for f in fights if f.arm == arm and not f.march for r in f.hits(f.return_times()[0])]
        for held in (True, False):
            counts = Counter(r[2] for r in records if r[3] == held)
            rows.append([arm, "yes" if held else "no", sum(counts.values()),
                         *(counts[k] for k in ("PRONE", "CROUCH", "STAND"))])
    table("Variable;Held;Hits;Prone;Kneeling;Standing", rows)


def orders(fights):
    rows = []
    for f in fights:
        if not f.march:
            continue
        for m, release, moving, gone, ten in f.late():
            rows.append([f.name, str(m.uid) + ("*" if m.leader else ""), m.command or "none", m.hold or "–",
                         num(release), num(moving), num(gone), ten[2] if ten and ten[2] else "–",
                         ten[5] or ten[4] or ten[3] if ten else "–"])
    table("Fight;Man;Command;Hold;End;Moving;2 m;Held at 10;State at 10", rows)


def memory(fights):
    rows = []
    names = ("looking", "window", "stored", "known", "both", "spot", "centre", "rise", "lane", "angle", "man", "named", "newNamed")
    for f in fights:
        if f.arm != "on":
            continue
        counts = Counter()
        for m in f.samples.values():
            if m.hold:
                result = opportunities(m, f.angles[m.sec, m.hold])
                counts["all"] += 1
                counts.update({k:v for k, v in result.items() if k in names[:5] or result["both"]})
        rows.append([f.name, counts["all"], *(counts[n] for n in names)])
    rows.append(["All", *map(sum, zip(*(r[1:] for r in rows)))])
    table("Fight;Held;Seeing;Window;Store;Known;Both;At spot;Centre;Rise;Lane;Either;Any man;Named;New named", rows)


def memories(fights):
    men = [(f, m) for f in fights if f.arm == "on" for m in f.samples.values() if m.hold]
    rows = []
    for label, lo, hi in [("Undated", -1, 0), ("Under 30", 0, 30), ("30–60", 30, 60), ("60–120", 60, 120),
                        ("120–180", 120, 180), ("180+", 180, float("inf"))]:
        sub = [m for f, m in men if lo <= m.age < hi]
        n = Counter(m.memory[1] for m in sub)
        rows.append([label, len(sub), sum(m.looking for m in sub), sum(m.spot for m in sub),
                     *(n[i] for i in range(9))])
    table("Youngest s;Held;Seeing;At spot;0;1;2;3;4;5;6;7;8", rows)

    rows = []
    for label, lo, hi in [("30–60", 30, 60), ("60–120", 60, 120), ("120–180", 120, 180), ("All", 30, 180)]:
        angles = [a for f, m in men if 30 <= m.age < 180 and not m.looking for a in f.angles[m.sec, m.hold]
                  if lo <= a.age < hi]
        live = [a for a in angles if a.alive]
        rows.append([label, len(angles), len(angles) - len(live), sum(a.within for a in live),
                     sum(a.same for a in live), sum(a.within and a.same for a in live),
                     sum(not a.within and not a.same for a in live), stats(a.miss for a in live),
                     sum(a.visible for a in live), sum(a.viaRise == 2 for a in live), sum(a.viaLane == 2 for a in live)])
    table("Memory s;Memories;Dead;Within;Same;Both;Gone;Miss m;Already open;Seen by rise;Seen by lane", rows)


def contrasts(fights):
    rows = []
    for label in ("All", "Returns", "No new sight"):
        for arm in ARMS:
            group = [f for f in fights if f.arm == arm and (label == "All" or
                     (not f.march and (label == "Returns" or (f.recent is not None and f.recent >= 300))))]
            men = [m for f in group for m in f.samples.values()]
            rows.append([label, arm, len(group), len(men), sum(bool(m.hold) for m in men), sum(m.spot for m in men),
                         sum(m.screen for m in men), sum(m.screen and m.spot for m in men),
                         sum(m.screen and m.pose == "PRONE" and state(m) == "idle" for m in men),
                         sum(m.screen and m.pose == "PRONE" and not m.task and m.speed < .5 and not m.spot for m in men)])
    table("Scenes;Variable;Fights;Alive;Held;At spot;Screen;Both;Idle prone screened;Include departed", rows)


def exposure(fights):
    rows = []
    for f in fights:
        if f.march:
            continue
        line = f.return_times()[0]
        if line is None:
            rows.append([f.name, len(f.hits(f.after)), "–", "–", "–", "–"])
            continue
        events = f.hits(line)
        rows.append([f.name, len(f.hits(f.after)), len(events), len({tuple(r[:2]) for r in events}),
                     len({r[1] for r in events}), sum(i < 8 and line <= t < line + 30 for t, i in f.data["death"])])
    table("Fight;Hits after return;Hits after line;Distinct soldier and time;Men hit;Dead", rows)


def main(fs):
    table("Fight;Initial shots;Men;Foes;No pass;Quiet shots;Seeing;LOS;Age in;Age out;Newer", map(clean, fs))
    census(fs)
    by_site(fs)
    whereabouts(fs)
    idle(fs)
    census(fs, True)
    whereabouts(fs, True)
    idle(fs, True)
    poses(fs)
    wall(fs)
    caps(fs)
    estimate_rows(fs)
    track(fs)
    return_rows(fs)
    hits(fs)
    orders(fs)
    memory(fs)
    opportunities_at_cover(fs)
    memories(fs)
    lifecycle(fs)
    losses(fs)
    contrasts(fs)
    exposure(fs)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    parser.add_argument("--partial", action="store_true")
    args = parser.parse_args()
    main(panel(args.root, args.partial))
