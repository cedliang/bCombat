// Does a headless client's planner teach an enemy of the server where an unseen soldier is? The soldier belongs to the
// headless client and lies prone behind a sandbag fence, 60 m in front of an enemy rifleman of the server. The planner
// stands upright on his spot and, made off the server, is unhidden there. Run with --fps.
//
// Four sites 1.5 km apart run side by side. Every trial gets a fresh enemy in a group of his own, created while the
// soldier already lies hidden, so nothing learned in one trial reaches the next. He settles for 3 s, then one request is
// made and he is watched on every frame for 5 s. The order of the arms shifts by site and round.
//   none      no request
//   cp        calculatePath ["man", "CARELESS"], made and kept on the headless client
//   virt      createAgent VirtualMan_F, hidden on the headless client, setDestination LEADER PLANNED, as lib/route.sqf
//   virt1s    the same, left standing for 1 s
//   virtout   the same, left for 1 s, but 3 m behind a concrete wall where the enemy cannot see him
//   virthide  as virt, and the server hides him itself when EntityCreated reports him
//   own       an agent of the soldier's own class instead, for as long as virt
//   man4s     a real soldier of his class and side stands there for 4 s: would this enemy notice anybody at all?
// Cases: fence, the enemy is AWARE and faces the spot. aside, he faces 40 degrees to the side of it, so that a turn would
// show. combat, as aside but in COMBAT, as he is in a fight. close, as combat but 20 m off instead of 60.
// --param "arm,arm|n" (n rounds of all arms at each site).
//
// A row per trial: ka0 what he knows of the soldier before, kaMax and ka1 during and after, known1 targetKnowledge's
// "known by the unit". For the planner on the server: seen frames he exists, unhidden frames, kaA0 on the first and kaA
// at most, visA and visU whether planner and soldier can be seen past the fence, inT and inE frames in the enemy's
// targets with and without friends, inN in his nearTargets. targets lists whatever is in range, the unseen soldier and
// the fence included, so only nearTargets and knowsAbout speak of knowledge. kaF is what he knows of the fence. lastT
// how long after the request targets or nearTargets last held a man other than the soldier, or a deleted object, and
// after the frames of that when the planner is gone. off0, offMin the angle of his weapon off the spot before and at
// least, eye0 and eyeMin that of his eyes, turned how far either moved from where it was, attack frames with an
// assigned or attack target, beh his behaviour after.
private _say = { diag_log text format ["[TRACE] %1", _this] };
if (!_hc) exitWith { ["needs --fps or --hc"] call _say; false };
private _arms = ["none", "cp", "virt", "virt1s", "virtout", "virthide", "own", "man4s"];
private _n = 5;
if (_param != "") then {
	(_param splitString "|") params [["_list", ""], ["_count", ""]];
	if (_list != "") then { _arms = _list splitString "," };
	if (_count != "") then { _n = parseNumber _count };
};
MX_heading = [40, 0] select (_case == "fence");
MX_mood = ["AWARE", "COMBAT"] select (_case in ["combat", "close"]);
MX_range = [60, 20] select (_case == "close");
MX_sites = [[1500, 3000, 0], [3000, 3000, 0], [4500, 3000, 0], [6000, 3000, 0]];
publicVariable "MX_sites";
{
	// The fence between him and the enemy, and the wall that makes the way to the cover a planned one.
	(createVehicle ["Land_BagFence_Long_F", _x vectorAdd [0, -1.2, 0], [], 0, "CAN_COLLIDE"]) setDir 0;
	(createVehicle ["Land_CncWall4_F", _x vectorAdd [0, 6, 0], [], 0, "CAN_COLLIDE"]) setDir 0;
} forEach MX_sites;

