# When Arma looks again

[Research index](README.md) · Complete, 26 December 2026 · Arma 3 2.22.154089, Linux dedicated server, 60 frames a second · bCombat switched off · [Replay](probes/sight_retest/README.md)

## Question

A soldier who leaned out of a corner towards an enemy 60 m away, with a line that `checkVisibility` calls free, often did not see him for ten seconds and more, and saw him at once in other lanes. What decides when Arma tests a soldier's sight again, and can a script know the moment or bring it about?

## Answer

**Beyond 50 m Arma tests again whether a soldier can see a man when**

> seconds since the last test + 10 × metres moved since then ≥ 20

where the metres are how far the soldier is from where he was at the last test, plus the same for the other man. Within 50 m he is tested at once. Until the next test the last result stands, both ways.

| What was tried | Seconds from coming out until he is seen |
| --- | --- |
| Hidden 3 s, then put 0.65, 0.95, 1.45, 1.95 m from the hidden place | 10.6, 7.6, 2.6, at once |
| Hidden 3, 10, 12, 14 s, then put 0.65 m away | 10.6, 3.7, 1.7, at once |
| The same at 15, 30, 40, 48 m | At once |
| The same at 52, 56, 90, 120, 180 m | 10.7 to 10.8 |
| At rest, from one test to the next | 20.1 to 20.3 |

The table is one cell of two lanes a line, alike to 0.2 s. The product fits every cell to 0.4 s.

**What is measured** is a point over his feet, at the height of his `aimPos`. A change of pose counts by how far that point moves:

| Pose | Metres | Seconds it takes off |
| --- | --- | --- |
| Kneeling lean to the right, to the left | 0.25, 0.30 | 2.5, 3 |
| Up or down between standing and kneeling | 0.45 | 4.5 |
| Kneeling to prone | 0.71 | 7 |
| The enemy kneels down, leans | 0.45 | 4.5 |
| The enemy lies down | 1.17 | 12 |

Way that leads back does not count: a man who goes to and fro and ends where he was is not tested sooner.

**An enemy who fires is seen at once** if the line is free. One who walks 2 m is seen at once, 1 m after 0.6 s.

**Nothing a script gives him brings the test about.** No effect in two lanes each: `reveal`, `forgetTarget` and `reveal`, `doTarget`, `doWatch`, `CHECKVISIBLE`, `TARGET` and `AUTOTARGET` off and on, simulation off and on, a new group, spotting skills at 0.1 or 1, a turn, a shot of his own.

**A man he is only told of** is tested for the first time 2 to 4 s after he is told. From then on the rule holds.

## What it means

- `checkVisibility` = 1 does not say that he will see and fire. Beyond 50 m a soldier who comes out little and soon after he hid stays blind: a lean 3 s after the last test takes 14 s. The benchmarks show such men as passive, with a free line.
- A "current" sight in `targetKnowledge` (seen in this moment) can be stale by up to 20 s. A man who has gone 0.65 m back behind a wall goes on counting as seeing for up to 13.5 s. Code that takes the age of the last sighting for a sign that he sees someone now is wrong there.
- The clock can be kept from outside. The last test is known when his sight is renewed, and his own movement and the time do the rest. The enemy's movement is not known to him and must not be used. It only makes the test come sooner. The [corner routine](../plans/corner_routine.md) keeps such a clock and comes out when a test is due.
- Larger displacement is worth more than time: one step of 0.65 to 0.75 m is 7 s, a lean 3 s. A man who changes his place by 2 m is always tested anew.

## Limits

One enemy, both men kneeling or standing on flat ground, daylight, a server without clients. Not tried: vehicles, optics, night, several enemies at once, a Headless Client. How the test itself is spread over frames was not looked at. Whether it is the same clock for `knowsAbout` to rise was not looked at.
