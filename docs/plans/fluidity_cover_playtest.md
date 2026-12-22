# Movement and successive cover

Private evaluation of `codex/fluidity_cover_playtest` · Gameplay `f65a95a` · Control `5f6d839` · Superseded by the [combined build merged in `8b239cc`](voluntary_positioning_synthesis.md#integration-on-master)

Load the playtest kit’s `@bCombat` alongside CBA_A3 in Arma 3 2.22 or later. Unload other bCombat copies and use the same PBO on each machine that owns AI. The file is unsigned. The version banner is unchanged.

Both experiments are active by default. Leave **Halt Cover**, **Reactive Cover Under Fire**, **Direct Cover Hops** and **Initiative in Lulls** enabled. Turning off initiative disables other voluntary actions too. For a clean comparison, use the standalone branches or unchanged master on separate launches.

## Three scenes to try

1. Give an AI-led squad a long MOVE past a wall in COMBAT. Watch the last two followers as the leader pauses to shoot. Do they catch up smoothly, or do brief repeated stops stand out? Turn the waypoint across the original route while they are moving. Try YELLOW and RED.
2. Let a soldier see an opponent before taking shelter behind a tall fence. Provide a solid low barrier a few metres to one side. As the pressure eases, watch for renewed sight or fire. Look at the exposed shoulders and chest. Then try a second obstructed angle. Repeat with a working first position that should be worth keeping.
3. Watch a soldier in the second position as the leader resumes the advance. Edit the squad waypoint or give the soldier a personal Move. Watch the body and the later turn, including after fire resumes. A correct destination in the overlay alone cannot show that the soldier followed the order.

Useful observations include terrain, combat mode, whether the leader was moving or holding, when a new order arrived, and any repeated interruption, lost firing position or delay. Compare real damage and return fire. The controlled fence benchmark uses a passive opponent.

PBO SHA-256 `4ffeca520a40f50da554319f332d176fd6e591e4b5cc9e22e5ab7650518752c5`

## Evaluation record

The maintainer authorised a combined playtest only. The branch joins [formation renewal](movement_fluidity.md) at `7596316` and [successive positions](successive_cover.md) at `635fa43` on master `5f6d839`. The base differs from `0aa4540` only in documentation. The two changes to the predicates, command inventory and harness registrations survived intact. Only the README and changelog conflicted. There are no further gameplay changes.

HEMTT check and unbinarised build and the harness self-test passed. Dedicated run `9846e112` with HC and six workers passed 86/86, including locality, with no skips or script diagnostics. Earlier intermittent failures remain in the individual records.

The extra check `fc564bf7` passed three fresh copies each of the formation and successive-cover tests. A temporary extension installed successive claims on a follower otherwise eligible for formation renewal. It checked exclusion during transfer and at the second hold, original expiry, release, renewed suppression and the ordinary hand-back pass. A separate real STOP on a simulated second hold went through task_rejoin on a waypoint edit. The first probe incorrectly issued a real STOP while only clearing bookkeeping on release. It failed three times and was corrected in the fixture. The separate cover test exercises real travel. A live multi-member sequence across the entire transition still needs playtesting.

## Paired sanity checks

With the harness at `f65a95a`, run the command below, then repeat with `--head 5f6d839` for the same-build control. The local analyzer review is in `tmp/combined/review.md`.

```sh
python3 tools/run_tests.py ab --base 5f6d839 --head f65a95a -k bench_stride,bench_successive_cover --scenario stride_pause,fence_yellow,fence_red --repeat 2 -j 6
```

Runs `ab1-76578f693dc3` and control `ab1-c723912f0fe8` had comparable coverage and compatible controls for 73/73 metrics. The mounted candidate PBO matched the full suite. These short VR runs on a shared host give leads for playtesting.

- During the approach, at least four soldiers advanced together in 18.3% of samples on master and 17.1% combined across eight squads per build. The two repeat changes had opposite signs. The same-build average changed by 2.1 percentage points. Renewals rose from 27.9 to 59.6 per squad. All eight leaders retained the edited plan on each build. Mean eastward progress after the edit rose from 31.1 to 38.0 m. Watch interrupted strides. The standalone overlap gain remains unconfirmed here.
- In the three blind fence scenes per repeat, fresh sight returned in 6/6 YELLOW and 3/6 RED assignments versus zero in both master groups. Of those 12 combined assignments only one had a hit with a clear view at a hold and two or more torso points screened. The opponent held fire and damage was off.
- Both builds displayed the intended destination in 12/12 route or personal-order controls. Average progress toward it fell from 41.3 to 35.2 m in YELLOW and from 42.1 to 36.9 m in RED. Check actual travel and whether any delay earns its cost.
