#!/usr/bin/env python3
"""The run queue from the outside: see it, sum it up, and queue commands that do not queue themselves.

    python3 tools/arma_queue.py status                      who holds servers, who waits and for what
    python3 tools/arma_queue.py usage [--hours 24]          how much of the machine was used, and what runs waited for
    python3 tools/arma_queue.py limits [--servers N] ...    set a limit by hand for every session, or --clear it
    python3 tools/arma_queue.py run ... -- COMMAND

`status`, `usage` and `limits` take `--on HOST`, any SSH destination, for the queue of another machine.

`run_tests.py` and every probe that starts its servers through `run_tests.dispatch` queue themselves. They need no wrapper
and no estimate. Use `run` for the rest:

    run --servers 4 -- COMMAND    COMMAND starts up to four server processes by itself, or needs all four up together.
                                  The place is held until it ends. A Headless Client is a process too.
    run --alone -- COMMAND        Nothing else of ours runs meanwhile. For measuring the machine.
    run --quiet -- COMMAND        Others start only while the machine stays calm. For a run whose timing matters.
    run --background -- COMMAND   For work that can wait. It starts servers only while nobody else waits for room, leaves
                                  room for the next ordinary run, and lets others pass at every server.
    run -- COMMAND                From a checkout older than this queue: wait for a turn, then let its harness start servers
                                  by its own rule. Start it with a current checkout's arma_queue.py, from the old one.
    run --on HOST -- COMMAND      The servers COMMAND starts through the harness run on another machine, in its queue.

The rules are in harness_scheduler.py, the reasons in docs/plans/run_queue.md. Linux only, standard library only.
"""
from __future__ import annotations

import argparse
import json
import os
import signal
import subprocess
import sys
import threading
import time
from pathlib import Path
from statistics import median

HERE = Path(__file__).resolve().parent
if str(HERE) not in sys.path:
    sys.path.insert(0, str(HERE))
import harness_scheduler as sched  # noqa: E402

# The classes of the temporary queue this one replaced, for command lines written before. The number is what to hold for a
# command that has no harness to ask for itself.
OLD_WORDS = {"small": 2, "big": 8, "heavy": 8, "solo": 0}


# ----------------------------------------------------------------------------------------------------------------------
# run


def harness_text(folder) -> str | None:
    """The scheduler of the checkout around `folder`, or None without a harness."""
    try:
        return (Path(sched.checkout_of(folder)) / "tools/harness_scheduler.py").read_text(errors="replace")
    except OSError:
        return None


def harness_age(folder) -> str:
    """'current' if commands of the checkout around `folder` queue themselves, 'older' if not, 'none' without a harness."""
    text = harness_text(folder)
    return "none" if text is None else "current" if "QUEUES_ITSELF" in text else "older"


