# Cover while a squad has no leader

State: prototype on `claude/leaderless_cover`, cut from `claude/sweep_and_routes` (`9d67a09`). Experimental. The maintainer decides whether it merges. Switch: `bcombat_leaderless_cover` in [task.sqf](../../addons/main/lib/task.sqf), a script variable without a CBA setting.

## The problem

When a leader dies, Arma names the next one after 1 to 30 s. Until then [no man of the squad takes `doMove`, `doStop` or `doFollow`](../research/leaderless_squad.md), and the order is lost for good. A soldier under fire who is told to take cover in that time either runs on after the dead man's formation slot, or hops into cover and is dragged out of it again, because the `doStop` that should hold him there does nothing. bCombat notes a hold that does not exist.

## What it does

| Step | With the switch on |
| --- | --- |
| Detection | `bcombat_fnc_is_leaderless`: the squad's leader is dead, the test the hand-back already used. It uses nothing else about the death, neither the place nor who did it. Squads of a player are left out, also while the player is dead |
| Way to cover | Direct hops only, up to three in a row. A running man is braked first. The rule that keeps a follower behind a leader who is himself moving to cover is lifted, as the leader is dead. No `doMove`, and no `moveTo` for a free man, who ignores it. Under an engine ATTACK the `moveTo` of before stays |
| Hold | `forceSpeed 0.01` on arrival, through `bcombat_fnc_cover_lock` ([owner.sqf](../../addons/main/lib/owner.sqf)), and once `setDestination` onto his own spot |
| No hop possible | The cover move is given up at once instead of after 10 s. He keeps moving as Arma has him move |

**Which snapshot, and why.** The cap uses `bcombat_cover_pause`, the snapshot of the pause in cover. It is the one that belongs to the claim: every way a claim ends already gives it back, and it already restores a man who returns from another machine. The lock stores the speed that lay beneath bCombat's own running actions, so a mission's cap comes back and not the 20 of a hop.

**Release.** `bcombat_fnc_cover_lock_review` looks every 0.2 s and with every hand-back.

| What happens | Then |
| --- | --- |
| Arma names a leader | Value 1: the lock becomes the ordinary STOP of a hold, which then ends by its own rules. Value 2: he rejoins at once |
| A player leads | The cap goes and nothing is ordered. His Move, Stop or return to formation in the same second stands |
| The new leader or a mission orders him elsewhere | Released, the order stands |
| A mission caps his speed, switches his movement or animation off, takes him out of scope | Released. The mission's cap or lock stays |
| A grenade lands near him | Released |
| A better cover | The next hop starts from under the lock |
| His hold time ends while nobody leads | He stays. Released, he would walk towards the dead man |
| He changes machine, dies, or the switch goes off | Nothing is left on him |

**Not built**: naming a leader, joining him to another group, any waypoint or squad order.

## Alternatives

Locks tried on a man who had hopped into cover under a dead leader ([lock.sqf](../research/probes/leaderless_cover/lock.sqf), a server at 60 and 30 and a client):

| Lock | Stayed within 1 m | Turned to a man at his side and fired |
| --- | --- | --- |
| None | 2 of 17 | yes |
| `PATH` off | 17 of 17 | yes |
| `forceSpeed 0` | 16 of 16 | yes |
| `forceSpeed 0.01` | 15 of 15 | yes |
| `MOVE` off | 15 of 15 | **0 of 15 turn or fire. This is the reason not to use that lock anywhere** |

`PATH` is a lock missions use themselves, and one flag cannot tell whose it is. `forceSpeed 0` is the value of the short fire pause. So 0.01.

**The jump back.** With any of these locks Arma can still set a man back on the path he had before his hop, 8 to 14 m in one frame, as soon as MOVE is his again. With a leader the `doStop` replaces that path. Tried just before MOVE comes back, 24 hops each ([snap_fix.sqf](../research/probes/leaderless_cover/snap_fix.sqf), 60 frames a second): nothing 9 jumped, `setPosASL` in place 23, `LEADER PLANNED` 9, `FORMATION PLANNED` 10, MOVE a second later 16, `setDestination` with `DoNotPlan` **0**. Arma plans his formation slot again within a second, so the call does not hold him. The cap does.

## Criteria for the fights, written before the runs

The scene is the first contact of nine walking squads of six with three ambushers each, at the shipped burst of 1.5 s, one fresh mission a wave, 40 s ([fights](../research/probes/leaderless_cover/fights/fight.sqf)). In every mission three squads have the new path and six are two copies of the reference. The reference is the same build with `bcombat_fnc_cover_unled` false for its soldiers.

The effect is expected **at 80 m only**: 23% and 21% of the cover moves there (YELLOW and RED) are asked for under a dead leader, against 2% at 200 m and 3% in the 24 against 24. Those two are checks that nothing gets worse.

Runs: 80 m YELLOW at 60 frames a second, 64 missions, for value 1 and again for value 2. 80 m RED at 30, 48 missions, value 1. 200 m YELLOW at 60, 32 missions. 24 against 24, base against branch and base against itself. 80 m with leaders who cannot be hurt, 16 missions.

1. **Lives decide.** Deaths while a squad has no leader and in the 5 s after, per squad whose leader fell, both 80 m runs of value 1 together. *Fewer*: the 90% interval of the difference lies below 0. *No worse*: it reaches no higher than +0.15. *Worse*: it lies above 0.
2. Then ambushers killed, then seconds in an ambusher's view. The interval of the kills must not lie below 0.
3. The lock must do its job: of the men noted as holding under a dead leader and alive 5 s later, at least 80% are still held at the spot.
4. On by default only if 1 is fewer or no worse, and 2 and 3 hold. Otherwise the recommendation is off.
5. Value 1 unless value 2 is clearly better in 1: it leaves the hold to the rules of every other hold.
6. "Past the man ahead" and "braked" are counted apart, each with the deaths within 5 s, beside the reference's men refused for the same reason.
7. 200 m and 24 against 24: deaths in the whole fight must not lie wholly above 0 beyond what the reference differs from itself.
8. Leaders who cannot be hurt: the new path must run 0 times.

**Added after the planned runs of value 1 and before the next one.** Both 80 m runs together meet 1 to 3. In the 48 RED missions alone, though, deaths in the whole fight lie above the reference, +0.31 (+0.02 to +0.59), while in the 64 YELLOW ones they lie below it, -0.34 (-0.61 to -0.07). So the RED run is repeated with 48 fresh missions, 100 to 147, at the same settings. If the whole-fight deaths of the repeat again lie wholly above 0, the switch is recommended off. If they do not, both RED runs are reported together and the doubt is stated.

**Added after the 200 m run and before the next one.** The deaths meet criterion 7 there, +0.28 (-0.31 to +0.84). The kills do not look equal, 0.84 against 1.45 a squad, -0.60 (-0.93 to -0.24), with only 25 squads on the new path and 21 holds among them. So 200 m gets 64 fresh missions, 100 to 163. If the kills after the leader's fall again lie wholly below 0, the switch is recommended off. The reader now also splits deaths and kills at the first leader's fall. Before it the arms are the same, so a difference there is chance.

## Evidence

To follow.
