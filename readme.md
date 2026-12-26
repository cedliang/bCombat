# bCombat v1.30

bCombat gives individual AI soldiers in Arma 3 more say in how they carry out their orders. A rifleman under fire can duck behind a low wall, rise to fire over it and catch up when the squad moves on. Another soldier crossing the same ground may see a better chance of reaching safety by pressing on.

You set the route and give orders. Arma handles group movement and pathfinding. bCombat focuses on infantry on foot and leaves vehicle crews, loadouts, stamina and damage rules alone.

[How soldiers react](features.txt) · [Example settings](config.sqf.example) · [Release notes](changelog.txt)

## Install and check

You'll need **Arma 3 2.22 or later** and **CBA_A3**. bCombat works in single-player and multiplayer, including hosted games, dedicated servers, headless clients, Zeus missions and players joining in progress.

1. Extract the release ZIP. Keep the `@bcombat` folder intact. If you're upgrading, replace the previous folder so that an old `bcombat.pbo` can't load alongside `addons/bcombat_main.pbo`.
2. Add `@bcombat` as a local mod in the Arma 3 Launcher. Enable both CBA_A3 and bCombat.
3. Start a mission. Look for the **bcombat v1.30 started** hint or open **Addon Options** and look for **bCombat** and **bCombat Advanced**. No editor module or mission script is required.

**Multiplayer.** Load the same versions on the server, headless clients and players' machines. Include both mods in your server and headless client startup parameters. For example, use `"-mod=@CBA_A3;@bcombat"` if those are your folder names. Restart each instance after updating.

Search the Arma log (RPT) on each machine for `[bcombat] role=`. On a dedicated server with the defaults, look for this entry.

```text
[bcombat] role=DEDICATED version=1.30 config=CBA enable=true detector=native
```

A headless client reports `role=HC`. The same line lists the local logging and chat settings.

## What to try first

Play a familiar mission with the defaults. Watch a squad come under fire near a wall. Soldiers weigh smoke alongside nearby cover. You may see a short dash to shelter, a pause until the threat eases, then a return to the squad's route. If a patrol investigates a shot, watch where it searches after the shooter moves away.

**v1.30 is about getting to cover and fighting from it.** A soldier runs to cover more as a player would, he fights from the corner of a house or the end of a wall, and in cover he goes by what his own squad has seen. A squad that bCombat put into COMBAT is given back after contact, and an order ends the pause a soldier makes to fire. The [changelog](changelog.txt) lists the rest, and the faults repaired in v1.29.1.

**New in v1.30:**