def cmd_run(args) -> int:
    command, age = args.command, harness_age(Path.cwd())
    if not command:
        raise RuntimeError("Say what to run: arma_queue.py run [options] -- COMMAND")
    if args.on:
        from remote_node import check_host
        check_host(args.on)
        try:
            knows = "BCOMBAT_ARMA_ON" in (Path(sched.checkout_of(Path.cwd())) / "tools/remote_node.py").read_text(errors="replace")
        except OSError:
            knows = False
        if not knows:
            raise RuntimeError("The harness of this checkout does not know --on and would start its servers on this machine. Merge a "
                               "current master into it")
    env = dict(os.environ)
    for key, value in (("SESSION", args.session), ("LABEL", args.label), ("QUIET", "1" if args.quiet else None),
                       ("BACKGROUND", "1" if args.background else None), ("ON", args.on)):
        if value:
            env[f"BCOMBAT_ARMA_{key}"] = value
    turn = not args.servers and not args.alone
    if turn and age != "none" and env.get("BCOMBAT_ARMA_BACKGROUND") == "1" and "BCOMBAT_ARMA_BACKGROUND" not in harness_text(Path.cwd()):
        # Refused, not only said: an ordinary run in its place takes the room of those it was meant to let pass, and nobody
        # may be there to read a warning. Nothing has started yet, so stopping costs nothing.
        raise RuntimeError("The harness of this checkout is older than background runs and would start its servers as an ordinary "
                           "run. Merge a current master into it, or say how many server processes to hold, --servers N: that place "
                           "is waited for in the background. Without --background it runs as an ordinary run")
    if turn and age == "current":
        sys.stdout.flush()
        os.execvpe(command[0], command, env)  # It queues itself.
    if turn and age == "none":
        raise RuntimeError("No harness here that could queue the command. Say how many server processes it starts: --servers N")
    if args.alone and age == "older":
        print("[queue] This checkout is older than the queue. Other old checkouts can still start servers beside it.",
              file=sys.stderr)
    session = args.session or os.environ.get("BCOMBAT_ARMA_SESSION") or sched.checkout_of(Path.cwd())
    gate = sched.Admission(session=session, label=args.label or " ".join(command))
    gate.quiet, gate.background = gate.quiet or args.quiet, gate.background or args.background
    what = "the machine to itself" if args.alone else "its turn" if turn else f"{args.servers} server processes"
    print(f"[queue] Waiting for {what}. See arma_queue.py status.", file=sys.stderr, flush=True)
    # A turn stands for the first server and its client. What the old harness adds is counted by the slots it takes.
    ticket, = gate.acquire([args.servers or (2 if turn else 1)], kind="command", turn=turn, alone=args.alone,
                           older=age == "older")
    if not turn:
        env["BCOMBAT_ARMA_HOLD"] = Path(ticket.name).name
    overdue = threading.Timer(gate.boot_limit(), gate.ready, [ticket])
    overdue.daemon = True
    overdue.start()
    code, before = None, {}
    try:
        # The command inherits the lock, so its place outlives this program should someone kill it.
        with subprocess.Popen(command, env=env, pass_fds=[ticket.fileno()]) as child:
            before = {n: signal.signal(n, lambda got, _frame: child.send_signal(got)) for n in (signal.SIGTERM, signal.SIGHUP)}
            before[signal.SIGINT] = signal.signal(signal.SIGINT, signal.SIG_IGN)  # The terminal has told the command too.
            code = child.wait()
    finally:
        for number, handler in before.items():
            signal.signal(number, handler)
        overdue.cancel()
        gate.release(ticket, code=code)
    return code if code >= 0 else 128 - code


# ----------------------------------------------------------------------------------------------------------------------
# status


def arma_processes(machine=None):
    """(how many, memory in GiB) of the Arma server processes this user can see, whoever started them."""
    count, memory = (machine or sched.Machine()).arma_processes()
    return count, memory / sched.GIB


def room_left(reading, tickets, limits, costs, now, kind=None, processes=1, world="VR"):
    """(how many more servers of a kind would start at once, what stops the next one)."""
    one, count = costs.cores(kind or "", processes), 0
    by_hand = None if limits.servers is None else limits.servers - sum(t.count for t in tickets if not t.placeholder)
    while True:
        verdict = sched.blocked((count + 1) * processes, one * (count + 1), costs.memory(world, kind), reading, tickets, limits, costs, now)
        if not verdict and by_hand is not None and (count + 1) * processes > by_hand:
            verdict = "servers", "that is as many as may be up"
        if verdict:
            return count, verdict
        count += 1


def side_by_side(reading, tickets, limits, costs, kind, processes, world):
    """(how many of a kind the machine would hold once they are up, with what is up now, and whether memory or CPUs end it)."""
    capacity = reading.capacity
    reserve = capacity.reserve if limits.reserve_gib is None else limits.reserve_gib * sched.GIB
    memory = max(0, capacity.available - reading.owed - reserve) / (costs.memory(world, kind) * processes)
    busy = max(reading.busy or 0, sum(t.usual() for t in tickets))
    mean = costs.mean_cores(kind, processes) or costs.cores(kind, processes)
    cpu = max(0.0, limits.cpu_share * capacity.cpus - busy) / max(mean, 0.01)
    return (int(memory), "memory") if memory <= cpu else (int(cpu), "CPUs")


