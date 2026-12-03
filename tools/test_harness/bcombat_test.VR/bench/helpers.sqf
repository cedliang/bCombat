// Shared helpers for opt-in A/B benchmark scenarios (`run_tests.py ab`).
// Benchmarks measure behaviour and emit metrics. They assert only fixture sanity, never outcomes,
// because the same scenario runs against two different builds.
// Keep scenarios to bCombat entry points that exist in every build you compare.

BCB_runScenario = {
	params ["_name"];
	if (isNil "BCB_scenarioManifest") exitWith { true };
	[BCT_currentTest, _name] in BCB_scenarioManifest
};

BCB_countForeignEvent = {
	params ["_unit", "_source", "_kind"];
	if (isNull _source) exitWith {};
	private _trial = _unit getVariable ["BCB_trial", -1];
	private _sourceTrial = _source getVariable ["BCB_trial", -1];
	if (_trial >= 0 && { _sourceTrial >= 0 } && { _trial != _sourceTrial }) then {
		BCB_foreignEvents set [_kind, 1 + (BCB_foreignEvents get _kind)];
	};
};

BCB_beginIsolationCheck = {
	BCB_foreignEvents = createHashMapFromArray [["hearing", 0], ["assignedTarget", 0], ["suppressed", 0], ["hit", 0]];
	// Observe the actual recipients of the mod's sound alert before forwarding the
	// original call. The dynamic marker excludes reveals from other code paths.
	BCB_originalSoundAlert = bcombat_fnc_soundalert;
	BCB_originalReveal = bcombat_fnc_reveal;
	bcombat_fnc_soundalert = {
		private _bcbSoundAlert = true;
		_this call BCB_originalSoundAlert
	};
	bcombat_fnc_reveal = {
		if (!isNil "_bcbSoundAlert") then {
			[_this select 0, _this select 1, "hearing"] call BCB_countForeignEvent;
		};
		_this call BCB_originalReveal
	};
};

BCB_watchTrialUnit = {
	params ["_unit", "_trial"];
	_unit setVariable ["BCB_trial", _trial];
	_unit addEventHandler ["Hit", {
		params ["_unit", "_source", "", "_instigator"];
		[_unit, [_source, _instigator] select (!isNull _instigator), "hit"] call BCB_countForeignEvent;
	}];
	_unit addEventHandler ["Suppressed", {
		params ["_unit", "", "_source", "_instigator"];
		[_unit, [_source, _instigator] select (!isNull _instigator), "suppressed"] call BCB_countForeignEvent;
	}];
};

BCB_sampleTrialTargets = {
	{ [_x, assignedTarget _x, "assignedTarget"] call BCB_countForeignEvent; } forEach _this;
};

BCB_endIsolationCheck = {
	params ["_name"];
	bcombat_fnc_soundalert = BCB_originalSoundAlert;
	bcombat_fnc_reveal = BCB_originalReveal;
	BCB_originalSoundAlert = nil;
	BCB_originalReveal = nil;
	private _counts = format ["%1 %2 hearing=%3 assignedTarget=%4 suppressed=%5 hit=%6",
		BCT_currentTest, _name, BCB_foreignEvents get "hearing", BCB_foreignEvents get "assignedTarget",
		BCB_foreignEvents get "suppressed", BCB_foreignEvents get "hit"];
	diag_log format ["[BCOMBAT_TEST] INFO trial isolation %1", _counts];
	[(values BCB_foreignEvents findIf { _x > 0 }) == -1, format ["cross-trial events in %1", _counts]] call BCT_assertTrue;
	BCB_foreignEvents = nil;
};

// Emits one metric row: [BCOMBAT_BENCH] bench=<name> scenario=<id> trial=<n> key=value ...
// Values must not contain spaces. Use 0/1 for flags and "na" for "not applicable / never".
BCB_emit = {
	params ["_scenario", "_trial", "_pairs"];
	diag_log format [
		"[BCOMBAT_BENCH] bench=%1 scenario=%2 trial=%3 %4",
		BCT_currentTest, _scenario, _trial,
		(_pairs apply { format ["%1=%2", _x select 0, _x select 1] }) joinString " "
	];
};

