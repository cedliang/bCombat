# Handoff: framework compatibility

For the agent who takes over [the report](../../framework_compatibility.md). Written 23 December 2026 before the host shut down. The work was source reading only. No Arma server was started, so there is no raw output to recount: check the cited lines instead.

## Where it stands

- **Question.** Where do Antistasi Ultimate, ACE3, ZEN and CBA conflict with what bCombat does to infantry, and what do they make of a planning helper that lives a few frames?
- **Answer.** Nine conflicts, ranked. First: bCombat's hop brake plays over Antistasi's hands-up move. Second: an ACE flashbang on a suppressed soldier lowers his skill baseline for good. The rest are smaller.
- **Planner.** Do not make a `createAgent` helper on a headless client until it is known whether the enemy AI on other machines learns an unseen soldier's position from it. The third choice does not exist.
- **How sure.** The code paths of the first two are certain. What is seen in play is inferred for all nine. Nothing has been run.
- **Sections.** All sections of the report are complete as source reading. Its state stays Untested.

## Results

There is no frame rate to give: none of these is a run of mine.

| Claim | Evidence | Trust |
| --- | --- | --- |
| Zone capture surrenders soldiers who are still fighting, and the hands-up move is played once | Antistasi `core/functions/Base/fn_markerChange.sqf:64-65`, `core/functions/AI/fn_surrenderAction.sqf:22-33`; a search of the source for `AmovPercMstpSsurWnonDnon` finds no replay | Read in code |
| The hop brake plays on a captive | bCombat master `hop.sqf:924-927,935,1024-1032,1052-1060`, `task.sqf:1616` | Read in code |
| The hands-up pose is lost in play | Follows from the two rows above and `lean.sqf:25` | Inferred. No control exists for the pose without bCombat |
| ACE's flashbang ratchets the skill baseline down | ACE `addons/grenades/functions/fnc_flashbangExplosionEH.sqf:42-65`; bCombat `suppression.sqf:893-930`, `maintenance.sqf:236-241`. 0.5 becomes 0.34, 0.20 and 0.10 at suppression 25, 50 and 75, computed from the formula with native suppression 0 | Code certain, result is arithmetic |
| Restore re-enables locks set by others | `unit.sqf:19-33` | Read in code, effect inferred |
| Captives are never revealed or investigated by bCombat, so undercover holds | `geometry.sqf:422-438`, `predicates.sqf:242-247` | Read in code. The engine's own spotting is not covered |
| ACE and ZEN add objects to Zeus only on the server and only if switched on | ACE `addons/zeus/XEH_preInit.sqf:9-18`, ZEN `addons/common/XEH_postInit.sqf:372-427` | Read in code |
| A headless client's `createAgent` planner is unhidden on the server in 151 of 151 frames, and an enemy there lists it in `targets` | 40 requests per arm at 62 frames a second. Measured by the contributor on `claude/route_planner_agent`, probe `probe_planner_hc.sqf` at `915e9da` | Not mine. I read their report, not their raw output. Shared machine |
| `calculatePath` given `VirtualMan_F` returns a hidden `C_man_1` | 60 requests per class, `probe_planner.sqf`, same branch and machine | Not mine, as above |

### Corrections

My first report, `df74083`, and the summary I sent with it said things that were wrong. The report is corrected.

- **Planner verdict.** It said no choice shows anything and that headless clients make the agent safer. That looked only at Zeus and init handlers. For enemy AI on other machines a headless client is the bad case. My own text already said that hiding is local.
- **Third choice.** It predicted a logic-side planner on one machine with no init handlers. The measurement shows a civilian, plus the class's `Init` handlers.
- **Hop check.** It said every frame. The check runs every 0.08 s, and the cover task can end the hop first.
- **The guard.** It was presented as the fix. It leaves a gap of up to 0.08 s, and its test assertion reads the predicate only.
- **Surrender probe.** The first design had no control and left out the loadout strip that Antistasi does in the same script.
- **ACE flashbang.** The first reading listed only its AI locks and missed its skill writes.

## Dead ends

- **`AIreactOnKill` as a way into the surrender conflict.** It surrenders only soldiers who are `fleeing`, and bCombat has already ended their hop. Only the zone capture path meets a running hop.
- **ACE's own surrender.** It replays its pose on `AnimChanged`, so the brake does not matter there.
- **Native lean over a surrender.** The lean exit is deferred while `ANIM` is locked.
- **Deferring `restore_ai_state` while captive.** It can leave `MOVE` off for good.
- **Skipping only the baseline adoption during a flash.** bCombat would write the full skill back, and ACE would multiply that by 50.
- **Reading the type table out of the server binary.** The strings show the presets' classes, not what happens to a class name. The probe settled it.
- **Antistasi's `targets` query as a leak.** It passes the enemy sides, and logic is not one.

## What cost you time