def look(gate):
    """The queue at this moment, as plain data."""
    for attempt in range(2):
        with sched.exclusive(gate.lock):
            now, costs = gate.machine.now(), gate.costs()
            reading, tickets = gate.reading(now, costs), gate.tickets(tidy=False)
            waiting = gate.in_order(gate.waiting(now, tidy=False), tickets)
        if reading.busy is not None or attempt:
            break
        gate.machine.sleep(0.6)
    limits = sched.Limits.load(gate.records / "limits.json")
    in_force = limits.quiet() if any(t.about.get("quiet") for t in tickets) else limits
    room, stop = room_left(reading, tickets, in_force, costs, now)
    capacity, limit = reading.capacity, costs.boot_limit()

    def state(t):
        if t.alone or t.name.startswith("turn-"):
            return "alone" if t.alone else "turn"
        if not t.booting:
            return "up"
        return "booting" if now - t.since < limit else "overdue"

    kinds = [{"kind": kind, "processes": n, "world": world, "now": room_left(reading, tickets, in_force, costs, now, kind, n, world)[0],
              "side_by_side": side, "ends_at": why}
             for kind, n, world in costs.kinds()[:4]
             for side, why in [side_by_side(reading, tickets, in_force, costs, kind, n, world)]]
    held = [t for one in tickets if not one.placeholder for t in (one, *one.subs)]
    held_rows = [{"processes": t.count, "state": state(t), "seconds": now - t.about.get("since", t.since), "ticket": t.name,
                  "inside": t.name.startswith("sub-"), **{k: t.about.get(k) for k in ("session", "label", "run", "pid", "old", "quiet", "background")}}
                 for t in held]
    held_processes = sum(t["processes"] for t in held_rows if not t["inside"] and t["state"] != "alone")
    up, arma_gib = arma_processes(gate.machine)
    return {
        "machine": {"cpus": capacity.cpus, "busy": reading.busy, "pressure": reading.pressure, "total": capacity.total,
                    "available": capacity.available, "owed": reading.owed, "process": costs.memory(),
                    "reserve": capacity.reserve if limits.reserve_gib is None else int(limits.reserve_gib * sched.GIB)},
        "limits": {k: getattr(in_force, k) for k in ("cpu_share", "pressure", "servers", "reserve_gib")},
        "by_hand": sched.read_json(gate.records / "limits.json", {}),
        "room": {"servers": room, "stopped_by": stop[0], "detail": stop[1], "kinds": kinds},
        "arma": {"processes": up, "held": held_processes, "memory": round(arma_gib * sched.GIB)},
        "held": held_rows,
        "waiting": [{"processes": e.get("need"), "seconds": now - e.get("asked", now), "why": e.get("why"),
                     "detail": e.get("detail"), "first": bool(e.get("place")),
                     **{k: e.get(k) for k in ("session", "label", "run", "pid", "alone", "quiet", "background")}} for e in waiting],
    }


def span(seconds):
    seconds = int(seconds)
    return f"{seconds} s" if seconds < 100 else f"{seconds // 60} min" if seconds < 7200 else f"{seconds / 3600:.1f} h"


def name(session):
    return sched.short(Path(session or "unknown").name, 26)


def show(state, arma=None) -> str:
    machine, limits, out = state["machine"], state["limits"], []
    gib = lambda value: f"{value / sched.GIB:.1f}"
    busy = "unknown" if machine["busy"] is None else f"{machine['busy']:.1f} ({machine['busy'] / machine['cpus']:.0%})"
    pressure = "not reported by this kernel" if machine["pressure"] is None else f"{machine['pressure']:.0%}"
    out.append(f"Machine  {machine['cpus']} CPUs, {busy} in use, new servers up to {limits['cpu_share']:.0%}. "
               f"CPU pressure {pressure}, limit {limits['pressure']:.0%}.")
    out.append(f"         {gib(machine['available'])} of {gib(machine['total'])} GiB available, {gib(machine['reserve'])} kept back, "
               f"{gib(machine['process'])} for each new server process of an unknown kind.")
    if machine["owed"] >= sched.GIB / 10:
        out.append(f"         {gib(machine['owed'])} of the available will go back to running servers whose pages were moved to swap.")
    if state["by_hand"]:
        out.append(f"         Set by hand: {', '.join(f'{k} {v}' for k, v in state['by_hand'].items())}")
    room = state["room"]
    out.append(f"Room     for {room['servers'] or 'no'} more server processes. {room['servers'] + 1} would wait: {room['detail']}.")
    if any(k["now"] or k["side_by_side"] for k in room["kinds"]):
        out.append("         By kind, at once and side by side: " + ", ".join(
            f"{k['kind']}{' with client' if k['processes'] > 1 else ''} {k['now']} and {k['side_by_side']} ({k['ends_at']})" for k in room["kinds"]) + ".")
    rows = {}
    for t in state["held"]:
        key = (t["session"], t["run"] or t["pid"], t["label"], t["state"], t["inside"])
        row = rows.setdefault(key, {"count": 0, "tickets": 0, "seconds": 0, "old": t["old"], "quiet": t["quiet"],
                                    "background": t["background"]})
        row["count"], row["tickets"] = row["count"] + t["processes"], row["tickets"] + 1
        row["seconds"] = max(row["seconds"], t["seconds"])
    total = state["arma"]["held"]
    if arma is None:
        arma = state["arma"]["processes"], state["arma"]["memory"] / sched.GIB
    out.append(f"Held     {total} server processes. {arma[0]} Arma processes are up and take {arma[1]:.1f} GiB."
               + (" A warm pool or something outside the queue started the others." if arma[0] > total else ""))
    for (session, _, label, kind, inside), row in rows.items():
        marks = [kind, *(["quiet"] if row["quiet"] else []), *(["background"] if row["background"] else []), *(["older checkout"] if row["old"] else [])]
        count = "all" if kind == "alone" else row["count"]
        out.append(f"  {'  in it ' if inside else ''}{count!s:>3} {', '.join(marks):<8} {span(row['seconds']):>7}  {name(session):<26} "
                   f"{sched.short(label or '?', 80)}")
    out.append(f"Waiting  {len(state['waiting'])}")
    for place, e in enumerate(state["waiting"], 1):
        marks = [word for word in ("alone", "quiet", "background") if e[word]]
        out.append(f"  {place:>2}. {e['processes']} {'process' if e['processes'] == 1 else 'processes'}{', ' * bool(marks)}{', '.join(marks)}, "
                   f"{span(e['seconds'])}  {name(e['session'])}: {sched.short(e['label'] or '?', 80)}")
        out.append(f"      {e['why']}: {e['detail']}")
    return "\n".join(out)


