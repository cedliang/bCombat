---
name: arma-queue
description: Start Arma 3 servers on a machine that other agents and sessions share. Covers when a run queues itself, how to hold a place for one that does not, how to run alone or on a calm machine, and how to see who holds servers, who waits and why. Activate before starting any Arma run other than a plain run_tests.py command, when a run waits, or when asked how busy the machine is.
compatibility: Requires Linux with python3 (stdlib only). Runs of one user share one queue.
---

# The run queue

Every Arma server of a user on a machine goes through one queue, whichever checkout starts it. It starts a server when it is that session's turn and the machine has room, judged by free memory, CPU use and CPU pressure at that moment. Each kind of run counts at what it has cost here before, so cheap runs fill the memory and fights the CPUs. There are no numbers to tune, and one thing to say: whether the run can wait. The rules are in [`tools/harness_scheduler.py`](../../../tools/harness_scheduler.py), the reasons in the [plan record](../../../docs/plans/run_queue.md).

Run the commands below from the root of your checkout.

## What to type

| You want to run | Type |
| --- | --- |
| Tests, benchmarks, `ab` (`tools/run_tests.py ...`) | The command as it is. It queues itself, server by server |
| A probe whose runner calls `run_tests.dispatch` (most under `docs/research/probes/`) | The command as it is |
| A program that starts Arma containers by itself | `python3 tools/arma_queue.py run --servers N -- COMMAND`, with N the most server processes it has up at once. A Headless Client is a process too |
| Several runs that must be up at the same time | The same, around the script that starts them all. Its own harness runs share the N |
| Work that can wait: a shelf rerun, a large control, anything nobody is waiting for tonight | `python3 tools/arma_queue.py run --background -- COMMAND` |
| A run whose timing matters | `python3 tools/arma_queue.py run --quiet -- COMMAND` |
| A measurement of the machine itself | `python3 tools/arma_queue.py run --alone -- COMMAND` |
| Tests, benchmarks or `ab` on another machine | The command with `--on HOST`: [another host](#another-host) |
| A probe, a panel or a script around several runs, on another machine | `python3 tools/arma_queue.py run --on HOST -- COMMAND` |
| A command in a checkout from before the queue (no `tools/arma_queue.py`) | From inside that checkout: `python3 <a current checkout>/tools/arma_queue.py run -- COMMAND` |

Add `--label "what this is"` so that others can tell your run from the status. For a command that queues itself, `BCOMBAT_ARMA_LABEL` does the same.

**Leave `-j` alone.** The full suite and `ab` then widen and narrow with the room there is. `-j N` is a ceiling and never makes a run start sooner.

**`--background` costs others little.** Such a run starts servers only while no other run waits, leaves a little room for the next one that comes, and lets others pass at each new server. The servers it has up run to their end. Alone on the machine it uses nearly all of it. It takes a whole command (`-- python3 tools/panel.py run ...`), or set `BCOMBAT_ARMA_BACKGROUND=1`. It may wait without bound on a full day, so do not use it for a result that someone needs. In a checkout whose harness is older than the class it is refused: merge master, or hold a place with `--servers N`. It cannot be combined with `--quiet`, `--alone` or `--time-scale 2`.

**`--quiet` and `--alone` cost everyone else.** While a quiet run is up, new servers start only below 5% CPU pressure and 40% of the CPUs. An alone run waits until every other server has ended and lets nobody start until it is done. Servers hold their frame rate on a busy machine, so an ordinary comparison needs neither.

## Waiting

A run may wait for minutes, and on a full day for longer. Start it in the background with a long time limit and do something else. Time in the queue does not count against a test's timeout. Killing and restarting it loses its place.

```bash
python3 tools/arma_queue.py status          # --json for scripts, --watch to follow
```

*Room* says how many more servers could start now and what stops the next, then for the kinds that ran last how many would start at once and how many the machine would hold side by side. *Held* lists the servers by run, *Waiting* the line in order, each with the reason it waits.

| Reason | Meaning |
| --- | --- |
| `line` | Others are first. Sessions take turns: the next place goes to the one that holds the fewest servers. Many runs of one checkout share that checkout's turn |
| `memory` | Free memory would not cover the request, the servers still booting, what running servers have in swap, and the reserve |
| `cpu` | Too many CPUs are in use or about to be |
| `pressure` | Programs already wait for a CPU |
| `spare` | Yours is a background run, and starting it would leave no room for the next ordinary one |
| `servers` | Someone set the most processes that may be up, and they are up |
| `alone`, `empty` | A run has the machine to itself, or yours asked for that and others are still up |
| `paused` | Someone set the limit to 0: `arma_queue.py limits` shows it |
| `measuring` | It reads the CPU for half a second |

**A long wait is not a fault.** Do not get round it by starting servers outside the queue. Check first whether one holder has kept its servers for hours, and tell the person or session it belongs to. Never stop another session's program or container, and never edit or delete a file in the state directory (`/tmp/bcombat-workers-<uid>`). A place frees itself when its program ends or dies.

`No memory for an Arma server, and no other is up that could end` means what it says: something outside the queue has the memory.

## Another host

```bash
python3 tools/run_tests.py run --hc --on HOST        # ab takes --on as well
python3 tools/arma_queue.py status --on HOST         # usage and limits take --on as well
```

`HOST` is anything `ssh` takes: an alias, a name, `user@name`. User, port and key belong in your SSH configuration. The servers run there, in that machine's own queue with its own learned costs and limits. Building, logs, history and reports stay in your checkout. It is for work this machine has no room for. Look at both with `status` first.

- **The other machine needs** Linux, Docker, Python 3, a volume seeded with the same game and CBA, the same image, and a key that logs in without a question. It needs no checkout. The installations are compared first and a difference is refused by name. Do not install or update anything there to get past that. Tell the maintainer.
- **One command, one host.** `--on` never falls back to this machine, and both sides of an `ab` pair run on the one host. Runs of two hosts are not each other's control: the analysis tools refuse to pool them, so run the same-build control on the host of the comparison.
- **A smaller machine may not hold a fight's frame rate.** Twelve 24 against 24 fights at once on 12 CPUs ran at 52 fps instead of 60, and took CPU time from what else the machine does. Give `ab` a smaller `-j` there and read the report's *Frame* line before the result. The suite held its rates.
- **What a result says.** The summary, the history, `schedule.json`, the manifest and the report name `HOST` as you typed it. The repository is public: write "the second host" in anything you commit. `archive_benchmarks.py` refuses such a run unless told otherwise. Durations measured there do not enter this checkout's timings.
- **Not with `--on`:** `--pool`, `--time-scale 2`, `--server-fps`, and commands inside `run --servers N` or `--alone`. `--quiet` and `--background` act on the other machine's queue.
- **If the connection is lost** or you press Ctrl-C, the servers there are stopped and their places freed, within 30 seconds of silence at the latest. The command ends with an error and exit code 2 (130 for Ctrl-C), which is no test failure, and names the folder with the logs of the servers that had finished.
- **Leave alone what is not yours there.** The machine may do other work, and `status` counts Arma servers it did not start. `python3 tools/arma_queue.py limits --on HOST --cpu-share 0.8` sets how full the queue may fill it, for every session and only when the maintainer asks.

## How much of the machine was used

```bash
python3 tools/arma_queue.py usage --hours 24
```

CPU share, servers up on average, waits and their reasons, servers that missed their frame rate and of what kind, and a line for each session. It reads `~/.local/state/bcombat-arma/log.jsonl`, which has a line for every wait, start and end.

## Limits by hand

`python3 tools/arma_queue.py limits` shows them. `--servers N`, `--cpu-share`, `--pressure` and `--reserve-gib` set them for every session on the machine and `--clear` puts them back. `--servers 0` pauses the queue. Checkouts from before the queue do not know these limits, only an `--alone` run holds them back. **Change them only when the maintainer asks**, and say so in your report. The defaults are shares of whatever machine this is, and what a server costs is learned from the ones that ran here.

## Writing a runner

- Start servers through `run_tests.dispatch(...)`. It asks for each one's place, gives it back and records what it took. Pass `max_live` only if the experiment needs a ceiling.
- Do not add a wait, a lock or a class of your own around it. If the work can wait, start it with `run --background`.
- Never keep a server or a place while it waits for more to be granted: two such programs can wait for each other for ever. Ask for the whole number at once with `run --servers N`.
- A runner that calls `dispatch` runs on another machine under `run --on HOST` as it is, its own launch script included. One that replaces `subprocess` or the worker function inside the harness is refused, because its changes would stay behind. A runner with a harness older than `--on` is refused too.
- Several checkouts that work on one task can share one turn: give them the same `BCOMBAT_ARMA_SESSION`.
- `BCOMBAT_ARMA_DIR=<a scratch folder>` gives you a queue of your own for trying out changes to the queue. It does not see the real one, so start no servers through it.
