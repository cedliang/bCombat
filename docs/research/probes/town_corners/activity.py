"""Additional splits on the original open and moving populations. Invoked by read.py."""
from collections import Counter, defaultdict
from dataclasses import dataclass, field
import hashlib
import json
from statistics import median, quantiles

from read import key, records, require


def selected(town, slot, sec, uid):
    """One chance in twelve for each open second, chosen before inspecting the ground."""
    seed = f"{town}/{slot}/{sec}/{uid}".encode()
    return int.from_bytes(hashlib.sha256(seed).digest()[:8], "big") % 12 == 0


def sample(fights):
    for f in fights:
        require(f.meta.get("activity"), "the activity observer is required for the ground sample")
        for (sec, uid), row in f.activity.items():
            if f.samples[sec, uid][5] or not selected(f.meta["town"], f.meta["slot"], sec, uid):
                continue
            if row[-1]:
                yield (f.meta["town"], f.meta["slot"], sec, uid), row


def ground(fights, directory):
    expected = {ident: key(row) for ident, row in sample(fights)}
    answers = {}
    for path in directory.glob("*.rpt"):
        lines = path.read_text(errors="replace").splitlines()
        meta = json.loads(lines[0])
        require(meta["ok"] and meta["mod"] == fights[0].meta["mod"], "bad ground replay")
        for tag, slot, sec, uid, fingerprint, distance, first, cross, repeat in records(lines):
            ident = (meta["town"], slot, sec, uid)
            require(tag == "near" and ident not in answers and expected.get(ident) == fingerprint, "bad sample key")
            require(all(0 < d <= 20 or d == 99 for d in (distance, first, cross)) and first <= min(distance, cross)
                    and repeat in (2, 5, 10, 20, 99), "bad ground distance")
            answers[ident] = distance, first, cross, repeat
    require(answers.keys() == expected.keys(), "incomplete ground replay")
    return answers


def movement(row):
    """Visible command alone can mask a cover trip. Prefer the trip, keep ATTACK separately."""
    waypoint = row[5]
    command, attack, formation, travel, hop, plan = row[12:18]
    if travel:
        return "cover hop" if hop else "other cover travel"
    if attack:
        return "attack"
    if formation:
        return "formation"
    if waypoint and command == "MOVE" and plan in ("LEADER PLANNED", "LEADER DIRECT"):
        return "waypoint"
    return "other"


def decision(note, elapsed, latest):
    """Last note in this episode, or a more recent voluntary move admitted outside the note."""
    if note and not 0 <= note[0] < elapsed:
        note = []
    if latest and latest[0] < elapsed and (not note or latest[0] < note[0] - 0.01):
        return "cover", "voluntary " + latest[1], latest[0], latest[1], "issued"
    if not note:
        return ("none", "none", None, "none", "none")
    age, trigger, winner, search, outcome, admission, applied, compared, offered = note
    if not compared:
        # Early exits can return a continuation. No alternatives were scored.
        return "early exit", search, age, trigger, outcome or "refused"
    if search == "ready":
        search = "spot offered" if offered else "no spot"
    if admission.startswith("fallback ") and applied:
        winner = "cover" if applied == "move" else applied
    return winner, search, age, trigger, admission or outcome or "withdrawn"


def age_bin(age):
    if age is None:
        return "none"
    for limit in (5, 15, 30):
        if age <= limit:
            return {5: "0–5 s", 15: "5–15 s", 30: "15–30 s"}[limit]
    return ">30 s"


def distance_bin(distance):
    for radius in (2, 5, 10, 20):
        if distance <= radius:
            return {2: "≤2 m", 5: "2–5 m", 10: "5–10 m", 20: "10–20 m"}[radius]
    return ">20 m"


def open_row(row):
    return row and (row[3] or row[4]) and not row[5] and not row[7] and row[6] in (0, -1)


def stretches(samples):
    """Consecutive observed seconds for one soldier in one fight, inclusive."""
    for uid in range(48):
        start = None
        for sec in range(151):
            if open_row(samples.get((sec, uid))):
                if start is None:
                    start = sec
            elif start is not None:
                yield uid, start, sec - 1
                start = None