def cmd_status(args) -> int:
    gate = sched.Admission(label="status")
    while True:
        state = look(gate)
        text = json.dumps(state, indent=1) if args.json else show(state)
        print(("\033[H\033[2J" if args.watch else "") + text, flush=True)
        if not args.watch:
            return 0
        time.sleep(2)


# ----------------------------------------------------------------------------------------------------------------------
# usage


def read_log(folder, since):
    out = []
    for path in (folder / "log.old.jsonl", folder / "log.jsonl"):
        try:
            lines = path.read_text().splitlines()
        except OSError:
            continue
        for line in lines:
            try:
                entry = json.loads(line)
            except ValueError:
                continue
            if isinstance(entry, dict) and entry.get("t", 0) >= since:
                out.append(entry)
    return out


def sum_up(entries, now, since, cpus, alive=()) -> dict:
    """What a stretch of the log says. `alive` names the tickets that still stand."""
    busy = all_ticks = 0
    last = None
    for total, idle in (e["ticks"] for e in entries if isinstance(e.get("ticks"), list) and len(e["ticks"]) == 2):
        if last and total > last[0]:  # A restart sets the counters back.
            all_ticks, busy = all_ticks + total - last[0], busy + (total - last[0]) - (idle - last[1])
        last = total, idle
    places, lost = [], 0
    ended = {e["ticket"]: e for e in entries if e["event"] == "end"}
    starts = [e for e in entries if e["event"] == "start"]
    for e in starts:
        for ticket, count in e.get("tickets", {}).items():
            if e.get("inside") or e.get("alone") or e.get("turn"):
                continue  # Counted by the place it is in, or not a number of servers.
            end = ended[ticket]["t"] if ticket in ended else now if ticket in alive else None
            lost += end is None
            if end is not None:
                places.append((e["t"], end, count, e.get("session", "")))
    steps, up, most, area, at = sorted([(a, n) for a, _, n, _ in places] + [(b, -n) for _, b, n, _ in places]), 0, 0, 0.0, None
    for t, n in steps:
        area += up * (t - at) if at is not None else 0
        up, at = up + n, t
        most = max(most, up)
    waits, by_reason, sessions = [e.get("waited", 0) for e in starts if not e.get("inside")], {}, {}
    servers = lambda e: 0 if e.get("kind") == "command" else len(e.get("tickets", ()))
    for e in starts:
        for why, seconds in e.get("waited_for", {}).items():
            by_reason[why] = by_reason.get(why, 0) + seconds
        row = sessions.setdefault(e.get("session", ""), {"runs": set(), "servers": 0, "hours": 0.0, "waits": []})
        row["runs"].add(e.get("run"))
        row["servers"] += servers(e)
        row["waits"] += [] if e.get("inside") else [e.get("waited", 0)]
    for a, b, n, session in places:
        sessions[session]["hours"] += (b - a) * n / 3600
    rates, slow = [e["rate"] for e in ended.values() if "rate" in e], {}
    for e in ended.values():
        if "rate" in e:
            row = slow.setdefault(e.get("kind", ""), [0, 0])
            row[0], row[1] = row[0] + (e["rate"] < 0.9), row[1] + 1
    first = min((e["t"] for e in entries), default=now)
    return {"from": first, "to": now, "covers": now - max(since, first), "busy": busy / all_ticks if all_ticks else None,
            "arma_share": sum(e.get("cpu_s", 0) for e in ended.values()) / max(1.0, (now - first) * cpus),
            "servers": sum(map(servers, starts)), "mean_up": area / max(1.0, now - first), "most_up": most,
            "lost": lost, "waits": sorted(waits), "waited_for": by_reason, "slow": sum(r < 0.9 for r in rates), "rated": len(rates),
            "slow_kinds": {k: row for k, row in slow.items() if row[0]},
            "sessions": {s: {**row, "runs": len(row["runs"]), "waited": median(row["waits"] or [0])} for s, row in sessions.items()}}


