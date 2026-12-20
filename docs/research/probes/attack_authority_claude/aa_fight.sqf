// Damage-enabled encounters: a six-man AI-led west squad attacks a four-man east fire team that holds a fixed post
// 150 m north behind low barriers (PATH disabled), across a field with scattered low barriers and two wall pieces
// (the bench_attack layout). Both sides can be killed. Conditions rotate over the nine sites with the cycle number:
// west combat mode YELLOW or RED, with or without a MOVE waypoint 300 m north through the east post.
// The second case token selects the west arm. Interventions touch only the west squads:
//   base     no intervention (the pinned build, or the native engine in native mode)
//   noatk    ATTACK-suppressed control: enableAttack false, and any west soldier found in ATTACK on any frame
//            gets a one-frame BLUE combat mode (AA_pulse), which ends it in the same frame
//   pulse    bCombat cover travel first ends an ATTACK with the same pulse, so the move is issued as a doMove
//   commit   pulse, and while bCombat owns a cover move or hold, any ATTACK that returns is ended the same way
//   lease    pulse, and any ATTACK during a bCombat-owned hold is ended (not during the rest of the move task)
//   proto    no mission intervention: run with --build on the experimental lease branch, whose own
//            bcombat_fnc_attack_release does the work; the mission keeps it to the west squads, as for the other arms
// Observers only (never used by any soldier): exposure lines from the east eyes to each west soldier's eyes and aim
// point, once a second; kills; bCombat's cover claims, travel commands and target hand-offs on loaded arms.
params ["_window", "_case"];
private _arm = (_case splitString "_") param [1, "base"];
if !(_arm in ["base", "noatk", "pulse", "commit", "lease", "proto"]) exitWith { ["bad arm", _arm] call AA_log; false };
if (!AA_loaded && { _arm in ["pulse", "commit", "lease", "proto"] }) exitWith { ["arm needs bCombat", _arm] call AA_log; false };
if (_arm == "proto" && { isNil "bcombat_fnc_attack_release" }) exitWith { ["arm needs the lease build", _arm] call AA_log; false };
// Every loaded arm records whether the build carries the lease, and its setting.
if (AA_loaded) then { ["build", !isNil "bcombat_fnc_attack_release", missionNamespace getVariable ["bcombat_attack_release", "none"]] call AA_log; };
// The lease build runs its lease only in the proto arm, and only for the west squads.
if (AA_loaded && { !isNil "bcombat_fnc_attack_release" }) then {
	if (_arm != "proto") then { bcombat_attack_release = false; };
	AA_origRelease = bcombat_fnc_attack_release;
	bcombat_fnc_attack_release = {
		if (side group (_this select 0) != west) exitWith { false };
		_this call AA_origRelease
	};
};
AA_arm = _arm;
private _conds = [
	["YELLOW", false],
	["YELLOW", true],
	["RED", false],
	["RED", true]
];
private _fieldCover = [
	["Land_CncBarrier_F", -14, 25], ["Land_CncBarrier_F", 6, 30], ["Land_CncWall1_F", -4, 50],
	["Land_CncBarrier_F", 16, 60], ["Land_CncBarrier_F", -10, 80], ["Land_CncWall1_F", 8, 95],
	["Land_CncBarrier_F", -2, 115]
];
private _eastDy = 150;
private _westLine = [[-10,0,0], [-6,0,0], [-2,0,0], [2,0,0], [6,0,0], [10,0,0]];
private _eastLine = [[-9,0,0], [-3,0,0], [3,0,0], [9,0,0]];
call AA_fullDetail;
call AA_wrapOwner;
call AA_wrapCmds;
AA_westAll = [];
private _objects = [];
private _all = [];
for "_i" from 0 to 8 do {
	private _base = [_i] call AA_site;
	private _c = _conds select ((_i + AA_cycle) mod 4);
	_c params ["_cm", "_wp"];
	{
		_x params ["_cls", "_dx", "_dy"];
		private _o = createVehicle [_cls, _base vectorAdd [_dx, _dy, 0], [], 0, "CAN_COLLIDE"];
		_o setDir 0;
		_objects pushBack _o;
	} forEach (_fieldCover + (_eastLine apply { ["Land_CncBarrier_F", _x select 0, _eastDy - 3] }));
	private _west = [west, _base, AA_westClasses, _westLine, true] call AA_squad;
	private _east = [east, _base vectorAdd [0, _eastDy, 0], AA_eastClasses, _eastLine, true, 180] call AA_squad;
	private _gw = group (_west select 0);
	private _ge = group (_east select 0);
	_gw setCombatMode _cm;
	_gw setBehaviour "COMBAT";
	if (_arm == "noatk") then { _gw enableAttack false; };
	if (_wp) then {
		private _w = _gw addWaypoint [_base vectorAdd [0, 300, 0], 0];
		_w setWaypointType "MOVE";
		_w setWaypointCompletionRadius 20;
		_gw setCurrentWaypoint _w;
	};
	_ge setCombatMode "YELLOW";
	_ge setBehaviour "COMBAT";
	{ _x disableAI "PATH"; } forEach _east;
	{ [_x, _i, "w", _forEachIndex] call AA_watch } forEach _west;
	{ [_x, _i, "e", _forEachIndex] call AA_watch } forEach _east;
	{
		_x addEventHandler ["Killed", {
			params ["_u", "_killer", "_instigator"];
			private _k = [_instigator, _killer] select (isNull _instigator);
			["kill", (time - AA_t0) call AA_r2, _u getVariable ["AA_id", []], _k getVariable ["AA_id", []]] call AA_log;
		}];
	} forEach (_west + _east);
	["site", _i, _base, _c, _arm, attackEnabled _gw, combatMode _gw] call AA_log;
	AA_tracks pushBack [_i, _west, _east];
	AA_westAll append _west;
	_objects append _west;
	_objects append _east;
	_all append _west;
	_all append _east;
};
private _ok = [_all] call AA_waitInit;
["ready", _ok, time - AA_t0] call AA_log;

