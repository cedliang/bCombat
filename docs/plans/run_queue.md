# One queue for every Arma run on a host

Tooling · 24 December 2026 · Base `992cbd17` · Work `claude/run_queue` · Status: **merged in `8c218f96`; dev2 switched over on 24 December**

## Decision and scope

Two layers stand between a command and an Arma server on dev2. An untracked shell script gives runs a lane by a class someone chose (`small`, `big`, `heavy`, `solo`). The harness's own scheduler then admits servers one by one. The script was meant for one night and has become infrastructure. Its widths were set by hand for one machine, twice.

The maintainer asked for one tool, kept in the repository, that measures the machine it runs on and adjusts itself. This record covers the scheduler, a command for runs that do not go through the harness, a status and a log, the instructions and the skill.

Unchanged: what any run tests or measures, the mission, its digests, the server's configuration and arguments, the shard plan and the verdicts.

## The problem, measured

On dev2 (32 logical CPUs, 62 GiB), 23 and 24 December, from the temporary queue's log (1,348 waits) and the harness's test history (11,473 test records in 54 checkouts).

| What bound | Evidence |
| --- | --- |
| Lanes by class | `big` runs waited 18 min at the median and 92 min at the 90th percentile, `heavy` 8 and 46 min. The `small` lane was full for 22% of the time and empty for 34% |
| Memory reserved on paper | An experiment gathered 27 of the 28 server places it wanted to start together, each marked as booting, which the rule counts as 1.35 GiB not yet used. At 18:22 on 24 December 45 GiB were available and the load was 3, yet the seven other runs that had their lane had two servers up between them. The experiment's last place needed 45.8 GiB available, and so did everyone else's first |
| A run's width fixed at its start | `-j auto` counts the memory free at that moment. A suite that starts on a full host stays narrow after the host empties |
| Order | None in the harness: whoever polls first gets the place. The script orders by arrival within a class, so six waiting runs of one session stood ahead of everyone else |
| Sight | Who holds and who waits could only be read with throwaway scripts against the lock files |

**What the limit really is.** Load does not slow the servers here. Of 5,520 records of tests without a client, one ran under 27 of its 30 frames a second, and that one while the disk stalled for half its time on a host 8% busy. Servers held their rate at 90% busy and at a load of 60. What load does change is timing within a test:

| CPU pressure during the test (share of time some task waited for a CPU) | Tests in full suites | Failed |
| --- | --- | --- |
| under 2% | 2,910 | 0.8% |
| 2 to 10% | 1,661 | 0.7% |
| 10 to 20% | 969 | 1.1% |
| 20 to 50% | 919 | 2.0% |

Pressure also tells failing from passing records of the same test better than the CPU share, the load average, memory stalls or the number of servers do, though not by much over all tests (a failing record had the higher pressure 56% of the time). A few tests carry the effect: `test_fire_order` (95%), `test_cover_launch_waypoints` (80%), `test_hc_cover_launch` (79%). `test_attack_codex`, the example that prompted the rule, does not: over all checkouts it failed 51 of 193 times at a load under 10 and 5 of 102 above 25. Its failures had [other causes](../research/used_ground.md).

On this host 10% of pressure goes with 50 to 60% of the CPUs busy.

## Design

### One scheduler

`tools/harness_scheduler.py` stays the only gate. Every server still holds a locked ticket file. What is new is a line in front of the gate and a rule that uses measurements.

**A run states what it costs, not a class.** The harness asks for each server or pair as it goes: processes (a Headless Client is one more), the world, and what kind of run it is. Nobody has to queue a harness command.

**The line.** Every request leaves a file while it waits. The next place goes to the session that holds the fewest server processes, and among equals to the one whose request has waited longest. Within a session the run that came first goes first. So sessions are served in turn, one session's many runs share that session's turn, and a run keeps its place against later ones of its own session. Only the first in line may start. Others do not slip past a large request that is waiting for room, so it cannot be starved. This costs the room that stands idle while that request's room gathers.

