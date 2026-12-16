# bCombat v1.26

bCombat gives individual AI soldiers in Arma 3 more say in how they carry out their orders. A rifleman under fire can duck behind a low wall, rise to fire over it and catch up when the squad moves on. Another soldier crossing the same ground may see a better chance of reaching safety by pressing on.

You set the route and give orders. Arma handles group movement and pathfinding. bCombat focuses on infantry on foot and leaves vehicle crews, loadouts, stamina and damage rules alone.

[How soldiers react](features.txt) · [Example settings](config.sqf.example) · [Release notes](changelog.txt)

## Install and check

You'll need **Arma 3 2.22 or later** and **CBA_A3**. bCombat works in single-player and multiplayer, including hosted games, dedicated servers, headless clients, Zeus missions and players joining in progress.

1. Extract the release ZIP. Keep the `@bcombat` folder intact. If you're upgrading, replace the previous folder so that an old `bcombat.pbo` can't load alongside `addons/bcombat_main.pbo`.
2. Add `@bcombat` as a local mod in the Arma 3 Launcher. Enable both CBA_A3 and bCombat.
3. Start a mission. Look for the **bcombat v1.26 started** hint or open **Addon Options** and look for **bCombat** and **bCombat Advanced**. No editor module or mission script is required.

**Multiplayer.** Load the same versions on the server, headless clients and players' machines. Include both mods in your server and headless client startup parameters. For example, use `"-mod=@CBA_A3;@bcombat"` if those are your folder names. Restart each instance after updating.

Search the Arma log (RPT) on each machine for `[bcombat] role=`. On a dedicated server with the defaults, look for this entry.

```text
[bcombat] role=DEDICATED version=1.26 config=CBA enable=true detector=native
```

A headless client reports `role=HC`. The same line lists the local logging and chat settings.

## What to try first

Play a familiar mission with the defaults. Watch a squad come under fire near a wall. In 1.26, soldiers weigh smoke alongside nearby cover. You may see a short dash to shelter, a pause until the threat eases, then a return to the squad's route. If a patrol investigates a shot, watch where it searches after the shooter moves away.

The [behaviour guide](features.txt) explains how to read these reactions. For a quick comparison in Eden, run the same MOVE waypoint twice, first at LIMITED speed and then at FULL. Watch how often riflemen pause to shoot and how quickly they catch up.

## Choose what the AI can do

Open **Addon Options → bCombat** for feature switches. **bCombat Advanced** holds distances, timing, suppression, alertness, performance and diagnostics. Try one change at a time.

| If you want to… | Change this setting |
| --- | --- |
| Choose targets yourself when leading a squad | Turn off **Auto-Targeting for Player Squads** under **Targeting, Pursuit & Initiative**. Your soldiers can still react to fire. |
| Keep your AI closer to formation under fire | Turn off **Reactive Cover for Player Squads** under **Cover & Stance**. AI-led groups can still seek cover. |
| Keep cover decisions but use ordinary Arma movement for the whole trip | Turn off **Direct Cover Hops** under **Cover & Stance**. |
| Keep patrols from leaving a scripted scene to check a sound | Turn off **Investigate Heard Gunfire** under **Awareness & Hearing**. Hearing stays on. For lost visual contacts, review **Pursue Hidden Targets (AI Squads)** separately. |
| Try cover on sight before anyone shoots | Enable **Experimental: Contact Cover** under **Cover & Stance**. Leave **Reactive Cover Under Fire** on and **Cover Eligible Units** set to **All units**. This can slow an advance. |

**When you lead a squad**, reactive cover and automatic targeting are on by default for your AI. Halt Cover works for AI-led groups. In 1.26, enabling **Halt Cover for Player Squads** has no effect during normal play.

## For mission makers and server admins

Use Eden's **Addon Options** to save choices with a mission. For server settings, copy the settings you want from [config.sqf.example](config.sqf.example) into `userconfig/cba_settings.sqf` and uncomment them. CBA synchronises gameplay settings, including for players joining later. Logging, chat, overlays and the startup hint are local to each machine.

