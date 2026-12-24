# One queue for every Arma run on a host

Tooling · 24 December 2026 · Base `7f668fd2` (v1.29.1) · Work `claude/run_queue` · Status: **being built**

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

**The line.** Every request leaves a file while it waits. The next place goes to the session that holds the fewest server processes, and among equals to the run that came first. So sessions are served in turn, one session's many runs share that session's turn, and a run keeps its place against later ones of its own session. Only the first in line may start. Others do not slip past a large request that is waiting for room, so it cannot be starved. This costs the room that stands idle while two to four processes' worth gathers.

A session is a checkout, because each agent works in its own. `BCOMBAT_ARMA_SESSION` joins several checkouts into one.

**The room.** The first in line starts when all of these hold.

| Guard | Rule | Measured from |
| --- | --- | --- |
| Memory | Available memory, less what booting servers will still take, covers the request and leaves the reserve (a fifth of the memory, at most 8 GiB) | `MemAvailable`, and the largest server among the last 20 this host ran in that world. 1.35 GiB until three have run |
| CPU | CPUs in use, plus what servers too new to show will use, plus the request, stay under 70% of the CPUs | A ten-second average of `/proc/stat`. A server's own share is learned: what its boot took, or what the same benchmark or test needed at its peak |
| Pressure | Some task waited for a CPU for less than 10% of the last ten seconds, and for memory for less than 10% | The kernel's pressure counters. Without them the CPU limit is 55% |
| Count | At most two and a half processes per CPU, as before | |

If nothing of ours is up, the first in line starts whatever the CPU does, so a busy host still makes progress one server at a time.

**Why this adjusts itself.** The same shares hold on 4 CPUs and on 64, because pressure and busy share are normalised by the kernel, and everything counted in absolute numbers (GiB a server, CPU seconds a boot, seconds a boot takes) is learned from the servers the host itself ran. A host nobody has tuned starts with the defaults and has its own numbers after three servers.

**Why it stays stable.** Three delays could make it swing: a boot takes ten seconds to show in memory and CPU, a mission's load comes after the boot, and pressure is an average. So a server counts at its expected cost until its mission has run for ten seconds, which is when the averages have seen it. Admission then works on what is known to be coming, in waves of what fits, and pressure is the brake for what was not foreseen. Nothing is stored that could drift except the costs, which are medians and maxima of recent runs.

**A ticket stops reserving memory** when its server is up or after three times the slowest recent boot (45 s to 5 min, 2 min before any is known), whoever wrote it. A place held without a server still counts as a process and shows in the status.

**Two modes for the odd run.** *Alone* waits for the machine to empty, starts, and holds everyone back until it ends. *Quiet* lowers the limits for as long as it runs (4% pressure, 40% of the CPUs), for a run whose timing matters.

**Frame rate** is recorded and not steered by. It arrives after a test has ended, and in this history it never moved before pressure did. The log counts servers that missed their rate, so a host where the guard is wrong shows it.

**A human can override** the limits for every session at once with one command, and put them back.

### Alternatives turned down

- **Keep lanes and tune their widths.** The widths are the problem: they are right for one mix of runs on one machine.
- **A daemon.** It would have to be started, kept alive and upgraded under running sessions. File locks release themselves when a program dies and need no service.
- **A limit that learns** by raising itself until servers suffer. The history has no such point on this host: servers hold their rate to 90% busy. The limit would climb to its cap and stay there.
- **Letting small runs fill the gap** in front of a large one until it has waited a while. Runs do not say how long they take, and the largest request is four processes. Not worth a second rule.
- **Replacing the ticket format.** Old checkouts read it for weeks to come.

### Mixed versions

*Written with the build. See below.*

### The pool

*Written with the build. See below.*

### Switch-over

*Written with the build. See below.*

## Implementation and verification

| Step | Files | Check |
| --- | --- | --- |
| Mechanical: a clock and a machine that can be injected into the scheduler | `harness_scheduler.py` | Existing self-test |
| The line, the room, the costs, the log | `harness_scheduler.py`, `run_tests.py`, `run_conditions.py`, `warm_pool.py` | Unit tests with an injected machine. A simulated host of 4, 8, 32 and 64 CPUs. The scheduler of v1.29.1 against the same files |
| The command | `tools/arma_queue.py` | Unit tests, then by hand on a scratch directory |
| Instructions | `tools/AGENTS.md`, `.agents/skills/arma-queue/`, probe runners | Links, `git diff --check` |
| Arma | | A few short runs, then one full suite with a Headless Client |

## Results and handoff

Not yet.