AA_pulseLog = {
	params ["_u", "_why"];
	private _cmd = currentCommand _u;
	if !([_u] call AA_pulse) exitWith { false };
	["p", (time - AA_t0) call AA_r2, _u getVariable ["AA_id", []], _why, _cmd, currentCommand _u] call AA_log;
	true
};
AA_inAttack = { currentCommand _this in ["ATTACK", "ATTACKFIRE", "ATTACK AND FIRE"] };

// Loaded arms: mirror cover claims and travel commands, and apply the travel intervention.
if (AA_loaded) then {
	AA_origClaim = bcombat_fnc_cover_claim_move;
	bcombat_fnc_cover_claim_move = {
		private _id = (_this select 0) getVariable ["AA_id", []];
		if (_id isNotEqualTo []) then {
			private _p = _this select 2;
			["claim", (time - AA_t0) call AA_r2, _id, [(_p select 0) call AA_r1, (_p select 1) call AA_r1], currentCommand (_this select 0)] call AA_log;
		};
		_this call AA_origClaim;
	};
	AA_origTravel = bcombat_fnc_cover_travel;
	bcombat_fnc_cover_travel = {
		if (canSuspend) exitWith { [bcombat_fnc_cover_travel, _this] call CBA_fnc_directCall };
		private _u = _this select 0;
		private _id = _u getVariable ["AA_id", []];
		private _before = currentCommand _u;
		if (_id isNotEqualTo [] && { (_id select 1) == "w" } && { AA_arm in ["pulse", "commit", "lease"] } && { _u call AA_inAttack }) then {
			[_u, "travel"] call AA_pulseLog;
		};
		private _r = _this call AA_origTravel;
		if (_id isNotEqualTo []) then {
			private _p = _this select 1;
			["tr", (time - AA_t0) call AA_r2, _id, [(_p select 0) call AA_r1, (_p select 1) call AA_r1], _r, _before, currentCommand _u] call AA_log;
		};
		_r
	};
};

// Watchdogs run every frame, before the sampler sees the frame's state.
if (_arm in ["noatk", "commit", "lease"]) then {
	AA_watchdog = addMissionEventHandler ["EachFrame", {
		{
			if (alive _x && { _x call AA_inAttack }) then {
				if (AA_arm == "noatk") then { [_x, "suppress"] call AA_pulseLog; continue };
				private _task = [_x] call bcombat_fnc_task_get_name;
				private _hold = [_x] call bcombat_fnc_cover_hold;
				if (_task == "bcombat_fnc_task_move_to_cover") then {
					if (AA_arm == "commit") then { [_x, "move"] call AA_pulseLog; };
					continue
				};
				if (_hold isNotEqualTo []) then { [_x, "hold"] call AA_pulseLog; };
			};
		} forEach AA_westAll;
	}];
};

// Exposure observer: once a second, for each living west soldier, the most visible line from a living east
// soldier's eyes to the west soldier's eyes, and to its aim point (centre mass): [eye, body], -1 when dead.
// Eyes visible with the body hidden is protected observation. Written as its own rows ("x").
AA_nextExposure = 0;
AA_exposure = addMissionEventHandler ["EachFrame", {
	if (time < AA_nextExposure) exitWith {};
	AA_nextExposure = time + 1;
	private _t = (time - AA_t0) call AA_r2;
	{
		_x params ["_site", "_west", "_east"];
		private _shooters = _east select { alive _x };
		private _row = _west apply {
			private _w = _x;
			if (!alive _w) then { -1 } else {
				private _eye = 0;
				private _body = 0;
				{
					private _from = eyePos _x;
					_eye = _eye max ([_x, "VIEW", _w] checkVisibility [_from, eyePos _w]);
					_body = _body max ([_x, "VIEW", _w] checkVisibility [_from, aimPos _w]);
				} forEach _shooters;
				[_eye call AA_r2, _body call AA_r2]
			}
		};
		["x", _t, _site, _row, count _shooters] call AA_log;
	} forEach AA_tracks;
}];

AA_t0 = time;
{
	_x params ["_site", "_west", "_east"];
	{ _x reveal [_east select 0, 2]; } forEach _west;
	{ _x reveal [_west select 0, 2]; } forEach _east;
} forEach AA_tracks;
call AA_startSampler;
private _deadline = time + _window;
waitUntil {
	sleep 1;
	time > _deadline || { (AA_tracks findIf { _x params ["", "_w", "_e"]; (_w findIf { alive _x }) >= 0 && { (_e findIf { alive _x }) >= 0 } }) < 0 }
};
["over", (time - AA_t0) call AA_r2] call AA_log;
if (!isNil "AA_watchdog") then { removeMissionEventHandler ["EachFrame", AA_watchdog]; };
removeMissionEventHandler ["EachFrame", AA_exposure];
{
	_x params ["_site", "_west"];
	private _g = group (_west select 0);
	["post", _site, attackEnabled _g, combatMode _g, (_west select { alive _x }) apply { unitCombatMode _x }] call AA_log;
} forEach AA_tracks;
[_objects] call AA_finish;
_ok
