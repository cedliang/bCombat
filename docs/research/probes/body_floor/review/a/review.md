# Independent replay of A at b05f777

`python3 docs/research/probes/body_floor/a/run.py` ran two fresh plain VR servers on 2.22.154089. I parsed the samples again by cap, state and soldier index and checked all three generated tables against the originals. All three matched byte for byte. [Cell comparison](comparison.tsv) covers 124/124 cells.

| Figure | Replay | Verdict |
| --- | --- | --- |
| Server rate, requested 30 / 60 | 663 frames in 22.030 s and 1,314 in 21.179 s, giving 30.10 / 62.04 fps | Comparable, both 0.02 fps below the rounded original rates |
| Filtered graph, each cap | 62 of 5,575 classes, 452 declarations comprising 368 interpolateTo and 84 connectTo, 448 distinct triples, 14 self-links | Reproduced |
| Raised prone to raised forward run | Both kneeling and upright paths have two interpolateTo links via the corresponding rise clip. Zero direct links to the two raised runs | Reproduced in this graph |
| Prone sprint connector | interpolateTo first clip, connectTo second, interpolateTo upright raised evasive | Reproduced in this graph |
| Local reads, each cap | 992/992 valid, 16 distinct indices per state. Zero missing, duplicate, remote or malformed rows | Reproduced |
| Duration rule, each cap | 51 positive speeds and 11 negative speeds. Largest absolute difference 0.00000403 s or less, zero over 0.0001 s | Reproduced |
| Prone to kneeling / upright | 1.01235 / 1.65432 s | Reproduced |
| Prone sprint clips | 1 / 10 s | Reproduced |
| Raised upright / kneeling run | 1.46083 / 1.66667 s | Reproduced |
| Stationary fields | 1e-10 s in six states, including injured prone, 96/992 per cap | Reproduced |

Each duration had identical minimum, median and maximum across 16/16 reads per state per cap. Both probes passed with zero harness script diagnostics. Both logs had a content notice and two unrelated animation loop warnings before the probe began.

The probe reused 16 MOVE-disabled riflemen in configuration order and only read the third metadata field when the current animation matched the requested state. At each cap I counted 45 distinct values. Substituting the previous state's value would fail 896 of 976 comparisons at the same tolerance. The other 80 cannot distinguish a stale value by duration alone.

These are metadata reads from forced states. The 0.32 s polling window has no logged sample timestamps. Source pose, natural path choice, completion, motion and time saved remain unmeasured. A timed movement claim needs a settled start, an order and observations through the actual transition and distance crossings.