// Build-independent exposure: a FIRE-LOD ray from the shooter's eyes to the target's chest,
// or to a low point when the target is prone. Never uses bCombat's own cover helpers.
BCB_isExposed = {
	params ["_unit", "_shooter"];
	private _height = [1.0, 0.35] select (stance _unit == "PRONE");
	private _target = (getPosASL _unit) vectorAdd [0, 0, _height];
	(lineIntersectsSurfaces [eyePos _shooter, _target, _unit, _shooter, true, 1, "FIRE", "GEOM"]) isEqualTo []
};

// Counts rounds per soldier in BCB_shots and remembers each soldier's last shot in BCB_lastShot.
// Callers create both HashMaps before the fight.
BCB_trackShots = {
	params ["_unit"];
	_unit addEventHandler ["FiredMan", {
		params ["_who"];
		BCB_shots set [netId _who, (BCB_shots getOrDefault [netId _who, 0]) + 1];
		BCB_lastShot set [netId _who, time];
	}];
};

// Build-independent "idle with knowledge": the soldier is in COMBAT, perceives an enemy within 400 m, has
// not fired for 3 s, is standing still and runs no reactive bCombat task. This is the lull the initiative
// layer targets. Initiative tasks (priority 0, which no older build has) count as idle unless they produce
// a shot or a move, so the metric cannot improve just because a task is running. bcombat_fnc_task_get_name
// and the bcombat_task layout [handle, name, priority, args] exist in every build the bench compares.
BCB_isIdleWithKnowledge = {
	params ["_unit"];
	if (!alive _unit || { behaviour _unit != "COMBAT" }) exitWith { false };
	private _enemy = _unit findNearestEnemy _unit;
	if (isNull _enemy) exitWith { false };
	private _perceived = (_unit targetKnowledge _enemy) param [6, [0, 0, 0]];
	if (_perceived isEqualTo [0, 0, 0] || { (getPosASL _unit) distance2D _perceived > 400 }) exitWith { false };
	(([_unit] call bcombat_fnc_task_get_name) == "" || { ((_unit getVariable ["bcombat_task", []]) param [2, 1]) <= 0 })
		&& { time - (BCB_lastShot getOrDefault [netId _unit, -100]) > 3 }
		&& { vectorMagnitude (velocity _unit) < 0.5 }
};

// A subject who keeps its rifle but never fires: hold-fire combat mode, no damage, no AUTOCOMBAT.
// Keep the rifle. Weaponless soldiers animate differently (slower stance changes, no rifle poses).
BCB_prepPassive = {
	params ["_unit"];
	_unit allowDamage false;
	_unit allowFleeing 0;
	_unit disableAI "AUTOCOMBAT";
	(group _unit) setBehaviour "COMBAT";
	(group _unit) setCombatMode "BLUE";
};

// A scripted shooter that must not take part in the fight: no weapons, no damage, no AUTOCOMBAT.
BCB_prepUnarmed = {
	params ["_unit"];
	_unit allowDamage false;
	_unit allowFleeing 0;
	removeAllWeapons _unit;
	_unit disableAI "AUTOCOMBAT";
	(group _unit) setBehaviour "COMBAT";
	(group _unit) setCombatMode "BLUE";
};

// A measured close pass, as delivered by the engine's Suppressed EH. Builds whose
// bullet_incoming takes three arguments ignore the proximity.
BCB_closePass = {
	params ["_unit", "_shooter"];
	_unit setVariable ["bcombat_suppression_time", -999];
	[_unit, _shooter, getPosATL _shooter, 1] call bcombat_fnc_bullet_incoming;
};

// A rifle hit as the engine's Hit EH reports it: source and instigator are the shooter.
BCB_hit = {
	params ["_unit", "_shooter"];
	[_unit, _shooter, 0.2, _shooter] call bcombat_fnc_eh_hit;
};