- On this host `grep` is an alias of ugrep and `ls` is aliased. Use `/usr/bin/grep` and `command ls`, and quote every `--include='*.sqf'` in zsh. `tmp/g.sh DIR pattern` in the worktree wraps this.
- CBA runs `InitPost` one frame after creation for objects made after the mission start, so a handler that sets skills "at spawn" can land on either side of it.
- An init handler list tells what mods do to a helper. It says nothing about what engine AI does. Ask both.
- `hemtt utils pbo extract` takes paths relative to the PBO prefix, with backslashes.
- An agent isolated in a worktree cannot run git in another one. Files there can be read by absolute path.

## Runs

- **Finished:** none. Tier 1 and `python3 tools/run_tests.py self-test` passed on `a2850f5`.
- **Started and not finished:** none.
- **Planned, never run.** The scenes and arms are in the report under [Runs to schedule](../../framework_compatibility.md#runs-to-schedule). The minutes are guesses, as I ran nothing.

| Run | Command | Queue kind | Minutes |
| --- | --- | --- | --- |
| 1a. Hop guard | `python3 tools/run_tests.py -k c3_hop_guards --repeat 3` on the branch | Ordinary filtered test | About 10 |
| 1b. Whole suite | `python3 tools/run_tests.py --hc -j auto` on the branch | Full suite | As usual for a suite |
| 2. Surrender during a hop | Probe to be written: three arms, 10 repeats, master and branch | Probe | About 15 a build |
| 3. Standing post under fire | Probe to be written, 10 repeats, master | Probe | About 10 |
| 4. Flashbang ratchet | Probe to be written, no ACE needed, 5 repeats, master | Probe | About 10 |
| 5. Planner and an unseen soldier | `probe_planner_reveal.sqf`, owned by `claude/route_planner_agent` | Probe with a headless client | See that branch's handoff |
| 6. Order of the skill snapshot | Probe to be written, 10 repeats, master | Probe | About 5 |

## The remaining plan

1. Recheck the lines of conflicts 1 and 2 on both sides.
2. Write and run the surrender probe (2) with its control arm.
   - The control does not reach the hands-up pose: fix the scene. If it never does, drop conflict 1 and the guard.
   - The control does and the hopping soldier on master does not: conflict 1 is real. Go on to the branch.
   - The branch then fails too: end the hop from `hop_tick` as soon as the soldier is captive, and repeat.
   - Master matches the control: drop the guard `a2850f5`.
3. Only if the guard stays, run 1a and 1b. Make the test look at `animationState`, not just the predicate.
4. Run the flashbang ratchet (4). If the baseline falls to about 0.20, plan the guard that skips the skill write during a flash, with a test. If it returns to 0.5, drop conflict 2.
5. Run 3. If a sample reads `PRONE`, plan a guard on a strong `unitPos`.
6. Take the result of run 5 into the planner table. If the enemy learns of an unseen soldier, or the entry outlasts the planner, rule out `createAgent` for soldiers the server does not own.
7. Give the maintainer the evening checklist, which can run at any time.

## Where I would doubt this work

- **Weakest inference.** That the hands-up pose holds when bCombat does nothing. Antistasi plays it on a man with a rifle, then strips him to his uniform in the same script. The control arm of run 2 breaks or confirms it.
- **The guard itself.** Captives whom nobody has posed now run out their queued strides instead of braking. Watch for a captive who slides or runs on for a stride or two.
- **The engine's part of undercover.** I checked what bCombat reveals. I did not check whether a squad that bCombat makes more alert spots or remembers a player sooner through the engine.
- **Line numbers.** Conflicts 1 and 2 were read twice. The Antistasi lines of 4 and 6 to 9 and of the infantry and locality tables were read once.
- **Versions.** The maintainer's server may run other versions than the tags read here. ZEN's tag is from August 2024. The planner contributor read ACE `2326e94`, ZEN `9aecbe4` and CBA `e32ef10`.
- **Not searched.** Antistasi's mission files for presence triggers, and the callers of `fn_spawnGroup` for sleeps before the skill is set.

## State

- **Branch** `claude/framework_compatibility`, from `d7e1241`. The tip is the commit that adds this file, or a later one. No other branches.
- **Commits.** `a2850f5` is the guard and its assertion, not run, and can be dropped on its own. Everything else is documentation.
- **Worktree** `/home/ced/Projects/bCombat/.claude/worktrees/agent-a8fb29efb9ffe7ea6`, clean. Its ignored `tmp/` holds what I read:

| Path under `tmp/` | What | Revision |
| --- | --- | --- |
| `ext/antistasi_ultimate` | Antistasi Ultimate v13.4.1 | `aeb786f733185330d61de1db6c025707750dfaa6`; `origin/unstable` `7beb0356` fetched too |
| `ext/ace3` | ACE3 v3.21.4 | `5cac0697a6020b42d649eae9df906f28a3b47ad1` |
| `ext/zen` | ZEN v1.15.1 | `93bfb226afe3c55993132b1c487985343c291176` |
| `ext/cba` | CBA v3.20.0 | `c17fa019995a469a60087249bbab6af9d162f539` |
| `game` | Configs from the test volume, derapified (`*.cpp`) | The installed server, 14 December 2026 |

- The clones are blobless: opening a file at another revision fetches it from the network.
- Nothing I need is under `/tmp`, and I have no containers or waiting runs.