// On the headless client: the soldiers, who only lie there, and one request each time the server asks.
MX_us = [];
MX_hcRun = {
	private _us = MX_sites apply {
		private _u = (createGroup [west, true]) createUnit ["B_Soldier_F", _x, [], 0, "CAN_COLLIDE"];
		_u setPosATL _x;
		_u setDir 180;
		{ _u disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "FIREWEAPON"];
		_u allowDamage false;
		_u setUnitPos "DOWN";
		(group _u) setCombatMode "BLUE";
		_u
	};
	waitUntil { sleep 0.1; (_us findIf { !(_x getVariable ["bcombat_init_done", false]) }) < 0 };
	MX_us = _us;
	publicVariable "MX_us";
};
MX_hcReq = {
	params ["_site", "_arm"];
	if (_arm == "none") exitWith {};
	private _u = MX_us select _site;
	private _from = getPosASL _u;
	private _to = AGLToASL ((MX_sites select _site) vectorAdd [0, 14, 0]);
	private _stay = _arm in ["virt1s", "virtout", "man4s"];
	isNil {
		private _c = if (_arm == "cp") then { calculatePath ["man", "CARELESS", ASLToATL _from, ASLToATL _to] } else {
			private _at = [_from, _from vectorAdd [0, 9, 0]] select (_arm == "virtout");
			private _a = if (_arm == "man4s") then { (createGroup [west, true]) createUnit [typeOf _u, ASLToATL _at, [], 0, "CAN_COLLIDE"] } else {
				createAgent [["VirtualMan_F", typeOf _u] select (_arm == "own"), ASLToATL _at, [], 0, "CAN_COLLIDE"]
			};
			_a setPosASL _at;
			if (_arm == "man4s") then { { _a disableAI _x } forEach ["MOVE", "FIREWEAPON"] } else { hideObject _a };
			_a allowDamage false;
			_a setBehaviour "CARELESS";
			_a
		};
		if (!_stay) then { _c addEventHandler ["PathCalculated", { params ["_c", "_path"]; if (count _path >= 2) then { deleteVehicle _c } }] };
		if (_arm != "cp" && { !_stay }) then { _c setDestination [ASLToATL _to, "LEADER PLANNED", true] };
		[{ params ["_c", "_t", "_f"]; isNull _c || { time >= _t && { diag_frameNo >= _f } } }, { deleteVehicle (_this select 0) },
			[_c, time + (switch (true) do { case (_arm == "man4s"): { 4 }; case _stay: { 1 }; default { 0.15 } }), diag_frameNo + 5]] call CBA_fnc_waitUntilAndExecute;
	};
};
{ publicVariable _x } forEach ["MX_hcRun", "MX_hcReq"];
[[], { [] spawn MX_hcRun }] remoteExec ["call", owner HC1];
[[{ count MX_us == count MX_sites && { (MX_us findIf { isNull _x || { stance _x != "PRONE" } }) < 0 } }, 40, 0.1] call BCT_waitUntil, "soldiers of the headless client lie down"] call BCT_assertTrue;
sleep 3;

// What the server sees of each running trial. A record holds the enemy, the soldier and the planner caught as he appears.
MX_trials = MX_sites apply { createHashMap };
addMissionEventHandler ["EntityCreated", {
	params ["_e"];
	if !(_e isKindOf "CAManBase") exitWith {};
	{
		if (_x isNotEqualTo createHashMap && { _e distance2D (MX_sites select _forEachIndex) < 15 }) exitWith {
			_x set ["agent", _e];
			if ((_x get "arm") == "virthide") then { _e hideObject true };
		};
	} forEach MX_trials;
}];
MX_off = { params ["_from", "_dir", "_to"]; acos ((_dir vectorDotProduct (_from vectorFromTo _to)) max -1 min 1) };
private _pfh = [{
	{
		private _r = _x;
		if (_r isEqualTo createHashMap) then { continue };
		private _e = _r get "enemy";
		private _u = _r get "soldier";
		private _a = _r get "agent";
		private _ka = _e knowsAbout _u;
		_r set ["kaMax", (_r get "kaMax") max _ka];
		private _targets = _e targets [false, 200];
		private _near = _e nearTargets 200;
		if (!isNull _a) then {
			_r set ["seen", (_r get "seen") + 1];
			if ((_r get "kaA0") < 0) then { _r set ["kaA0", _e knowsAbout _a] };
			_r set ["kaA", (_r get "kaA") max (_e knowsAbout _a)];
			_r set ["visA", (_r get "visA") max ([_e, "VIEW", _a] checkVisibility [eyePos _e, (getPosASL _a) vectorAdd [0, 0, 1.5]])];
			if (_a in _targets) then { _r set ["inT", (_r get "inT") + 1] };
			if (_a in (_e targets [true, 200])) then { _r set ["inE", (_r get "inE") + 1] };
			if ((_near findIf { (_x select 4) == _a }) >= 0) then { _r set ["inN", (_r get "inN") + 1] };
			if !(isObjectHidden _a) then { _r set ["unhidden", (_r get "unhidden") + 1] };
		};
		private _other = (_targets findIf { isNull _x || { _x isKindOf "CAManBase" && { !(_x in [_u, _e]) } } }) >= 0
			|| { (_near findIf { private _o = _x select 4; isNull _o || { _o isKindOf "CAManBase" && { !(_o in [_u, _e]) } } }) >= 0 };
		if (_other) then {
			_r set ["lastT", time - (_r get "t0")];
			if (isNull _a) then {
				if ((_r get "after") == 0) then {
					["entry after he is gone", _r get "arm", _targets select { isNull _x || { _x isKindOf "CAManBase" } },
						_near select { isNull (_x select 4) || { (_x select 4) isKindOf "CAManBase" } }, "soldier at", getPosATL _u] call (_r get "say");
				};
				_r set ["after", (_r get "after") + 1];
			};
		};
		if (!isNull (assignedTarget _e) || { !isNull (getAttackTarget _e) }) then { _r set ["attack", (_r get "attack") + 1] };
		private _spot = (getPosASL _u) vectorAdd [0, 0, 1];
		_r set ["visU", (_r get "visU") max ([_e, "VIEW", _u] checkVisibility [eyePos _e, aimPos _u])];
		_r set ["offMin", (_r get "offMin") min ([eyePos _e, _e weaponDirection currentWeapon _e, _spot] call MX_off)];
		_r set ["eyeMin", (_r get "eyeMin") min ([eyePos _e, eyeDirection _e, _spot] call MX_off)];
		{
			_x params ["_was", "_is"];
			_r set ["turned", (_r get "turned") max (acos ((_was vectorDotProduct _is) max -1 min 1))];
		} forEach [[_r get "aim0", _e weaponDirection currentWeapon _e], [_r get "look0", eyeDirection _e]];
	} forEach MX_trials;
}, 0] call CBA_fnc_addPerFrameHandler;