def ending(f, uid, last, impacts, holds):
    hits = impacts[uid, last]
    if "death" in hits:
        return "dies"
    if "hit" in hits:
        return "hit"
    if any(after == last for _, after in holds[uid]):
        return "hold"
    if last == 149:
        return "fight ends"
    row = f.samples.get((last + 1, uid))
    if not row:
        return "leaves roster"
    if row[7]:
        return "hold"
    if not (row[3] or row[4]):
        return "contact lapses"
    if not row[5]:
        return "close screen"
    kind = movement(f.activity[last + 1, uid])
    if kind in ("cover hop", "other cover travel"):
        return "moves to cover"
    if kind in ("formation", "waypoint"):
        return "moves with squad"
    return "moves on attack" if kind == "attack" else "moves otherwise"


@dataclass
class Count:
    open: dict = field(default_factory=lambda: defaultdict(Counter))
    moving: dict = field(default_factory=lambda: defaultdict(Counter))
    lengths: list = field(default_factory=list)
    ends: Counter = field(default_factory=Counter)
    weighted: Counter = field(default_factory=Counter)
    nearby: Counter = field(default_factory=Counter)
    nearby_idle: Counter = field(default_factory=Counter)
    nearby_cross: Counter = field(default_factory=Counter)
    holds_by_move: Counter = field(default_factory=Counter)
    nearby_persistent: Counter = field(default_factory=Counter)
    checks: Counter = field(default_factory=Counter)


def still(c, row, elapsed, latest):
    (_, sec, uid, attacker, leader, wp, moving, size, pose, fired, level, task, cmd, attack,
     formation, travel, hop, plan, note, screen) = row
    winner, search, age, trigger, admission = decision(note, elapsed, latest)
    near, body, both = screen[1:4] if screen else (None, None, None)
    result = {
        "Side": "attacking" if attacker else "defending",
        "Role": "leader" if leader else "follower",
        "Squad": ("moving" if 4 * moving >= size else "halted") if wp else "no waypoint",
        "Waypoint": wp or "none",
        "Stance": pose,
        "Fired": "yes" if fired else "no",
        "Suppression": "zero" if level == 0 else "1–25" if level <= 25 else ">25",
        "Task": task.removeprefix("bcombat_fnc_task_") or "none",
        "Command": cmd or "empty",
        "Attack": "yes" if attack else "no",
        "Last decision": winner,
        "Trigger": trigger,
        "Age": age_bin(age),
        "Search or exit": search,
        "Early exit reason": search if winner == "early exit" else "no early exit",
        "Admission or return": admission,
        "Forward screen": distance_bin(screen[0]) if screen else "unknown",
        "Low ray at 4 m": near or ("open" if screen else "unknown"),
        "Stance at 2 m": body or ("open" if screen else "unknown"),
        "Stance at 4 m": both or ("open" if screen else "unknown"),
    }
    for label, value in result.items():
        c.open[label][value] += 1
    if pose == "PRONE" and both:
        c.checks["prone " + both] += 1
        if not near:
            c.checks["prone only at stance height at 4 m " + both] += 1
    if pose == "PRONE" and body:
        c.checks["prone 2 m " + body] += 1
    if pose == "PRONE":
        c.checks["prone"] += 1
    if wp and 2 * moving >= size:
        c.checks["waypoint with at least half moving"] += 1
    if search == "running" and not travel:
        c.checks["running note but no current cover trip"] += 1
    if not task and not fired and attack:
        c.checks["no fire or task under attack order"] += 1
    if level == 0 and not task and not fired and winner == "none":
        c.checks["zero pressure, no shot, task or note"] += 1
        if attack:
            c.checks["same with attack order"] += 1
    if not fired and not task:
        c.checks["no shot or task"] += 1
        if winner == "none":
            c.checks["no shot, task or note"] += 1
    return not task and not fired and winner == "none"