A session is a checkout, because each agent works in its own. `BCOMBAT_ARMA_SESSION` joins several checkouts into one.

**The room.** The first in line starts when all of these hold.

| Guard | Rule | Measured from |
| --- | --- | --- |
| Memory | Available memory, less what booting servers will still take, covers the request and leaves the reserve (a fifth of the memory, at most 8 GiB) | `MemAvailable`, and the largest server among the last 20 this host ran in that world. 1.35 GiB until three have run |
| CPU | CPUs in use, plus what servers too new to show will use, plus the request, stay under 70% of the CPUs | A ten-second average of `/proc/stat`. A server's own share is learned: what its boot took, or what the same benchmark or test needed at its peak |
| Pressure | Some task waited for a CPU for less than 15% of the last ten seconds, and for memory for less than 10% | The kernel's pressure counters. Without them the CPU limit is 55% |
| Count | At most two and a half processes per CPU, as before | |

If nothing of ours is up, the first in line starts whatever the CPU does, so a busy host still makes progress one server at a time.

**Why this adjusts itself.** The same shares hold on 4 CPUs and on 64, because pressure and busy share are normalised by the kernel, and everything counted in absolute numbers (GiB a server, CPU seconds a boot, seconds a boot takes) is learned from the servers the host itself ran. A host nobody has tuned starts with the defaults and has its own numbers after three servers.

**Why it stays stable.** Three delays could make it swing: a boot takes ten seconds to show in memory and CPU, a mission's load comes after the boot, and pressure is an average. So a server counts at its expected cost until its mission has run for ten seconds, which is when the averages have seen it. Admission then works on what is known to be coming, in waves of what fits, and pressure is the brake for what was not foreseen. Nothing is stored that could drift except the costs, which are medians and maxima of recent runs.

**A ticket stops reserving memory** when its server is up or after three times the slowest recent boot (45 s to 5 min, 2 min before any is known), whoever wrote it. A place held without a server still counts as a process and shows in the status.

**Two modes for the odd run.** *Alone* waits for the machine to empty, starts, and holds everyone back until it ends. *Quiet* lowers the limits for as long as it runs (5% pressure, 40% of the CPUs), for a run whose timing matters.

**A place for a whole command.** Two programs that each hold half of what they need and wait for the rest wait for ever. The harness never does that, because each of its servers ends by itself. An experiment whose servers must all be up together does. `arma_queue.py run --servers N` therefore asks for the whole number at once. Servers started inside the place are not counted again, and the part not started yet stays reserved for the time a boot takes.

**Frame rate** is recorded and not steered by. It arrives after a test has ended, and in this history it never moved before pressure did. The log counts servers that missed their rate, so a host where the guard is wrong shows it.

**A human can override** the limits for every session at once with one command, and put them back.

### Alternatives turned down

- **Keep lanes and tune their widths.** The widths are the problem: they are right for one mix of runs on one machine.
- **A daemon.** It would have to be started, kept alive and upgraded under running sessions. File locks release themselves when a program dies and need no service.
- **A limit that learns** by raising itself until servers suffer. The history has no such point on this host: servers hold their rate to 90% busy. The limit would climb to its cap and stay there.
- **Letting small runs fill the gap** in front of a large one until it has waited a while. Runs do not say how long they take, and a harness run asks for two to four processes at a time. Not worth a second rule.
- **Replacing the ticket format.** Old checkouts read it for weeks to come.

### Mixed versions

Checkouts from before the queue will start servers for weeks. They share the gate and the ticket files, whose format stays as it was, so the counts and the memory rule hold across versions: each sees every server the other has started. What is new sits in a folder they never look into. The tests run the scheduler of v1.29.1 against the same files.

