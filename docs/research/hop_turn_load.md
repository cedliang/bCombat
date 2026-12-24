# The turn before a direct hop beside an uneven load

[Research queue](README.md) · Last updated 24 December 2026 · Tested ref `00bf89f` · [Probe](probes/sweep_and_routes/README.md#the-turn-before-a-hop)

## Answer

**At 60 frames a second a soldier's turn takes half as long again when every second frame is held up**, although the average frame is no longer: 0.35 s becomes 0.53 to 0.57 s. On a server without a frame cap the same load costs nothing. Measured only, nothing changed.

## Question

Before a run each frame turns `300° × min(time since the last turn, diag_deltaTime, 0.05 s)` (`hop.sqf:661`). `diag_deltaTime` reports the frame before. Beside an uneven load it often reads less than the time that has really passed, and the turn loses the difference. How much?

## Results

`bench_hop` `long_turn` (90, 179 and −179 degrees), 12 hops a load, loads in mixed order. The turn is the time to the first animation request.

| Machine | Every second frame held up | Average frame | Frames in which the field reads short | Turn, mean |
| --- | --- | --- | --- | --- |
| Capped at 60, two runs | not | 16.1 ms | 0% | 0.354, 0.350 s |
| | 12 ms | 16.1 ms | 50% | **0.532, 0.567 s** |
| | 30 ms | 23.4 ms | 50% | 0.431, 0.431 s |
| No cap, one run | not | 1.1 ms | 43% | 0.384 s |
| | 12 ms | 6.9 ms | 28% | 0.344 s |
| | 30 ms | 15.8 ms | 17% | 0.350 s |

## Implications

- The mechanism is confirmed at 60. The regular load is a worst case. A real server's uneven frames are irregular, and the loss there lies between the rows.
- What it costs a soldier is up to 0.2 s before a dash to cover that needs a long turn. The time since the last turn alone, still capped at 0.05 s, would pace it. Whether that turns too far after a long frame was not tested.