MX_trial = {
	params ["_site", "_i", "_arm"];
	private _say = { diag_log text format ["[TRACE] %1", _this] };
	private _spot = MX_sites select _site;
	private _u = MX_us select _site;
	private _e = [east, _spot vectorAdd [0, -MX_range, 0]] call BCT_spawnUnit;
	_e setPosATL (_spot vectorAdd [0, -MX_range, 0]);
	_e setDir MX_heading;
	(group _e) setFormDir MX_heading;
	(group _e) setBehaviour MX_mood;
	_e disableAI "MOVE";
	_e allowDamage false;
	_e setVariable ["MX_shots", 0];
	_e addEventHandler ["FiredMan", { params ["_e"]; _e setVariable ["MX_shots", (_e getVariable "MX_shots") + 1] }];
	[_e] call BCT_waitUnitInit;
	sleep 3;
	private _ka0 = _e knowsAbout _u;
	private _off0 = [eyePos _e, _e weaponDirection currentWeapon _e, (getPosASL _u) vectorAdd [0, 0, 1]] call MX_off;
	private _eye0 = [eyePos _e, eyeDirection _e, (getPosASL _u) vectorAdd [0, 0, 1]] call MX_off;
	private _r = createHashMapFromArray [["arm", _arm], ["say", _say], ["enemy", _e], ["soldier", _u], ["agent", objNull], ["t0", time], ["kaMax", 0], ["seen", 0], ["kaA0", -1],
		["kaA", -1], ["visA", -1], ["visU", 0], ["inT", 0], ["inE", 0], ["inN", 0], ["unhidden", 0], ["lastT", -1], ["after", 0], ["attack", 0], ["offMin", 180], ["eyeMin", 180],
		["turned", 0], ["aim0", _e weaponDirection currentWeapon _e], ["look0", eyeDirection _e]];
	MX_trials set [_site, _r];
	[[_site, _arm], { _this call MX_hcReq }] remoteExec ["call", owner HC1];
	sleep 5;
	MX_trials set [_site, createHashMap];
	private _tk = _e targetKnowledge _u;
	private _r3 = { (round (_this * 1000)) / 1000 };
	([["arm", _arm], ["site", _site], ["i", _i], ["fps", round diag_fps], ["ka0", _ka0 call _r3], ["kaMax", (_r get "kaMax") call _r3], ["ka1", (_e knowsAbout _u) call _r3],
		["known1", _tk select 1]] + (["seen", "unhidden", "kaA0", "kaA", "visA", "visU", "inT", "inE", "inN", "lastT", "after"] apply { [_x, (_r get _x) call _r3] })
		+ [["off0", _off0 call _r3], ["offMin", (_r get "offMin") call _r3], ["eye0", _eye0 call _r3], ["eyeMin", (_r get "eyeMin") call _r3], ["turned", (_r get "turned") call _r3], ["attack", _r get "attack"],
		["kaF", _e knowsAbout ((_spot nearObjects ["Land_BagFence_Long_F", 5]) param [0, objNull])], ["shots", _e getVariable "MX_shots"], ["beh", behaviour _e], ["stance", stance _u]]) call MX_row;
	if (_i == 1) then { ["left", _arm, _site, (_e targets [false, 200]) apply { typeOf _x }, (_e nearTargets 200) apply { [_x select 1, _x select 2, _x select 4] }] call _say };
	[[_e]] call BCT_cleanup;
	sleep 0.5;
};
// The scene has to hold before anything is asked: nobody knows the soldier, and the fence hides him but not a man standing.
["start", "prone", MX_us apply { stance _x }, "owners", MX_us apply { owner _x }] call _say;
private _runs = [];
{
	_runs pushBack ([_forEachIndex, _arms, _n, _rotation] spawn {
		params ["_site", "_arms", "_n", "_rotation"];
		for "_i" from 1 to _n do {
			for "_k" from 0 to count _arms - 1 do { [_site, _i, _arms select ((_k + 2 * _site + 3 * _i + 5 * _rotation) mod count _arms)] call MX_trial };
		};
	});
} forEach MX_sites;
waitUntil { sleep 0.5; (_runs findIf { !scriptDone _x }) < 0 };
[_pfh] call CBA_fnc_removePerFrameHandler;
[[], { { deleteVehicle _x } forEach MX_us }] remoteExec ["call", owner HC1];
true
