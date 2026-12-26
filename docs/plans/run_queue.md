# One queue for every Arma run on a host

Tooling · 24 December 2026 · Base `992cbd17` · Work `claude/run_queue` · Status: **merged in `8c218f96`; dev2 switched over on 24 December**

Second step: [background runs and room by kind](#second-step-background-runs-and-room-by-kind) · 25 December 2026 · Base `76455a41` · Work `claude/queue_classes` · Status: **built, awaits review**. Where the two differ, the second step is what the code does.

Third step: [servers on another host](remote_host.md) · 26 December 2026. Each machine keeps the queue described here.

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

**The line.** Every request leaves a file while it waits. The next place goes to the session that holds the fewest server processes, and among equals to the one whose request has waited longest. Within a session the request that was made first goes first. So sessions are served in turn and one session's many runs share that session's turn. *Changed 26 December 2026:* until then the run that had started first went first with every later request it made, and a request of another run in the same session could be passed without bound: three probes waited 37 minutes while 151 newer requests of their own session started. Only the first in line may start. Others do not slip past a large request that is waiting for room, so it cannot be starved. This costs the room that stands idle while that request's room gathers.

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

## Second step: background runs and room by kind

### What was asked, and what the log says

Two additions: a class of run that can wait, and admission by what each kind of run costs, in memory and in CPU, in place of one count of processes. Memory should count compressed swap honestly.

Measured on the same host from the queue's log of seven hours (24 December 18:57 to 25 December 02:06) and 23,543 records of the test history.

- **What held cheap runs back was the line and the CPU booking, not memory.** Waits were about 4 h behind others, 90 min for CPUs and 9 min for memory. The machine was over 70% busy for 3% of that time and never over 85%.
- **A booting server was counted twice.** Its whole expected cost was booked until ten seconds after it was up, although the average already showed most of it. With missions of 20 to 60 s most servers are booting or just up.
- **One dear kind set the memory of all.** The cost was the largest of the last 20 servers of a world. One probe of 1.80 GiB raised everyone's.
- **Kinds differ in CPUs and hardly in memory.**

| Kind | CPUs on average, once up | GiB for each process |
| --- | --- | --- |
| Suite shard | 0.11 | 1.0 to 1.1 |
| Steady travel | 0.15 | 1.0 to 1.1 |
| Moving start | 0.24 | 1.0 to 1.1 |
| Fight in the VR world, 24 against 24 | 0.63, peak 1.08 | 1.0 to 1.1 |
| Fight on Altis | 1.01 | 1.9 |
| Any boot, about 12 s | 0.93 | |

- **Swap here is memory.** It is compressed and stays in RAM (zram). 14.9 GiB of pages took about 4 GiB. In busy hours up to 15 GiB of running servers' pages were there, and `MemAvailable` calls that room free although the servers will want it back. In several hours of 23 December swap was full while 12 to 16 GiB were called available.

**The slow servers were not suite shards.** The usage command said that 33 of 942 servers missed their frame rate, and this was read as starved suite shards. All 33 were `bench_teamfight_altis` at 60 frames a second, of 42 that ran. They reach 93 to 95% of their rate on a machine 34% busy and 82 to 91% at 55 to 62%: that scene is nearly too much for one server. Of 12,127 suite records two were under 90% of their rate. The command now names the kinds.

**Neither swap nor pressure is shown to fail tests**, once a test is compared with itself at the same revision and the same place in its shard. Odds of failing with over 200 MB swapped against under 10: 1.37 (z 1.2). With CPU pressure over 20% against under 10: 1.23 (z 0.8). Without matching the place in the shard they looked like 2.59 and 1.41, because later tests of a shard fail more and swap more. The figure of what swap owes is therefore bookkeeping that keeps the machine safe, not the cure of a known fault.

### Design

**Background runs.** `arma_queue.py run --background -- COMMAND`, or `BCOMBAT_ARMA_BACKGROUND=1`.

| Rule | Why |
| --- | --- |
| It stands behind every ordinary request, whenever it came. Among background runs sessions take turns as usual | Room goes to it only when nobody else waits. A server that is up is never stopped, so it yields at the next admission |
| Beside other servers it also leaves room for one more process for every 16 CPUs, at least one | An ordinary command then finds a place at once. Without it the shelf fills the last place each time and every newcomer waits for a server to end |
| What it holds does not count against its session's ordinary turn | A session is not set back for having used idle hours |
| It takes no placeholder, and its request has a file of its own (`later-*`) | Checkouts from before the class read `wait-*` as an ordinary request and would wait behind it while it waits for them |
| `--quiet`, `--alone` and twice the speed are refused with it | They hold others back |
| `run --background` is refused in a checkout whose harness does not know the class | Its servers would start as an ordinary run's and take the room of those it was meant to let pass. A warning is not enough: such a run is started when nobody watches. Refusing costs nothing, since nothing has started, and the message names the ways on: merge master, or `--servers N`, whose place is waited for in the background |

Two limits of the class:

- **A background run can wait without bound.** Nothing ages it forward: as long as an ordinary run waits for room, or too little is left over for the next one, it stands still. On a machine that is full for a day it does not start that day. Whoever needs the result by a certain time starts it as an ordinary run.
- **An ordinary run can wait for one background mission to end.** The spare room is one process for every 16 CPUs. A run that needs more at once, a server with its client on a small machine or a second newcomer, waits until a background server ends, since none is stopped. That is one mission, minutes as a rule and as long as the longest one that runs in the background.

**Room by kind.** The limit of two and a half processes for each CPU is gone from admission. A number set by hand still holds. Memory and CPUs decide:

- Memory for each process is the largest of the last 20 of the same kind and world, and of the world until three of that kind have run.
- A boot is booked at its whole cost when it starts and less each second as the ten-second average comes to show it. Until the host has measured its boots, the default is booked in full.
- What a server takes in its mission beyond a boot stays booked until it has run for as long as the average is.
- Every server that is up counts at least at the mean of its kind, so that a calm moment before the squads meet does not let a second wave in.
- The store keeps the last 20 of every kind, 300 in all, so that a day of suites does not forget the fights.

**Swap.** Pages of running Arma servers in swap, less the share that compressed swap already keeps in memory, are taken off the available memory. The share comes from the kernel's figures for zram and zswap, and is zero for swap on a disk. A server's own cost counts its swapped pages too. The reading looks at every process and is shared for five seconds.

A server is known by the program it was started as, not by its `comm`. The 2.22 server renames itself: `comm` was `rvMain` on all 21 processes looked at, clients included. The first version matched `comm` against `arma3server_x64`, so it always found nothing, and its test passed because it wrote the expected name itself. The review found it. The test now shows the processes as a real host does, with the docker and bash above a server among them.

The status has a line with the room by kind: how many would start at once, how many the machine would hold side by side, and whether memory or CPUs end it.

**Unchanged: 70% of the CPUs, 15% pressure and the reserve.** They set what every session's runs cost and are for the maintainer to change. The matched figures above say that the 15% rests on little.

### Alternatives turned down

- **Stopping a background server when someone waits.** A killed mission is lost work, and a pair of a comparison would lose its other half. Missions end within minutes.
- **A share of the machine for background runs.** It would stand empty or be too small. "What nobody waits for" needs no number.
- **A limit for each kind.** Limits would have to be set by hand for one machine. The cost of a kind is measured.
- **Counting all swap as used memory.** Pages of idle programs that nobody touches would close a machine that has room.

### Results

**Simulated hosts**, both schedulers under the same mixes. Pressure follows the curve measured on this host.

| CPUs / GiB | Short cheap missions, before and after |
| --- | --- |
| 4 / 8 | 493 and 416 s |
| 8 / 16 | 512 and 406 s |
| 8 / 64 | 512 and 375 s |
| 32 / 62 | 471 and 356 s |
| 64 / 256 | 457 and 411 s |

Fights on 32 / 62 took 1,257 and 1,200 s. Time above 20% pressure hardly moves (12.8 and 13.6% for a mix on 32 / 62), and the reserve was never touched.

**A shelf of fights beside six sessions that come with short probes.** Wait of a probe, mean and longest:

| CPUs / GiB | No shelf | Shelf in the background | The same shelf as an ordinary run | Shelf servers up when alone, background and ordinary |
| --- | --- | --- | --- | --- |
| 4 / 16 | 1 and 1 s | 4 and 21 s | 81 and 181 s | 1 and 1 |
| 8 / 32 | 0 and 1 s | 6 and 13 s | 27 and 84 s | 4 and 6 |
| 32 / 62 | 0 and 1 s | 4 and 33 s | 7 and 82 s | 27 and 27 |
| 64 / 256 | 0 and 1 s | 2 and 44 s | 6 and 113 s | 55 and 56 |

**On the real queue**, among the night's fights of three other sessions, 24 to 33 processes up (seven servers, 0.12 process hours):

| Run | Result |
| --- | --- |
| Two tests in the background | Passed. The run waited 313 s, all of it behind others, while ordinary servers of its own session and of others started past it. Then both servers started within 0.1 s |
| One ordinary test asked for two seconds after it | Started after 2.5 s |
| Four ordinary tests, one with a Headless Client | Passed, no script error. Three servers started within 2 s, the fourth after 12 s for CPUs. No server missed its rate |

The full suite was not run: nothing under `addons/` or in the test mission changed.

These runs were admitted without the figure for swap, which read 0 until the match was repaired (see [the design](#design)). The simulated hosts were given theirs and are not affected. After the repair, on the same host with zram and 20 servers up, the queue counted 0.57 GiB of their pages in swap, as did a separate sum over `/proc` by `comm`. It booked 0.43 GiB as owed, a quarter being in memory already, and the status showed it. With 17 servers a moment earlier it was 1.08 and 0.78 GiB.

### Mixed versions

Tickets keep their format. An older checkout with a queue does not see waiting background runs and passes them, which is what should happen. It keeps its own rules: the count of processes, the largest memory of the world and the full booking of a boot. A new checkout can therefore start beside servers an older one waits behind. Costs are stored in the same file with two more fields, which older checkouts ignore, but they cut the store to their own length when they write.

### Open

- **How much more the host carries** shows in `usage` once most sessions have this commit.
- **Zswap and disk swap** were tried on made-up kernel files only.
- **What the swap figure costs in width** on a busy night has not been measured. It holds servers back only when memory is what ends the room.
- **`BCOMBAT_ARMA_BACKGROUND=1` set for a harness from before the class** is still ignored without a word when the harness is called directly. Only `arma_queue.py run` can refuse.
- **An Altis fight at 60 frames** is a matter for whoever plans that comparison: fewer soldiers, or 30 frames.

## What remains

- **Removing the old script's folder on dev2.** The queue was merged on 24 December and the script replaced by the shim the same evening at 19:35, with two of its runs still going: they ran on, and calls through the shim from a current checkout, an older checkout and a plain folder each ran and returned their exit codes (0, 1, 7). The folder goes when those two runs have ended and no session calls the shim any more.
- **How much more dev2 will carry is not measured.** The gain should come from dropping the lanes and the paper reservations, not from the rule itself, which is as fast as the old one on this host. `arma_queue.py usage --hours 24` a day after the switch answers it.
- **No real small host was tried**, only simulated ones.
- **`--alone` was not used on the real queue**, because it would have held up everyone. It is covered by unit tests.
- **Disk.** The one server that lost its frame rate did so while the disk stalled. Admission does not look at that.
- **Few tests are sensitive to pressure**, and the 15% rests on one host's history of them. The log counts servers that missed their rate, and `suite_history.py` has the pressure of every test, so the figure can be checked again.
