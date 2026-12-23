# Answer close fire: shoot back before running for cover

[Roadmap](../decision_roadmap.md) · [Research](../research/close_contact.md) · 24 December 2026 · Base `883316b` · Work `claude/close_contact` · Prototype, off by default · In measurement

## Decision and scope

At 80 m a bCombat squad kills one fewer of three ambushers than the same squad under Arma's own handling, and loses 0.27 more men a soldier. The [close-contact study](../research/close_contact.md) took bCombat apart and found one mechanism with two hands. In the first ten seconds bCombat takes the soldier off a shot he already has: it runs him to a barrier 5 m away, or it lays him flat. Take away either, and the other takes its place. Take away both, and the whole gap is gone.

So the prototype changes one decision. **A soldier who is shot at from close by, and has the enemy in view, weighs that shot against leaving it.** It goes behind a setting, `bcombat_allow_answer_fire`, *Experimental: Answer Close Fire*, off by default. With it off, bCombat behaves as before.

Out of scope: any rule for the squad, any change of default, the choice among covers, the hold at cover, the walk itself.

## Evidence before implementation

From 320 one-wave missions at 80 m, 30 and 60 fps, differences from shipped with the standard error.

| Squad | Kills of 3 | Deaths a soldier | First round after (median, s) |
| --- | --- | --- | --- |
| Shipped | 1.78 | 0.60 | 6.7 |
| Never runs to cover | +0.45 ±0.15 | −0.06 ±0.04 | 3.4 |
| Gets no stance orders | −0.22 ±0.15 | −0.01 ±0.04 | 4.8 |
| **Neither** | **+0.86 ±0.15** | **−0.26 ±0.05** | 2.4 |
| Arma's handling | +1.02 ±0.07 | −0.27 ±0.02 | 2.8 |

- **What each second is worth** (seconds 0 to 10). On one knee with the enemy in view: 1.7 rounds and 0.13 hits taken a second. On the run: 0.02 rounds and 0.30 hits. Lying in the open: 1.4 rounds and 0.26 hits.
- **71% of the runs that begin in the first two seconds begin before he has found the shooter.** In 96% of the cases he finds him within two seconds of the first close round.
- **Suppression is still low then:** 14 in the median between seconds 3 and 5, under 60 for 93%.
- **A hit does not change the sum.** Of soldiers hit in the first ten seconds, 63% are dead ten seconds later in the shipped squads, 68% where nobody runs, 54% in Arma's.

## Design

`bcombat_fnc_cover_choose` compares staying behind present cover, carrying on, pressing on and running to a cover. Pressing on has no value from a shot in hand, only from an advance. Halt Cover already knows such a value: a soldier with a working opening weighs a move against it (`bcombat_fnc_halt_choice`). The reaction to fire gets the same kind of option.

- **The option "answer"** is worth 80, times a closeness that is 1 up to 100 m and falls to 0 at 150 m, less the pressure (`suppression × (0.4 − 0.2 × boldness) × 0.4`, the price that Fight From Cover puts on a rise). A low wall he can duck behind where he stands is worth 65, full cover 75, so the shot wins over a run and over ducking, and loses to full cover under pressure.
- **It exists only while the shot does.** He has found an enemy himself within the usual memory, sees that place from his present stance, his muzzle is clear of a wall, no comrade blocks his line, his weapon works and has rounds, he may open fire, and his suppression is at most 60. The distance is to the place he believes the enemy to be.
- **The first look.** After 15 s without a close round or a hit, the next one gives him 2 s to find the shooter. Until he has found anybody, the place where the rounds seem to come from stands in for the enemy, with its distance. After 2 s without a finding the old decision returns.
- **He does not lie down for the round either.** Where `bcombat_fnc_stance_set` would lay a standing or kneeling soldier flat, it asks for one knee while the shot, judged from one knee, is worth anything. One who already lies stays down.
- **When it ends,** nothing is undone. The next close round is decided as today: he runs to cover, ducks or goes flat.
- **Commands: none of its own.** The caller gets the same answer as for pressing on, which leaves the existing return fire free to act. State: `bcombat_answer_last` and `bcombat_answer_until`, cleared by `suppression_reset`.

### Functions touched

| File | Function | Change |
| --- | --- | --- |
| `lib/utility.sqf` | `bcombat_fnc_answer_note`, `bcombat_fnc_answer_worth`, `bcombat_fnc_answer_stays` | New |
| | `bcombat_fnc_cover_choose` | Offers the option |
| `lib/cover.sqf` | `bcombat_fnc_cover_evaluate` | Skips an option without a place, as for pressing on |
| `lib/suppression.sqf` | `bcombat_fnc_evasive_cover` | Reports it as pressing on |
| | `bcombat_fnc_bullet_incoming`, `bcombat_fnc_suppression_reset` | The first look |
| | `bcombat_fnc_stance_set` | One condition on the choice of *Down* |
| `lib/event_handlers.sqf` | `bcombat_fnc_eh_hit` | The first look |
| `config.sqf` | | One setting |