- **Waypoints and orders.** Use group waypoints for routes you plan to edit in Zeus or by script. Sending several soldiers individual Move orders to the exact location of the active waypoint can look like a shared route to bCombat. In that case the leader may rejoin the waypoint after cover.
- **Starting for cover (experimental).** A leader can briefly wait up to a quarter second for a direct follower who already chose cover. The follower may walk instead of hopping when both leave. Neither soldier orders the other to move. A new Move, Stop or lock can still cancel the detour before the first command. Cancelling a pending start leaves the usual one-second search delay. An actual start keeps the longer cooldown.
- **Routes during a detour.** A direct pair can keep the shared route while one is away in cover. If the partner then takes its own detour, it can carry that relationship until its own return, another observed Move or either soldier leaving the group. This can keep the leader on the route through a second reaction. A private or team Move to exactly the active MOVE waypoint can still look like the route. In a script that requires a fixed point, keep it distinct from the editable waypoint or lock movement during the scene. Test the full group through a later turn.
- **Orders during a paired reaction.** A new Move can stop the leader from starting even if the point looks unchanged. The engine reports some changes for the whole group, so another soldier's Move can occasionally prevent a start. A partner already away from the formation can resume the mission route if its leader receives a personal Move. An earlier Move of the whole team to the exact waypoint remains ambiguous.
- **Edited routes (experimental).** If the waypoint moves while the soldier still has the old plan, the soldier can look for cover once more after about one second. The engine must clear the old command and show the new waypoint plan by the check about 0.12 seconds later, even for a solo leader. A further group command can cancel this opportunity. A new plan already visible at the first check gets no automatic second attempt.
- **Scripted scenes.** bCombat checks restrictions such as `disableAI` movement locks, hold-fire orders and `ignoreTarget`. A script that disables `PATH` or `MOVE` during a direct hop can lose that lock when the hop ends. If your mission needs to freeze soldiers mid-move, turn off **Direct Cover Hops** before the scene.
- **Which units take part.** Mission scripts can set `bcombat_allowed_sides`, `bcombat_allowed_groups` and `bcombat_allowed_units` on each machine that controls AI. By default all three arrays are empty and all eligible soldiers take part. Once you populate any array, a soldier must match at least one of the lists. These are mission variables, separate from CBA settings.
- **Large missions.** Under **bCombat Advanced → Core & Performance**, **Detail LOD Distance (m)** defaults to 1,250 m from the nearest player. AI outside that radius use lighter checks, as do AI on an empty server. Setting it to `-1` gives full detail everywhere, useful for observing AI far from players. **Danger Event Max Distance (m)** measures distance from the soldier to an event.
- **Other AI mods.** Avoid combining bCombat with another mod that replaces the infantry danger behaviour (`fsmDanger`). Switching off **Enable bCombat** in Addon Options leaves that replacement loaded. For a clean comparison with vanilla AI, restart Arma without bCombat loaded.

### Upgrading an older setup

bCombat ignores the old `@bcombat/config.sqf`. Move any settings you still need to CBA. You can remove old bCombat `.hpp` files, bDetect overrides and settings for custom damage, surrender or fleeing. The 1.26 [release notes](changelog.txt) list the retired CQB radar settings. **Enhanced Threat Reveal** is now **Confirm Visible Contacts** and keeps the key `bcombat_allow_reveal`.

## Find out why a soldier acted

Use **bCombat Advanced → Diagnostics** on the machine that controls the AI. For a dedicated server or headless client, use the local diagnostics section of [config.sqf.example](config.sqf.example) and read that machine's RPT. If control changes, check both logs.

Turn on **Enable Debug Logging**, turn off **Mirror Debug to Chat** and enter a comma-separated list in **Debug Levels**. Dedicated servers and headless clients start with logging on at level `0`. Machines with a player interface start with logging off.

| Question | Debug Levels | What to look for in the RPT |
| --- | --- | --- |
| Why did a soldier move or stay put? | `30,70` | `L30` shows the cover decision. `L70` records requests, movement, holds and releases, including reasons for abandoning a move. |
| Did the soldier see the contact or hear a sound? | `3,60` | Search for `perception` and `soundalert`. Add `70` to follow scouts sent to investigate. |
| What made the soldier duck? | `5,7,9` | Suppression and alertness changes, stance and incoming fire. |
| What interrupted an action? | `6,70` | Task changes and the orders or actions that took over. |
| Why did firing pause? | `3,8,40` | Visibility, return fire, experimental line-of-fire checks (`lof`) and suppressive bursts. |

For a private playtest, enable **Developer Visual Overlays**. The map can show both sides. Above nearby soldiers, `sup` shows suppression, `alert` shows alertness and `decide` shows the latest cover choice. For example, `decide press` means the soldier chose to carry on.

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