| | Holds with old checkouts about? |
| --- | --- |
| Memory and the number of processes | Yes |
| Order | Only among new ones. An old checkout can pass the first in line for up to a minute. Then that one takes a placeholder which old checkouts count as a booting server |
| CPU and pressure limits | New ones obey them. Old ones start while under 70% of the CPUs are busy, as they always did |
| A ticket stuck on "booting" | New ones stop reserving for it after the boot limit. Old ones reserve for as long as it stands |
| Alone | Yes. The ticket fills every place an old checkout knows of, so that it waits |
| Quiet, the limits set by hand, the pause | No. Old ones do not know them |

New runs keep 8 GiB back as old ones do and count a server at its measured 1.1 to 1.3 GiB, not 1.35, so on a full machine an old checkout waits a little longer than a new one.

**One combination can block.** An old program that keeps servers while it asks for more, and a new run that waits to be alone: each waits for the other. The status shows both. Ending the waiting run frees the first. It cannot happen between new ones that use `run --servers`.

An old checkout can join the line: `arma_queue.py run -- COMMAND`, started from inside it with a current checkout's script, waits for a turn and then lets the old harness start servers by its own rule.

### The pool

**The warm pool should not become part of the queue.** It stays a client of it. A warm server takes a ticket while it boots and is ordinary used memory afterwards.

- **A warm server fits one build.** It is bound to the addon, the mods, the mission folder, `server.cfg` and the frame settings of one checkout. The day's 1,285 runs came from 110 checkouts, nearly every one with a build of its own. Only 13 runs loaded no bCombat.
- **There is little to save.** A server boots in 8 s on a quiet machine and 16 s on a busy one. The median probe run lasted 295 s.
- **An idle warm server costs what a working one does in memory**, about 1.2 GiB. On this host memory is one of the two things that ran out.
- **It would change what is measured.** Arma keeps state tied to a place after a fight, and caches file lookups. The rules already ask for fresh processes for startup tests, client tests, comparisons and final verification.

What would change this: many short runs of one build from many sessions. The log now records kinds and boot times, so it would show.

### Switch-over

The queue can run beside the temporary script from the first day, because both end at the same gate. Nothing has to drain before the merge. What must not overlap is a `solo` run of the script, whose exclusivity rests on locks only the script knows.