def cmd_usage(args) -> int:
    gate = sched.Admission(label="usage")
    now = gate.machine.now()
    with sched.exclusive(gate.lock):
        entries, alive = read_log(gate.records, now - args.hours * 3600), {t.name for t in gate.tickets(tidy=False)}
    if not entries:
        print("Nothing logged in that time.")
        return 0
    total = sum_up(entries, now, now - args.hours * 3600, sched.resources()[0], alive)
    if args.json:
        print(json.dumps(total, indent=1))
        return 0
    waits = total["waits"]
    print(f"Last {span(total['covers'])}, from the first entry in the log to now. Older checkouts leave no entries of their own.")
    print(f"CPU      {'unknown' if total['busy'] is None else format(total['busy'], '.0%')} busy on average, "
          f"{total['arma_share']:.0%} by the servers that have ended")
    print(f"Servers  {total['servers']} started, {total['mean_up']:.1f} processes up on average, {total['most_up']} at most"
          + (f", {total['lost']} ended without a word" if total["lost"] else ""))
    if total["rated"]:
        print(f"Rate     {total['slow']} of {total['rated']} ran a test below 90% of their frame rate"
              + (": " + ", ".join(f"{kind} {n} of {of}" for kind, (n, of) in sorted(total["slow_kinds"].items(), key=lambda kv: -kv[1][0]))
                 + ". A kind that is nearly always slow is too much for one server, whatever else runs" if total["slow"] else ""))
    if waits:
        print(f"Waits    median {span(median(waits))}, one in ten over {span(waits[len(waits) * 9 // 10])}, longest {span(waits[-1])}")
    reasons = sorted(total["waited_for"].items(), key=lambda kv: -kv[1])
    if reasons:
        print("         spent on " + ", ".join(f"{why} {span(seconds)}" for why, seconds in reasons))
    print(f"\n{'session':<28}{'runs':>6}{'servers':>9}{'process hours':>15}{'median wait':>13}")
    for session, row in sorted(total["sessions"].items(), key=lambda kv: -kv[1]["hours"]):
        print(f"{name(session):<28}{row['runs']:>6}{row['servers']:>9}{row['hours']:>15.1f}{span(row['waited']):>13}")
    return 0


# ----------------------------------------------------------------------------------------------------------------------
# limits


def cmd_limits(args) -> int:
    gate = sched.Admission(label="limits")
    path = gate.records / "limits.json"
    chosen = {"servers": args.servers, "cpu_share": args.cpu_share, "pressure": args.pressure, "reserve_gib": args.reserve_gib}
    chosen = {k: v for k, v in chosen.items() if v is not None}
    for key in ("cpu_share", "pressure"):
        if not 0 < chosen.get(key, 0.5) <= 1:
            raise RuntimeError(f"--{key.replace('_', '-')} is a share from 0 to 1")
    if min(chosen.values(), default=0) < 0:
        raise RuntimeError("A limit cannot be negative")
    with sched.exclusive(gate.lock):
        if args.clear:
            path.unlink(missing_ok=True)
        if chosen:
            sched.write_json(path, {**(sched.read_json(path) or {}), **chosen})
        kept = sched.read_json(path, {})
        if chosen or args.clear:
            gate.log(gate.machine.now(), "limits", kept=kept)
    limits = sched.Limits.load(path)
    capacity = sched.host_capacity()
    print(f"CPU share that may be filled   {limits.cpu_share:.0%}")
    print(f"CPU pressure that stops starts {limits.pressure:.0%}")
    print(f"Memory kept back               {capacity.reserve / sched.GIB if limits.reserve_gib is None else limits.reserve_gib:.1f} GiB")
    print("Server processes at most       " + ("no number: memory and CPUs, by what each kind took" if limits.servers is None else
                                               f"{limits.servers}" + " (paused: nothing new starts)" * (limits.servers == 0)))
    print(f"Set by hand: {', '.join(f'{k} {v}' for k, v in kept.items())}. Undo with --clear." if kept else
          "Nothing is set by hand. The rest is measured on this machine.")
    return 0


