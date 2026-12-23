# Replay: what v1.25 did for the standing leader

Scripts behind [the report](../../late_stall_origin.md). Python 3 standard library, no dependencies. There are two sets: [the experiment](#the-experiment) with the measurement arms, and [the older panels](#the-older-panels) that led to it.

## The experiment

The three shell scripts start servers. They expect a runner checkout in `tmp/runner` of the checkout they lie in, or of the one named by `LATE_STALL_ROOT`. Run them through the machine's queue. The Python scripts only read. Each takes the directory of one `run_tests.py ab` run, with master as base and the arm as head. `PREFIX` is the arm's log prefix, `"legacy recovery"` (the default) or `"leader resume"`.

```sh
panel.sh TAG HEAD_SHA SEED30 SEED60 "legacy recovery issue"   # smoke mission, then ten pairs at each cap
edit.sh                                                       # the moved-waypoint fight: three arms and v1.25
edit1.sh TAG HEAD_SHA SEED                                    # the same for one arm
python3 -I panel_read.py RUN...            # frame rate, the thresholds, cohesion, outcomes, pairs
python3 -I rows.py RUN...                  # the harness's own per-mission measures, paired
python3 -I floor.py CONTROL LABEL=RUN...   # every measure against master's distance from itself, one cap at a time
python3 -I split.py RUN...                 # standing time of the whole force by role and state
python3 -I issues.py RUN head [PREFIX]     # what the arm issued, to whom
python3 -I match.py RUN head [PREFIX]      # commands matched to pauses and to what followers do next
python3 -I mech.py RUN [PREFIX]            # restart after a command, formation leaders, standing by formation
python3 -I parts.py RUN...                 # what a leader was doing in his long stands
python3 -I hits.py RUN [PREFIX]            # hits in the 10 s after a command, and by what a man was doing
python3 -I leash.py RUN [PREFIX]           # how far from their leader followers go
python3 -I edit_read.py RUN...             # who follows a moved waypoint
python3 -I holds_end.py LABEL=RUN...       # how followers' holds end and how long they last; add :swap when the arm is the base
```

`HEAD_SHA` is a local commit that turns an arm's switch on. None was pushed. [The handoff](HANDOFF.md#arms) says how to make one. `bench_teamfight` and the observer were taken from `7f4778e` on `claude/harness_speed`.

## The older panels

The logs are the four `ab` runs listed in `tfload.py`. They sit in the teamfight harness contributor's worktree, `.claude/worktrees/agent-a35d4d84388214fc2`, which the scripts look for in the checkouts around them. If they move, set `BTF_RUNS_ROOT` to the directory that holds `.hemttout/` and `tmp/runner/`. The three `fps60` scripts also read two runs in another worktree, set by `BTF_RUNS60_ROOT`. They need no pickles. The observer that wrote them is `tools/test_harness/bcombat_test.VR/bench/teamfight_observer.sqf` on `claude/teamfight_harness`.

Copy the scripts to a scratch directory first, because some of them write pickles into the current directory:

```sh
d=tmp/late_stall_origin && mkdir -p "$d" && cp docs/research/probes/late_stall_origin/*.py "$d" && cd "$d"
python3 -I run_eps.py 0       # all leader free stands -> eps_0.pkl, with classified endings
python3 -I survival.py        # leader-minutes -> lsec.pkl; onsets, survival and hazard by build
python3 -I lagstrat.py        # survival by follower lag at onset
python3 -I pairs.py           # long-stand seconds per mission pair
python3 -I afterhold.py       # survival by what preceded the onset
python3 -I surv_walk.py       # survival curves of stands that begin from a walk
python3 -I endlag.py          # did the squad close up before the leader moved again?
python3 -I phase2.py          # tick lock of free leader restarts
python3 -I phase3.py          # the same over assumed tick periods
python3 -I phase4.py          # split by same or new destination after the restart
python3 -I phase5.py          # dropping restarts after a squadmate's hold release
python3 -I period.py          # quality of the release-marker clock per build
python3 -I wpdest.py          # followers planning to the squad waypoint themselves
python3 -I followers.py       # followers' still frames under a standing leader
python3 -I foltask.py         # still frames by bCombat task, followers and leaders
python3 -I fps60.py           # onsets, survival and tick lock at 60 fps beside 30 fps
python3 -I fps60_checks.py    # clock check, power, tests with missions as the unit, lag at the end
python3 -I fps60_footprint.py # followers planning to the waypoint; the 30 fps lock by mission
```

The other scripts (`explore1.py`, `hazard2.py`, `catchup.py`, `lagafter.py`, `onset.py`, `elig.py`, `destchange.py`, `sentinel.py`, `fsent.py`, `wptrans.py`, `restart_split.py`, `m1rate.py`, `detach.py`, `ticks_est.py`, `maint.py`, `maint2.py`, `phase.py`) are earlier explorations kept for completeness. Some are imported by the ones above.

Definitions are in `episodes.py`. A free stand is a run of observer frames in which the squad's leader is below 0.3 m/s, has no bCombat task and has a valid expected destination more than 25 m away. The leader is approximated as the squad's lowest living uid. Stands count from 20 s into the mission. Duration is the first frame that no longer qualifies minus the first frame, which reproduces the baseline's leader-stall counts.