def count(fights, answers=None):
    c = Count()
    for f in fights:
        holds, impacts, volunteered = defaultdict(list), defaultdict(set), defaultdict(list)
        for ident, event in f.events.items():
            if event["kind"] == "hold" and event["at"] <= f.done[-1] + 150:
                holds[event["who"]].append((event["at"], f.hold_after[ident]))
        for _, who, at, kind, after in f.impacts:
            if at <= f.done[-1] + 150:
                impacts[who, after].add(kind)
        for who, at, trigger in f.voluntary:
            volunteered[who].append((at, trigger))
        if f.meta.get("activity"):
            for uid in range(48):
                boundary = f.done[-1]
                consecutive = 0
                for sec in range(150):
                    at = f.times[sec, uid // 8]
                    row = f.samples.get((sec, uid))
                    consecutive = consecutive + 1 if open_row(row) else 0
                    if not row or not (row[3] or row[4]):
                        boundary = at
                        continue
                    if (sec, uid) not in f.activity:
                        continue
                    detail = f.activity[sec, uid]
                    if row[5]:
                        kind = movement(detail)
                        c.moving["Movement"][kind] += 1
                        next_hold = any(after >= sec and round(t - at, 3) <= 5 for t, after in holds[uid])
                        status = "hold in 5 s" if next_hold else "end censored" if at + 5 > f.done[-1] + 150 else "no"
                        c.moving["Next hold"][status] += 1
                        c.holds_by_move[kind] += next_hold
                        c.checks["moving attack"] += detail[13]
                        c.checks["attack and cover"] += detail[13] and detail[15]
                        continue
                    latest = min(((at - t, kind) for t, kind in volunteered[uid] if t <= at), default=None)
                    quiet = still(c, detail, at - boundary, latest)
                    # A possible trigger evaluated from past observations only.
                    persistent = consecutive >= 6 and not detail[9] and detail[10] <= 25 and not detail[11]
                    if persistent:
                        c.checks["after five open ticks, no task or shot, suppression at most 25"] += 1
                        c.checks["of these, no decision"] += quiet
                        c.checks["of these, ATTACK"] += detail[13]
                    town, slot = f.meta["town"], f.meta["slot"]
                    if answers is not None and selected(town, slot, sec, uid):
                        response = answers.get((town, slot, sec, uid))
                        bucket = "unknown"
                        if response:
                            distance, first, cross, repeat = response
                            c.checks["rechecked"] += 1
                            if repeat != detail[-1][0]:
                                c.checks["replay disagreement"] += 1
                                bucket = "disagreement"
                            else:
                                bucket = distance_bin(distance)
                                c.nearby_cross[distance_bin(cross)] += 1
                                c.checks["screen within 5 before body check"] += first <= 5
                        c.nearby[bucket] += 1
                        if quiet:
                            c.nearby_idle[bucket] += 1
                        if persistent:
                            c.nearby_persistent[bucket] += 1
        for uid, start, last in stretches(f.samples):
            length = last - start + 1
            c.lengths.append(length)
            if f.meta.get("activity"):
                reason = ending(f, uid, last, impacts, holds)
                c.ends[reason] += 1
                c.weighted[reason] += length
    n = sum(f.counts["Still, open"] for f in fights)
    require(sum(c.lengths) == n, "lost open seconds")
    if c.open:
        require(c.ends.total() == len(c.lengths) and c.weighted.total() == n, "wrong endings")
        require(all(values.total() == n for values in c.open.values()), "lost split")
        require(all(values.total() == sum(f.counts["Moving"] for f in fights) for values in c.moving.values()), "lost movement")
    return c


def describe(values):
    n = values.total()
    if not n:
        return "none"
    return ", ".join(f"{key} {v} ({100*v/n:.1f}%)" for key, v in values.most_common())


def duration(c):
    n = sum(c.lengths)
    q3 = quantiles(c.lengths, method="inclusive")[2] if len(c.lengths) > 1 else c.lengths[0]
    return [len(c.lengths), median(c.lengths), q3,
            *[sum(t for t in c.lengths if t > limit) / n for limit in (10, 30)]]


def report(groups, directory):
    fs = groups["All"]
    answers = ground(fs, directory) if directory else None
    require(len({f.meta.get("activity", False) for f in fs}) == 1, "mixed observation modes")
    for name, fights in groups.items():
        c = count(fights, answers)
        print(f"\n## {name}, {len(fights)} fight{'s' if len(fights) != 1 else ''}")
        print("Open", sum(c.lengths), "moving", sum(f.counts["Moving"] for f in fights))
        if c.lengths:
            print("Stretches, median, upper quartile, share above 10 / 30", duration(c))
        print("\n| Split | Count and share |\n| --- | --- |")
        for label, values in [*c.open.items(), *c.moving.items(), ("Ends", c.ends),
                              ("Ends by seconds", c.weighted), ("Nearby", c.nearby),
                              ("Nearby with cover_pos_clear", c.nearby_cross),
                              ("Nearby without shot, task or decision", c.nearby_idle),
                              ("Nearby after five ticks without a recent shot or task, suppression ≤25", c.nearby_persistent),
                              ("Movement among seconds followed by a hold", c.holds_by_move)]:
            if values:
                print(f"| {label} | {describe(values)} |")
        if c.checks:
            print("\nChecks and overlaps")
            for label, n in c.checks.items():
                print(f"- {label} {n}")