## Criteria, written before the runs

The scenes are those of the [arms probe](../research/probes/first_contact/arms/arms.sqf): nine squads side by side, **one wave a mission**, 60 s, YELLOW, shipped burst lengths, half the missions at 30 fps and half at 60. Differences are paired within missions, with the standard error (SE) over missions. A mission below 55 or 27 fps is left out and run again. Pilot missions (`T1` to `T5`) only showed that the rule acts, and are not counted.

1. **80 m, `cover_80_lethal`, 128 missions.** Two squads with the prototype beside two shipped, Arma's, and one each with Fight From Cover, both prototypes, neither run nor stance orders, and Look Before Lying Down.
   - **Success:** at least half of the gap back: +0.5 kills **and** −0.13 deaths a soldier, each beyond 2 SE.
   - **Failure:** under +0.25 kills, or deaths not lower by 2 SE.
   - In between: a part of the effect. It then depends on questions 2 to 4.
2. **200 m, `cover_200_lethal`, 128 missions.** *It must not buy one range with the other.* **Holds** if kills are not lower by more than 2 SE and deaths are not higher by more than 0.04 and 2 SE. Two squads have the prototype without its limit of range ("wide"), which tells whether the limit is needed. That is exploratory.
3. **Elsewhere at 80 m, 32 missions each:** no cover at all (`open`), walls that hide a standing man (`tall`), ambushers who advance (`advance`), and six ambushers instead of three (`six`). Each also has the arms *no run*, *no stance orders* and *neither*.
   - **The cause holds in a scene** if *neither* gains 0.32 kills or saves 0.10 deaths beyond 2 SE. *With six ambushers the same share of kills is 0.64.*
   - **The prototype holds in a scene** by the rule of question 2.
   - The six are the scene where answering should fail if it fails anywhere, because they cannot be beaten by speed alone.
4. **An enemy who cannot be beaten, `cover_80` with ambushers who take no damage, 20 s, 48 missions.** The price in lives where shooting back wins nothing. It **fails** if deaths rise by more than 0.04 and more than 2 SE **and** end above those of Arma's handling.
5. **24 against 24,** ten pairs at each frame rate, the setting on against the same build off, with the same build against itself beside it. It **passes** if there is no script error and standing share, ground and losses stay within the control's spread. Below 0.05 standing share, 20 m of ground or 0.1 survivors nothing is evidence at this size.

**The recommendation follows from these:** worth a playtest if 1 succeeds and 2 to 5 hold. If 1 succeeds and one of 3 or 4 fails, I say where it must not be used and do not recommend it as it is.

**The fire order beside it.** Taking the fire task away cost 0.35 ±0.14 kills at 80 m, a lead by the study's rule. A separate panel gives the lead its second run and tests the fire task with `doTarget` in place of `doFire`, the change on `claude/fire_order_release`: `B,B,N` and two squads each for *doTarget*, *no fire task* and one *prototype with doTarget*, 96 missions at 80 m. *doTarget* **holds** if it loses neither kills nor lives beyond 2 SE.

### A second round, written after questions 1 and 2 were read and before its runs

At 80 m the rule brought back the whole gap. At 200 m it changed nothing, because its limit of range switches it off there, and the exploratory arm without the limit gained 0.72 ±0.10 kills for no more deaths (−0.01 ±0.02). So the limit that was meant to protect him costs the gain. The remaining reason to keep it is the enemy who cannot be beaten quickly. Three runs decide, all with the arm *wide*, which is the same rule with no limit but the reach of the weapon:

6. **What survival is given up at 200 m?** `cover_200`, ambushers who take no damage, 20 s, 48 missions of one wave, two squads of *wide* beside two shipped. Shipped halves the deaths of Arma's handling here (0.14 against 0.24 in the contact-posture panels). **Holds** if *wide* keeps at least three quarters of the saving, or if its deaths are within 2 SE of shipped and at most 0.04 higher. **Fails** if it keeps less than half.
7. **Does it still pay farther off?** `cover_300_lethal`, 60 s, 64 missions. **Holds** by the rule of question 2, **pays** if the kills are higher by more than 2 SE.
8. **24 against 24,** as question 5, with the limit gone.

**If 6, 7 and 8 hold, the limit goes** from the prototype. If 6 fails, it stays, and the maintainer gets both figures: what the wide rule wins when the enemy can be killed, and what it costs when he cannot.