1. Merge. From then on every run of a checkout with this commit queues itself. Those still started through the script pass its lane first and then the queue, which costs waiting and nothing else.
2. Tell the sessions to start runs without the script. The [skill](../../.agents/skills/arma-queue/SKILL.md) says how, for old checkouts too.
3. When no `solo` run waits or runs (last lines of the script's log), replace the script by the shim below. **Write it to a new file and `mv` it over the old one.** Shells that wait inside the old script keep reading the old file that way.
4. When `queue/` in the script's folder has no ticket left and `runs.log` no start without an end, the old lanes are gone. The folder can go as well once nothing calls the shim.

```sh
#!/bin/sh
# The queue moved into the repository: .agents/skills/arma-queue/SKILL.md
# Waiters from before the change call this file once more, with _slot and then _run.
case "$1" in _slot|_run) exec "<folder>/arma_run_v4.sh" "$@" ;; esac
exec python3 "<main checkout>/tools/arma_queue.py" "$@"
```

`arma_run_v4.sh` is the copy of the current script that already lies beside it. The queue understands the script's four words. In a checkout that queues itself `small`, `big` and `heavy` just run the command, in an older one they wait for a turn, and elsewhere they hold 2, 8 or 8 processes. `solo` becomes `--alone`.

To go back, `mv` the old script into place again. The merge itself needs no undoing for that.

## Implementation and verification

| Step | Files | Check |
| --- | --- | --- |
| Mechanical: a clock and a machine that can be injected into the scheduler | `harness_scheduler.py` | Self-test |
| The line, the room, the costs, the log | `harness_scheduler.py`, `run_tests.py`, `run_conditions.py`, `warm_pool.py` | 27 unit tests with an injected clock and machine, one of them with real processes and a killed holder. The scheduler of v1.29.1 against the same files |
| The command | `arma_queue.py` | 12 unit tests with real child processes on a simulated machine |
| Instructions | `tools/AGENTS.md`, both skills, fourteen probe runners and notes | Links, `git diff --check` |

The tests are in `tools/test_harness_scheduler.py`, part of `run_tests.py self-test`, and take 14 s.

Two probes (`cover_under_attack`, `first_contact/arms`) set their ceiling by replacing a class inside the harness, which `dispatch` no longer reads. They pass `max_live` now.

## Results

**Simulated hosts.** The same mix of work (a suite, 30 fights, six heavy missions except on the smallest host, three sessions of single probes) under this scheduler and the one of v1.29.1. Pressure on every host follows the curve measured on dev2, so the other sizes are a model and not a measurement.

| CPUs / GiB | All done, new and old | Time with pressure above 20%, new and old | Longest wait of a probe, new and old |
| --- | --- | --- | --- |
| 4 / 8 | 2,772 and 2,422 s | 0 and 18% | 250 and 2,002 s |
| 8 / 16 | 1,994 and 1,440 s | 0 and 56% | 258 and 982 s |
| 8 / 64 | 1,940 and 1,090 s | 0 and 91% | 258 and 30 s |
| 32 / 62 | 480 and 495 s | 3 and 24% | 33 and 41 s |
| 64 / 256 | 442 and 421 s | 0 and 21% | 16 and 0 s |

**On a small host the new rule is slower**, by 14 to 78%, because the old one filled the CPUs to where tests fail twice as often. A host that is used for work without timing can be given more with `arma_queue.py limits --pressure 0.3 --cpu-share 0.9`.

**On dev2**, all started through the temporary queue, beside 17 to 38 server processes of other sessions:

| Run | Result |
| --- | --- |
| One test | Passed. Waited 15 s, for memory and then for CPUs, while an experiment and a suite held 38 processes |
| A checkout of v1.29.1 with `run --` | Passed. Its turn came after 10 s and ended when its first server had a slot |
| Two tests inside `run --servers 2` | Passed. Counted once |
| The full suite with a Headless Client, `8ddab72b` before its last rebase, which changed three documents | 99 of 99, no script error, 245 s. Twelve missions admitted over 76 s in waves as room came, beside 24 to 30 other processes. No server missed its rate |
| `ab -k bench_steady_travel` from this branch and from `57a23cdf` | Same `plan.json`, mission, `server.cfg` and addon digests. The five packed missions differ only in file times, which come from the checkout: unpacked they are equal |
| The switch-over with a copy of the script in a scratch folder | A waiter of the old script ran to its end after the swap, a new call went through the queue, exit codes arrived |

**What dev2 uses today**, to compare with later: the coordinator's log of 23 December has 25% of the CPUs busy on average from 17:08 to 21:21, after the memory upgrade, and less than 30% busy for two thirds of that time.

## What remains

- **Removing the old script's folder on dev2.** The queue was merged on 24 December and the script replaced by the shim the same evening at 19:35, with two of its runs still going: they ran on, and calls through the shim from a current checkout, an older checkout and a plain folder each ran and returned their exit codes (0, 1, 7). The folder goes when those two runs have ended and no session calls the shim any more.
- **How much more dev2 will carry is not measured.** The gain should come from dropping the lanes and the paper reservations, not from the rule itself, which is as fast as the old one on this host. `arma_queue.py usage --hours 24` a day after the switch answers it.
- **No real small host was tried**, only simulated ones.
- **`--alone` was not used on the real queue**, because it would have held up everyone. It is covered by unit tests.
- **Disk.** The one server that lost its frame rate did so while the disk stalled. Admission does not look at that.
- **Few tests are sensitive to pressure**, and the 15% rests on one host's history of them. The log counts servers that missed their rate, and `suite_history.py` has the pressure of every test, so the figure can be checked again.
