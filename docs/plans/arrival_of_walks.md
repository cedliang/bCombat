# The last metre of a walk to cover

**Status:** built behind `bcombat_dev_body`, under test. Follows [where a hop leaves the soldier](landing_of_hops.md), which found that a soldier who *walks* to his cover (`doMove`, no hop) ends in the open far more often than one who hops.

## What stops him

[walk_watch.sqf](../research/probes/moving_start/fights/walk_watch.sqf) records the last 3 m of every walk ten times a second, the frame in which bCombat gives its STOP, and the 10 s after it. 24 ambush missions, dev feature off, 90 walks that end within a metre of the spot and hold.

- **bCombat's own arrival test stops him, on the way.** In 83 of the 90 Arma's MOVE still ran as the STOP was given, 0.90 m before the spot, at 1.4 m/s. Within a metre he counts as arrived whether the cover hides him or not. In five Arma had ended the move, in two an engine ATTACK lay over it.
- **He never closes the rest.** He glides 0.07 m (median) and stays: 0.73 m short a second later, 0.66 m after nine.
- **So he stays in the open.** The middle is open in 72% at the STOP, 61% a second later and 57% after five. The spot is hidden in all 90. Of the 65 who were open, 12 were ever hidden in the 10 s that follow.
- **Farther than a metre** he counts as arrived once the cover hides his middle. Those 57 are open in 2% at the STOP. A shoulder is open in 70% then and 21% a second later, because they come in faster and glide 0.3 m. They are left as they are.

## Waiting for him does not help

**Arma ends the move itself up to a metre before its goal.** Plain Arma, [walk_end.sqf](../research/probes/moving_start/start/walk_end.sqf), soldiers sent 5 to 9 m by `doMove`:

- The MOVE ends 0.5 to 1.0 m before the point, and most then rest 0.4 to 0.8 m short. So the condition as it was proposed, not to accept him within a metre while he is open, would only have him stopped by Arma in place of bCombat.
- **A new `doMove` to a point less than 1.8 m from him ends at once.** One to 0.4, 0.6 or 0.8 m past the spot changed little.
- **One to 1.2 m past the spot carries him there.** 60 of 60 passed the spot, and Arma ended the move 0.2 to 0.8 m behind it.
- **A `doFollow` in that metre looks like an end of the move:** the command is gone, as after an arrival. But Arma ends its own move only within a metre of the goal. Gone while he is farther off, somebody took it.

## The change

A soldier who comes within a metre of the spot by `doMove`, is open there to the threat his cover was chosen for, a shoulder at 0.6 m, and whose spot is hidden from it, is sent on once: `doMove` to 1.2 m past the spot (at least 1.85 m from him), if the ground there is free and the cover still hides him 0.6 m past the spot, 1.2 m if he runs. He stops, by the same STOP as before, as soon as both shoulders are hidden.

- **The bound.** He also stops, and holds where he is as he did before, when Arma has ended the move, when he has come no 0.2 m nearer to that goal for 1 s, or after 2 s in all.
- **Orders.** All checks of the walk go on on every pass: a MOVE elsewhere, a STOP, a lock, an ATTACK or a changed waypoint ends it as before. A command that is gone while he is more than 1.3 m from the goal counts as an order: the walk is given up without a command of bCombat's.
- **Not:** voluntary walks and positions, a `moveTo` under an engine ATTACK, a hop that breaks off within a metre, a walk that Arma ends before bCombat has looked (it looks every 0.1 s).
- **Cost:** once a walk, six rays and one collection of the obstacles within 3 m. Then two rays every 0.1 s for less than a second.
- `bcombat_cover_step_on` takes the part out. With the dev feature off the question is answered with no before any ray.

## Criteria, written before the panel

First look, 12 missions, 19 walks: a second after the hold a shoulder open in 7 of 9 who stopped and 0 of 7 who were sent on, 0.7 s from the last metre to the hold. The arms work and nothing else can be read from it.

**Panel:** 120 fresh ambush missions, a third each of the halted squad at 80 and 40 m and the walking squad at 80 m. The dev feature is on in every squad, the part in every second one. **Only the walks in which the mod says "go on" are compared,** asked in both arms, as with the last stride of the hop. 1.6 a mission, about 190. The size is fixed. Intervals 95%, whole squads drawn.

- **It does its job if** the share with a shoulder open a second after the hold falls by at least half.
- **It stays behind the switch if** it does its job, he holds on average at most 1.5 s later, the share who never hold is at most 10 points higher, hits in 20 s are not higher with an interval above zero, and dead after 20 s are at most 10 points higher.
- **It is a gain in fights only if** hits in 20 s are lower with an interval below zero and dead after 20 s are not higher.
- **It goes out if** a condition for staying fails, or if he fires fewer rounds in 20 s with an interval below zero and hits are not lower.
- Both hold and hits count from the moment the mod is asked. The middle, the enemies who see him and the metres past the spot are reported beside them.

**One block of 24 against 24:** 48 missions, both villages and broken ground, every squad draws its arm. Squads of one fight meet the same enemies, so a man saved in one could in principle change another's hits. With about one such walk a fight that is far below what can be seen. The open share must fall by half there too. Hits are reported and decide nothing: some 50 walks are too few.
