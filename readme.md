## HEMTT Build (Linux)

### Prerequisites
- [HEMTT](https://hemtt.dev/) (`1.22.0` or newer)
- Runtime dependency: `CBA_A3` (`CBA_Extended_EventHandlers`)

### Build & Inspect Commands
Run from the repository root:

```bash
hemtt check
hemtt build --no-bin
hemtt utils pbo inspect .hemttout/build/addons/bcombat_main.pbo
```

- **Build output**: `.hemttout/build/` (complete mod folder containing `mod.cpp`, `bcombat.paa`, `config.sqf.example`, docs, and `addons/bcombat_main.pbo`).
- **PBO prefix**: `x\bcombat\addons\main` (defined in `addons/main/$PBOPREFIX$` and `.hemtt/project.toml`).
- `--no-bin` skips Windows Arma 3 Tools model binarization while still rapifying `addons/main/config.cpp` into `config.bin` and compiling SQF scripts to `.sqfc`.

## Configuration and Optional Loose Override

- **Packed defaults**: `addons/main/config.sqf` is bundled inside `bcombat_main.pbo` and loaded on every mission start. Servers can run bCombat with `-filePatching` disabled using only the packed defaults.
- **Optional server override (`\@bcombat\config.sqf`)**: When the server is launched with `-filePatching` and `\@bcombat\config.sqf` is readable under the Arma 3 server root, bCombat executes it after the packed defaults and before starting mission logic or selecting a ballistics detector.
  - Start from `config.sqf.example` (copied into `.hemttout/build/`), copy it to `\@bcombat\config.sqf`, and uncomment only the variables you want to override so redeploys do not overwrite active server settings.
  - Edits to `\@bcombat\config.sqf` take effect on the next mission without rebuilding the PBO.
- **Startup log & diagnostics**:
  - Dedicated servers emit a startup line in the RPT:
    `[bcombat] config=... enable=... detector=... native=... debugEnable=... debugLevels=... filePatching=...`
  - `bcombat_ballistics_native_handler = true` (packed default) uses native close-bullet detection; `bcombat_ballistics_native_handler = false;` selects `bDetect`.
  - `bcombat_debug_enable` / `bcombat_debug_levels` / `bcombat_debug_chat` control bCombat logging independently of `bdetect_debug_enable` / `bdetect_debug_levels` / `bdetect_debug_chat`.

## Deployment & Smoke Test

1. Copy `.hemttout/build/addons/bcombat_main.pbo` into your server mod's `addons/` directory (for example `servermods/@bcombat/addons/`).
2. Remove any older `bcombat.pbo` from that `addons/` directory so both PBOs do not register `CfgPatches.bcombat`.
3. Restart the Arma 3 server after swapping PBOs.
4. **Smoke test**:
   - Start a mission with no loose `\@bcombat\config.sqf` (or with `-filePatching` disabled) and confirm the RPT logs `config=packed defaults`, `detector=native`, `native=true`.
   - With `-filePatching` enabled and `\@bcombat\config.sqf` mounted, set `bcombat_ballistics_native_handler = false;` (and optionally `bdetect_debug_enable = true; bdetect_debug_levels = [0,1,9];`), start the next mission without restarting Arma, and confirm the RPT logs `config=\@bcombat\config.sqf`, `detector=bDetect`, `native=false` along with independent bDetect diagnostics if enabled.
   - Use server-owned AI on both sides when testing server-side suppression.

## Automated Testing

bCombat includes a zero-host-pollution headless Arma 3 test harness (`tools/run_tests.py`) backed by Docker (`ghcr.io/brettmayson/arma3server/arma3server:latest`) and a persistent named Docker volume, plus a vendor-agnostic AI agent skill at [`.agents/skills/bcombat-testing/SKILL.md`](.agents/skills/bcombat-testing/SKILL.md).

```bash
# Offline harness self-test (PBO pack/unpack round-trip via HEMTT + RPT parser tests)
python3 tools/run_tests.py self-test

# One-time interactive seeding of Arma 3 Dedicated Server + CBA_A3 into the Docker volume
python3 tools/run_tests.py seed

# Run the headless dedicated-server contract suite (add --hc to include Headless Client HC1)
python3 tools/run_tests.py
python3 tools/run_tests.py --hc --verbose
```

See [`.agents/skills/bcombat-testing/SKILL.md`](.agents/skills/bcombat-testing/SKILL.md) for container mount details, flags (`--no-build`, `--timeout`, `--save-log`, `--image`, `--volume`), and instructions for adding new SQF tests under `tools/test_harness/bcombat_test.VR/tests/`.

---

bCombat v0.18 [SP]
=========================================

	

INTRODUCTION
-----------------------------------------

bCombat is an ArmA 3 infantry AI enhancement mod in form of addon.
It's currently Single Player. CBA is this only requirement.


COMPATIBILITY
-------------

__Running other Mods__:
Running other AI mods may cause issues to bCombat.
Please avoid running mods directly tweaking CfgAISkill config or using customized danger.fsm files.

__Running ArmA 3 campaign:__
bCombat is designed to cope with campaign, just set the following parameters within config.sqf:

	bcombat_damage_multiplier = 1.0;
	bcombat_allow_investigate = false;
	bcombat_allow_fleeing = false;	
	bcombat_allow_surrender = false;
	
__Running crowded missions:__ 
if you're running missions involving hundreds of units please consider deactivating enhanced hearing and CQB routines into _config.sqf_, as they're resource intensive.
This is achieved by setting:

	bcombat_cqb_radar = false;
	bcombat_allow_hearing = false;


REQUIREMENTS
-----------------------------------------

+   Download and install latest CBA distribution, get it from here: http://www.armaholic.com/page.php?id=18768


INSTALLATION
-----------------------------------------

Please remove any existing bCombat installations:
delete "@bcombat" folder as well as "userconfig\bcombat_config.hpp" configuration file.

+   Extract the bCombat zip package anywhere.
+   You have to rename the branch folder ("bCombat-master" or "bCombat-vX.XX") to "@bcombat"
+   Move "@bcombat" folder from extraction location to your ArmA 3 main folder ( usually: <Your Steam Path>\steamapps\common\Arma 3\ )
+   Edit ArmA 3 shortcut and add the "-filepatching" startup parameter (https://community.bistudio.com/wiki/Arma_3_Startup_Parameters).
+   Launch ArmA 3 and check bCombat is active within "Configure / Expansions" menu.

__NOTES__
+   Mod __should be installed__ into a folder named "@bcombat" within your main Arma3 directory, e.g. "Arma3/@bcombat".
+   Current bCombat version  __does allow support external .hpp userconfig__.

DESCRIPTION
-----------------------------------------

bCombat aims to achieve both a more aware and human-alike infantry AI.
It features an unique ecosystem, including an event-driven AI morale / skill system as well as many optional AI enhancements.

Highlights:

+	Morale system driving dynamically AI behavour and skills.
+	AI behaviour is affected by many environmental events (spotted enemies, explosions, bullets whizzling by, ricochets, wounds, casualties, ...).
+	Modular mod architecture: optional features may be toggled on/off or tweaked at will.
+   Reduced (excessive) AI firing accuracy.
+   AI units proactively lay suppressive fire and suffer sensible morale / skill penalty when suppressed.
+   Increased AI survivability: better use of cover, movement and suppressive fire lead to longer firefights. 
+	Player led AI units require far less micro-management on the battlefield.


FEATURES
-----------------------------------------

Core features include:

+   Full-featured morale system: morale affects both AI behaviour and combat effectiveness. AI will act aggressively or passively depending on circumstances.
+   Event driven AI behaviour: any environmental events such as enemies inbound, heard gunfire, suppressive fire, nearby explosions and ricochets or casualties have an effect on AI behaviour.
+   Real-time suppression effects: bCombat relies on (included) bDetect framework for accessing real-time ballistic information on any bullets flying by on the battlefield.
+   Automatic, gunfire aware stance handling: units will crouch, sprint or go prone according to situation
+   Enhanced fire & movement routines

Optional (toggleable) features include, as of v0.15:

+   Custom move to cover behaviour
+   Aggressive return fire / fire back behaviour
+   Mutual covering behaviour
+   Suppressive fire behaviour
+   Specialized suppressive / overwatch behaviour
+   Custom fleeing behaviour
+   Surrendering behaviour
+   CQB enhancements
+   Enhanced hearing: units do hear gunfire and explosions at distance
+   Investigate behaviour: units alerted by casualties or gunfire may move to nearby places to investigate enemy presence
+   Enhanced grenade throwing: very short to long distance, includes blind throwing over obstacles
+   Smoke grenade throwing
+   Automatic formation tightening feature
+   Faster movement feature
+   Friendly fire damage capping
+ 	Custom damage multiplier
+   And more ...

All this is delivered pre-configured and ready to go, while it can be tweaked at will via its own configuration file (config.sqf).


FORUM THREAD
-----------------------------------------

+   http://forums.bistudio.com/showthread.php?171436-OPEN-BETA-SP-bCombat-infantry-AI-Mod


SCREENSHOTS
-----------------------------------------

+   https://dl-web.dropbox.com/get/Public/careful.jpg?w=AADzxJyXlsdJbmRb2Db3jdUdobPcPgBlMXDR07sf3HY1Yg
+   https://dl-web.dropbox.com/get/Public/go.jpg?w=AACqMXzYSDCLlWpqai1hGdGCjZVP9IMscxTLGnR4K9eudw
+   https://dl-web.dropbox.com/get/Public/grenade2.jpg?w=AABqPlPntP9Hu7x-N0I7tdChqhXlnfgIoxc9e3EtT18dlg


VIDEOS
----------------------------------------

+   http://www.youtube.com/watch?v=vGKy2fEPwD8
+   http://www.youtube.com/watch?v=GZ3PC-mrGE4
+   http://www.youtube.com/watch?v=8u8bUqCppG4
+   http://www.youtube.com/user/MrFabrizioT


CREDITS
----------------------------------------

bCombat was created by Fabrizio_T.
It's dedicated to the OFP/ARMA community and to BIS.
This mod wouldn't have seen the light without the support of the testers:

+   Mustangdelta
+   Lordprimate
+   ebarstad 
+   TheCapulet 
+   Mr_Centipede 
+   Katipo66
+   gammadust
+   RAINF
+   gagi
+   Kremator
+   SavageCDN 
+   stun
+   froggyluv
+   The Hebrew Hammer
+   bravo409
+   GDSN
+   willywonka

A final thanks to talented modders who over time inspired this work:

+   TonyRanger
+   Kronzky
+   Monsada
+   Solus
+   keycat
+   SNKMAN
+   Rg7621
+   Protegimus 
+   Sickboy
+   zGuba


FEEDBACK
----------------------------------------

Any constructive feedback is welcome, as long as expressed in polite and mature manner.


DISCLAIMER
----------------------------------------

The modification is provided as is, without warranty of any kind.
Author is not responsible for any direct, indirect, incidental or consequential damage of any kind, without limitation.