def elsewhere(args) -> int:
    """The same command on another machine's queue."""
    from remote_node import queue_command
    words = [args.action]
    for key, value in vars(args).items():
        if key not in ("action", "func", "on") and value is not None and value is not False:
            words += [f"--{key.replace('_', '-')}"] + ([] if value is True else [str(value)])
    return queue_command(args.on, words)


def main(argv=None) -> int:
    argv = list(sys.argv[1:] if argv is None else argv)
    if argv and argv[0] in OLD_WORDS:
        held = ["--servers", str(OLD_WORDS[argv[0]])] if harness_age(Path.cwd()) == "none" else []
        argv = ["run", *(["--alone"] if argv[0] == "solo" else held), "--", *argv[1:]]
    parser = argparse.ArgumentParser(prog="arma_queue.py", description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    subs = parser.add_subparsers(dest="action", required=True)
    run = subs.add_parser("run", help="queue a command that does not queue itself")
    run.add_argument("--servers", type=int, metavar="N", help="server processes, clients included, to hold for the command")
    run.add_argument("--alone", action="store_true", help="run with nothing else of ours on the machine")
    run.add_argument("--quiet", action="store_true", help="keep the machine calm while the command runs")
    run.add_argument("--background", action="store_true", help="start servers only while nobody else waits, and let others pass")
    run.add_argument("--session", help="whose turn it uses, by default the checkout's (also $BCOMBAT_ARMA_SESSION)")
    run.add_argument("--label", help="what the status calls it, by default the command line")
    run.add_argument("command", nargs=argparse.REMAINDER)
    run.set_defaults(func=cmd_run)
    status = subs.add_parser("status", help="who holds servers and who waits")
    status.add_argument("--json", action="store_true")
    status.add_argument("--watch", action="store_true", help="repeat every two seconds")
    status.set_defaults(func=cmd_status)
    usage = subs.add_parser("usage", help="how much of the machine was used")
    usage.add_argument("--hours", type=float, default=24)
    usage.add_argument("--json", action="store_true")
    usage.set_defaults(func=cmd_usage)
    limits = subs.add_parser("limits", help="show or set limits for every session")
    limits.add_argument("--servers", type=int, metavar="N", help="most server processes at once, 0 to pause the queue")
    limits.add_argument("--cpu-share", type=float, metavar="S", help="share of the CPUs that may be filled, e.g. 0.8")
    limits.add_argument("--pressure", type=float, metavar="S", help="CPU pressure that stops new servers, e.g. 0.1")
    limits.add_argument("--reserve-gib", type=float, metavar="G", help="memory kept back")
    limits.add_argument("--clear", action="store_true", help="back to what the machine's measurements say")
    limits.set_defaults(func=cmd_limits)
    for sub, what in ((run, "run the command's servers on another machine"), (status, "ask another machine's queue"),
                      (usage, "ask another machine's queue"), (limits, "show or set another machine's limits")):
        sub.add_argument("--on", metavar="HOST", help=f"{what}: any SSH destination")
    args = parser.parse_args(argv)
    if args.action == "run":
        args.command = args.command[1:] if args.command[:1] == ["--"] else args.command
        if args.servers is not None and args.servers < 1 or args.servers and args.alone:
            parser.error("--servers takes a number from 1, and not together with --alone")
        if args.background and (args.alone or args.quiet):
            parser.error("--background gives way to others, --alone and --quiet hold them back")
        if args.on is not None and (args.servers or args.alone):
            parser.error("--servers and --alone hold places on this machine, --on starts the servers on another")
    try:
        return elsewhere(args) if args.on is not None and args.action != "run" else args.func(args)
    except KeyboardInterrupt:
        return 130
    except (RuntimeError, OSError) as exc:
        print(f"[queue] ERROR: {exc}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())