- **[Fighting from a corner](docs/plans/corner_routine.md).** Put a squad behind houses or walls with an enemy along the street. A soldier who holds cover beside the corner of a house or the end of a wall kneels just inside the edge, comes out by a lean or one step, fires a burst and goes back, again and again. Watch whether he comes out at sensible moments, and whether he gives way at once to an order or a grenade. It is not frequent: about one soldier in five who holds cover finds such a corner. It belongs to **Driven Movement**.
- **[A look on a squad mate's word](docs/plans/blind_hold_return.md).** A soldier in cover who sees no enemy goes by what his own squad has seen. He may rise to look at the place where a squad mate has just seen someone, and he turns his weapon there only once he has seen the enemy himself. He holds his cover while the squad has contact and goes back once waiting no longer pays. It belongs to **Initiative in Lulls**.
- **[Running to cover](docs/plans/body_adoption.md).** Ambush a squad on the march and watch the first two seconds. A soldier who is running is turned and sent to his cover in one go, a wounded soldier with sound legs dashes, a soldier who stands runs upright over a short straight way and kneels at the cover, and a walk to cover ends behind it and not beside it. Watch for a soldier who brushes a wall, and for anyone who misses a new order during the run. It belongs to **Driven Movement**, which was **Direct Cover Hops**.
- **[Give COMBAT back after contact](docs/plans/combat_handback.md).** Give a squad a Move waypoint, let it trade fire with a few enemies, then kill them or let them withdraw far away. About a minute after the last shot the squad should stand up and walk on at its AWARE pace instead of creeping forward in COMBAT. While it still knows a living enemy nearby, Arma keeps it in COMBAT by itself. Turn **Give COMBAT Back After Contact** off to compare. While rounds still hit or pass close to its soldiers, from any range, it should stay in COMBAT. Watch for a squad that relaxes under fire all the same, and for how it copes with a second ambush.

**New in v1.29:**

- **[A better place to fight](docs/plans/voluntary_positioning_synthesis.md).** A soldier holding cover without a view can move to another position nearby, and again after a new sighting. At a settled AI-led halt with no active waypoint, a soldier behind a blind fence can seek a new firing angle even without an earlier cover order. The default search reaches 40 m for objects and 25 m for buildings. A shorter crossing through open ground can lose to a longer sheltered route. An exposed wall end can win when no sheltered angle is available. Watch the body at the shot and the return to orders. These moves need **Initiative in Lulls** and, for the free start, **Halt Cover**. **Experimental: Contact Cover** stays off, so a moving formation gains no new detour before it is fired on.
- **[Long strides in combat](docs/plans/long_strides.md).** On a Move waypoint in COMBAT, soldiers in AI-led squads walk longer stretches instead of stopping at every piece of cover. Try a squad through a dense town, then move its waypoint while it is under way. Squads spread out more, and nothing changes during contact. With **Long Strides in Combat** off, eligible followers can still [advance through a leader's pause](docs/plans/movement_fluidity.md).
- **A longer stay in cover.** An AI-led soldier reaching the usual cover time limit after taking fire may [stay up to ten more seconds](docs/plans/cover_reassessment.md) to recover or use a screened opening. A leader staying put can also delay the squad.
- **[Keep Moving Under Fire](docs/plans/steady_travel.md).** Start a firefight with an enemy your squad has not seen and watch the soldiers who are caught in the open. They should run the whole way to cover, also round a wall, instead of standing still for a few seconds. Turn the setting off to compare. Watch for a soldier brushing a wall or a squadmate, and for anyone who misses a new order during the run.

When a soldier stays behind a wall, watch what happens as the pressure eases. An AI-led soldier who loses sight may rise to check a remembered position. If the view stays blocked, the soldier can try again when an opening appears. At a halt with no outstanding movement order, a crouched rifleman who cannot see over the wall may try one short walk to its right edge. This can expose the shoulder and draws return fire. These actions use **Initiative in Lulls**, enabled by default.

The [behaviour guide](features.txt) explains how to read these reactions. For a quick comparison in Eden, run the same MOVE waypoint twice, first at LIMITED speed and then at FULL. Watch how often riflemen pause to shoot and how quickly they catch up.

## Choose what the AI can do

Open **Addon Options → bCombat** for feature switches. **bCombat Advanced** holds distances, timing, suppression, alertness, performance and diagnostics. Try one change at a time.

| If you want to… | Change this setting |
| --- | --- |
| Choose targets yourself when leading a squad | Turn off **Auto-Targeting for Player Squads** under **Targeting, Pursuit & Initiative**. Your soldiers can still react to fire. |
| Keep your AI closer to formation under fire | Turn off **Reactive Cover for Player Squads** under **Cover & Stance**. AI-led groups can still seek cover. |
| Keep Arma's own cautious pace in COMBAT | Turn off **Long Strides in Combat** under **Cover & Stance**. To keep the squad tighter instead, raise **Long Strides Leader Pause** in the Advanced menu. |
| Keep a squad in COMBAT after a fight until the mission changes it | Turn off **Give COMBAT Back After Contact** under **Core & Performance**. |
| Keep cover decisions but use ordinary Arma movement for the whole trip | Turn off **Driven Movement** under **Cover & Stance**. Soldiers then no longer fight from corners either. |
| Keep short dashes but leave longer runs to cover to Arma | Turn off **Keep Moving Under Fire** under **Cover & Stance**. |
| Keep patrols from leaving a scripted scene to check a sound | Turn off **Investigate Heard Gunfire** under **Awareness & Hearing**. Hearing stays on. For lost visual contacts, review **Pursue Hidden Targets (AI Squads)** separately. |
| Try cover on sight before anyone shoots | Enable **Experimental: Contact Cover** under **Cover & Stance**. Leave **Reactive Cover Under Fire** on and **Cover Eligible Units** set to **All units**. This can slow an advance. |
| Let riflemen who are not fighting from a corner lean round the end of a wall as well | Enable **Experimental: Native Lean** under **Cover & Stance** and leave **Initiative in Lulls** on. Lean is off by default. It helps only a kneeling soldier holding cover within about half a metre of the end, and each lean leaves them about 0.2 m closer to it. |

**[Native ATTACK](docs/plans/attack_tactical_authority_synthesis.md#integration-on-master).** In AI-led squads, a hit, heavy suppression or a long dash to cover can prompt a soldier to break off an attack. For a short trip under light fire, the soldier normally keeps the attack active. Watch whether they find the enemy again after a detour.

A soldier already attacking from cover can pause briefly to recover under fire or use a clear firing angle, including over a low wall. Watch whether they move on when the view closes or the fire dies away. Both changes are active by default for AI-led squads only.

A soldier looking for cover can shelter against the outside wall of a house as well as go inside. The search checks for solid wall and clear ground, avoiding doorways, porches and raised steps. This works with **Driven Movement** on or off.

A soldier who reaches cover can now hold it up to 80 m from the squadmate they will rejoin. This also applies to player-led squads. They can still leave earlier when the leader moves on, the threat passes or a new order arrives. The cover search radius is unchanged.

When an AI-led squad halts, watch the ends of walls. A soldier who can still see the enemy with their torso screened may pass up a short trip into deeper cover. That leaves the soldier free to act without a new stop order.

**When you lead a squad**, reactive cover and automatic targeting are on by default for your AI.

**Halt Cover for Player Squads** stays off by default. Enable it under **Cover & Stance** to let your AI in COMBAT seek cover near their formation slots after you stand still for about ten seconds. Leave **Halt Cover**, **Reactive Cover Under Fire** and **Reactive Cover for Player Squads** on, with **Cover Eligible Units** set to **All units**.

## For mission makers and server admins

Use Eden's **Addon Options** to save choices with a mission. For server settings, copy the settings you want from [config.sqf.example](config.sqf.example) into `userconfig/cba_settings.sqf` and uncomment them. CBA synchronises gameplay settings, including for players joining later. Logging, chat, overlays and the startup hint are local to each machine.

**Use editable group waypoints for squad movement.** Set the route in Eden, Zeus or by script. If a patrol is heading north and you move its active MOVE waypoint west while the leader is in cover, the leader should resume the route west when leaving cover. Editing the waypoint alone need not end the detour immediately.

- **A new route during a search.** If an AI squad had no active waypoint when bCombat sent a soldier to investigate or pursue, a new MOVE waypoint can take priority. The leader can resume the route when leaving cover or at a later movement check. A member can rejoin a leader already taking that route when the old search point falls outside the permitted area. This depends on bCombat still recognising its own order. A scripted `group move` without an active waypoint provides no such signal.
- **Individual destinations.** Give a soldier who must stay on a separate assignment a distinct destination. When an AI leader takes cover, bCombat treats a destination within 0.1 m horizontally of the active MOVE waypoint as part of the route. This includes acting leaders and soldiers moving alone in AI-led groups. An individual or team `doMove` to that same point can follow a later waypoint edit after cover. This includes a fresh order to the same point while the soldier is preparing to move. Player-led squads keep their separate order checks.
- **Peeking from cover.** Soldiers can watch an opening or engage a visible enemy as they finish a short step. An AI leader who stepped out for a view can take cover without being sent back to that spot. If Arma reports a replacement order, bCombat gives way even if the new destination is the same. If every squadmate who just rejoined heads off on a separate Move, the leader may still return to the old spot because the orders can look alike.
- **Native ATTACK.** A cover trip may change an individual combat mode to BLUE and back within the same frame. An order that becomes visible then takes precedence. An order that stays hidden during normal hand-back can still be lost. A tactical pause within a hold uses a speed limit of 0.01 m/s for about three seconds at most. A later mission speed of exactly 0.01 m/s looks identical.
- **Starting for cover.** A soldier checks for a changed destination, Stop or movement lock just before starting a walk or hop. An edit that changes whether the original plan matches the waypoint can cancel the start. Arma can still conceal an order or report it too late. If the move is cancelled before it starts, fresh incoming fire can prompt another search for cover or smoke after the usual one-second search delay. A move that starts still has its longer cooldown.
- **Moving while returning fire.** A soldier already stopped in cover can start returning fire without an extra speed limit. A new Move can then take effect while the soldier is still engaging. Watch for fewer shots when withdrawing. Arma can still delay travel, and a later engagement can pause the soldier again.
- **Scripted scenes.** bCombat checks restrictions such as `disableAI` movement locks, hold-fire orders and `ignoreTarget`. A script that disables `MOVE` during a direct hop or a run to cover can lose that lock when it ends, and the soldier runs on until then. Disable `PATH` instead. It stops the soldier within a metre or two and stays locked. To pose a soldier, disable `ANIM` together with the others, before or together with the animation. bCombat then plays no animation of its own on that soldier and leaves your locks alone. It does the same for a captive's body.
- **Presence triggers.** With **Keep Moving Under Fire** on, bCombat plans a soldier's run round an obstacle with a hidden, invisible helper of the Zeus entity's class (`VirtualMan_F`, side Game Logic). He stands exactly where the soldier stands for a few frames, up to 20 when the planning takes long, on every machine, and is then deleted. Triggers for a side, such as **Civilian present** or **BLUFOR present**, do not count him, and enemies do not notice him. An **Anybody present** or **Game Logic present** trigger over the soldier counts one more entity in `thisList` for those frames, and `EntityCreated` handlers see him. Turn the setting off for a mission that counts the entities in such a trigger.
- **Which units take part.** Mission scripts can set `bcombat_allowed_sides`, `bcombat_allowed_groups` and `bcombat_allowed_units` on each machine that controls AI. By default all three arrays are empty and all eligible soldiers take part. Once you populate any array, a soldier must match at least one of the lists. These are mission variables, separate from CBA settings.
- **Large missions.** Under **bCombat Advanced → Core & Performance**, **Detail LOD Distance (m)** defaults to 1,250 m from the nearest player. AI outside that radius use lighter checks, as do AI on an empty server. Setting it to `-1` gives full detail everywhere, useful for observing AI far from players. **Danger Event Max Distance (m)** measures distance from the soldier to an event.
- **Other AI mods.** Avoid combining bCombat with another mod that replaces the infantry danger behaviour (`fsmDanger`). Switching off **Enable bCombat** in Addon Options leaves that replacement loaded, but it then does nothing and soldiers react as Arma's own. The same goes for soldiers that the lists above leave out. It also does nothing for a captive, a fleeing soldier, a soldier in a vehicle or one on the civilian side. For the cleanest comparison with vanilla AI, restart Arma without bCombat loaded.

### Upgrading an older setup

bCombat ignores the old `@bcombat/config.sqf`. Move any settings you still need to CBA. You can remove old bCombat `.hpp` files, bDetect overrides and settings for custom damage, surrender or fleeing. The 1.26 [release notes](changelog.txt) list the retired CQB radar settings. **Enhanced Threat Reveal** is now **Confirm Visible Contacts** and keeps the key `bcombat_allow_reveal`.

## Find out why a soldier acted

Use **bCombat Advanced → Diagnostics** on the machine that controls the AI. For a dedicated server or headless client, use the local diagnostics section of [config.sqf.example](config.sqf.example) and read that machine's RPT. If control changes, check both logs.

Turn on **Enable Debug Logging**, turn off **Mirror Debug to Chat** and enter a comma-separated list in **Debug Levels**. Dedicated servers and headless clients start with logging on at level `0`. Machines with a player interface start with logging off.

| Question | Debug Levels | What to look for in the RPT |
| --- | --- | --- |
| Why did a soldier move or stay put? | `4,30,70` | `L4` shows the Halt comparison. `L30` shows the reactive cover decision. `L70` records requests, movement, holds and releases, including reasons for abandoning a move. |
| Did the soldier see the contact or hear a sound? | `3,60` | Search for `perception` and `soundalert`. Add `70` to follow scouts sent to investigate. |
| Why did a soldier rise from cover? | `7,70` | Look for `opening` scores, the actual `peek enter` and `peek clear` messages and the movement claim. |
| What made the soldier duck? | `5,7,9` | Suppression and alertness changes, stance and incoming fire. |
| What interrupted an action? | `6,70` | Task changes and the orders or actions that took over. |
| Why did firing pause? | `3,8,40` | Visibility, return fire, experimental line-of-fire checks (`lof`) and suppressive bursts. |

For a private playtest, enable **Developer Visual Overlays**. The map can show both sides. Above nearby soldiers, `sup` shows suppression, `alert` shows alertness and `decide` shows the latest cover choice. For example, `decide press` means the soldier chose to carry on.

The overlay also draws where a soldier is going:

| Line | Meaning |
| --- | --- |
| Solid | A run bCombat steers itself, with every bend. The marker says `hop` for a short one and `direct route` for a long one round obstacles |
| Dashed | The path Arma planned for him: `cover`, `move` or `attack`. In combat Arma plans about 25 m at a time |
| Faint, straight, dashed | The way on from the end of a path, or the direction to the destination when no path is known. He will not walk this line |

The marker shows the metres left along the path, and the straight distance where there is none. Soldiers who keep step with their leader have no path. One who was already walking when you switched the overlay on, or came within 150 m, gets his when Arma next plans.

To trace a move, follow one soldier's `L70` entries. A `requested` entry records the decision to try for cover. Look for `moving` and then `arrived`, `holding` or `abandoned` to see what happened. A later `released` entry can tell you why the soldier left.

When reporting a problem, include the version, game mode, other AI mods, settings you changed, orders in effect and a short log excerpt around the event. Return **Debug Levels** to `0` after testing.

## Building from source

The release ZIP is ready to play. To build from a source checkout on Linux, install [HEMTT](https://hemtt.dev/) 1.22 or newer and run these commands from the repository root.

```sh
hemtt check
hemtt build --no-bin
```

The complete mod folder is in `.hemttout/build/`. The source checkout also includes the test harness at `tools/run_tests.py` and setup instructions in `.agents/skills/bcombat-testing/SKILL.md`.

## Original forum thread and videos

[BI forum thread](http://forums.bistudio.com/showthread.php?171436-OPEN-BETA-SP-bCombat-infantry-AI-Mod) · [Fabrizio_T on YouTube](https://www.youtube.com/user/MrFabrizioT)

Early footage of bCombat is available in [video 1](https://www.youtube.com/watch?v=vGKy2fEPwD8), [video 2](https://www.youtube.com/watch?v=GZ3PC-mrGE4) and [video 3](https://www.youtube.com/watch?v=8u8bUqCppG4).

---

## Credits

bCombat was created by **Fabrizio_T** and is dedicated to the OFP/ARMA community and Bohemia Interactive.

This mod wouldn't have seen the light without the support of the original testers:
Mustangdelta, Lordprimate, ebarstad, TheCapulet, Mr_Centipede, Katipo66, gammadust, RAINF, gagi, Kremator, SavageCDN, stun, froggyluv, The Hebrew Hammer, bravo409, GDSN, willywonka.

Thanks as well to the talented modders who inspired this work:
TonyRanger, Kronzky, Monsada, Solus, keycat, SNKMAN, Rg7621, Protegimus, Sickboy, zGuba.

---

## Disclaimer

The modification is provided as is, without warranty of any kind. Author is not responsible for any direct, indirect, incidental or consequential damage of any kind, without limitation.
