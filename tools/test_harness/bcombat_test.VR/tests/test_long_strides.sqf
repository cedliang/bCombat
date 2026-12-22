// A soldier who stops on the squad's route plans his next stretch in AWARE and is back in COMBAT once the path arrives.
// Nobody gets an order, and orders for the squad win while he plans.
// Maintenance would keep starting strides of its own, so the setting is on only inside each check.
private _saved = [bcombat_allow_long_strides, bcombat_stride_leader_pause];
bcombat_allow_long_strides = false;
bcombat_stride_leader_pause = 0;
private _spawn = {
	params ["_base", "_n"];
	private _g = createGroup [west, true];
	private _team = [];
	for "_i" from 0 to (_n - 1) do {
		private _pos = _base vectorAdd [([0, 5, -5, 10, -10, 15] select _i), -5 * _i, 0];
		private _u = _g createUnit ["B_Soldier_F", _pos, [], 0, "NONE"];
		_u setPosATL _pos;
		_u setDir 0;
		_team pushBack _u;
	};
	{ [[_x] call BCT_waitUnitInit, "soldier initialized"] call BCT_assertTrue } forEach _team;
	_g setBehaviour "COMBAT";
	_g setCombatMode "YELLOW";
	private _wp = _g addWaypoint [_base vectorAdd [0, 600, 0], 0];
	_wp setWaypointType "MOVE";
	_team
};
// Runs _code unscheduled on the first soldier who is free to plan, so no maintenance pass can get in between.
private _with = {
	params ["_team", "_label", "_code", ["_pick", { true }]];
	private _seen = [{
		private _done = false;
		isNil {
			bcombat_allow_long_strides = true;
			private _i = _team findIf { (_x call _pick) && { [_x] call bcombat_fnc_can_stride } };
			if (_i >= 0) then { (_team select _i) call _code; _done = true };
			bcombat_allow_long_strides = false;
		};
		_done
	}, 30, 0.02] call BCT_waitUntil;
	[_seen, _label] call BCT_assertTrue;
	_seen
};

private _team = [[2300, 5100, 0], 6] call _spawn;
private _g = group (_team select 0);
private _wp = [_g, currentWaypoint _g];

// One condition at a time, each put back before the next.
[_team, "a free soldier to check", {
	private _u = _this;
	private _no = { [[_u] call bcombat_fnc_can_stride, _this] call BCT_assertFalse };
	bcombat_allow_long_strides = false;
	"setting off" call _no;
	bcombat_allow_long_strides = true;
	_u setVariable ["bcombat_suppression_level", 26];
	"suppressed" call _no;
	_u setVariable ["bcombat_suppression_level", 0];
	_u setVariable ["bcombat_fire_time", time];
	"just fired" call _no;
	_u setVariable ["bcombat_fire_time", nil];
	_u forceSpeed 2;
	"mission speed cap" call _no;
	_u forceSpeed -1;
	{
		_u disableAI _x;
		format ["mission lock on %1", _x] call _no;
		_u enableAI _x;
	} forEach ["AUTOCOMBAT", "PATH", "MOVE"];
	_u setVariable ["BIS_fnc_moduleRemoteControl_owner", _u];
	"remote control" call _no;
	_u setVariable ["BIS_fnc_moduleRemoteControl_owner", nil];
	[_u, objNull, [2300, 5700, 0], []] call bcombat_fnc_cover_claim_move;
	"cover owns his movement" call _no;
	[_u, "move"] call bcombat_fnc_owner_release;
	// Arma's own alarm for the squad, which lasts until the engine next looks. He reads COMBAT under it with or without an order.
	_g setCombatBehaviour "COMBAT";
	"alarmed squad" call _no;
	_u setCombatBehaviour "AWARE";
	[behaviour _u, "COMBAT", "the alarm outranks his order"] call BCT_assertEqual;
	"alarmed and never ordered to COMBAT" call _no;
	_u setCombatBehaviour "COMBAT";
	_g setCombatBehaviour "AWARE";
	_wp setWaypointType "HOLD";
	"hold waypoint" call _no;
	_wp setWaypointType "MOVE";
	[[_u] call bcombat_fnc_can_stride, "free again"] call BCT_assertTrue;
}] call _with;

[_team, "a free leader", {
	bcombat_stride_leader_pause = 5;
	_this setVariable ["bcombat_stride_stood", nil];
	[[_this] call bcombat_fnc_can_stride, "leader has only just stopped"] call BCT_assertFalse;
	(_this getVariable "bcombat_stride_stood") set [0, time - 6];
	[[_this] call bcombat_fnc_can_stride, "leader has stood long enough"] call BCT_assertTrue;
	(_this getVariable "bcombat_stride_stood") set [1, (getPosATL _this) vectorAdd [2, 0, 0]];
	[[_this] call bcombat_fnc_can_stride, "his time elsewhere does not count"] call BCT_assertFalse;
	bcombat_stride_leader_pause = 0;
	private _at = waypointPosition _wp;
	_wp setWaypointPosition [_at vectorAdd [200, 0, 0], 0];
	[[_this] call bcombat_fnc_can_stride, "old plan after an edit"] call BCT_assertFalse;
	_wp setWaypointPosition [_at, 0];
}, { _this == leader _this }] call _with;

// The borrowed moment. Command, plan and squadmates stay as they were.
BCT_paths = [];
private _subject = objNull;
[_team, "a leader who plans", {
	_subject = _this;
	private _before = [currentCommand _this, expectedDestination _this];
	private _others = _team - [_this];
	_this addEventHandler ["PathCalculated", {
		params ["_u", "_path"];
		if (behaviour _u == "AWARE") then { BCT_paths pushBack (_u distance2D (_path select -1)) };
	}];
	[[_this] call bcombat_fnc_stride_try, "stride starts"] call BCT_assertTrue;
	[behaviour _this, "AWARE", "behaviour borrowed"] call BCT_assertEqual;
	[[currentCommand _this, expectedDestination _this], _before, "no order given"] call BCT_assertEqual;
	[_others findIf { behaviour _x == "AWARE" && { isNil { _x getVariable "bcombat_stride" } } }, -1, "squad keeps its behaviour"] call BCT_assertEqual;
	[[_this] call bcombat_fnc_stride_try, "one at a time per soldier"] call BCT_assertFalse;
}, { _this == leader _this }] call _with;
[[{ isNil { _subject getVariable "bcombat_stride" } }, 2, 0.01] call BCT_waitUntil, "stride ends"] call BCT_assertTrue;
[behaviour _subject, "COMBAT", "behaviour given back"] call BCT_assertEqual;
[BCT_paths isNotEqualTo [] && { selectMax BCT_paths > 100 }, format ["planned well beyond the next cover %1", BCT_paths]] call BCT_assertTrue;

// Orders for the squad while one soldier plans.
{
	private _order = _x;
	[_team, format ["a soldier planning when %1 arrives", _order], {
		_subject = _this;
		[[_this] call bcombat_fnc_stride_try, "stride starts"] call BCT_assertTrue;
		_g setBehaviour _order;
	}] call _with;
	sleep 2;
	[_team findIf { behaviour _x != _order }, -1, format ["%1 reached everyone %2", _order, _team apply { behaviour _x }]] call BCT_assertEqual;
	_g setBehaviour "COMBAT";
} forEach ["AWARE", "STEALTH"];

// The squad goes back to AWARE while he plans, and Arma alarms it at the same moment. Its COMBAT has to stay temporary.
[_team, "a soldier planning when the alarm goes", {
	[[_this] call bcombat_fnc_stride_try, "stride starts"] call BCT_assertTrue;
	_g setBehaviour "AWARE";
	_g setCombatBehaviour "COMBAT";
	[_this] call bcombat_fnc_stride_end;
	[[behaviour _this, combatBehaviour _this], ["COMBAT", "AWARE"], "no lasting COMBAT"] call BCT_assertEqual;
	_g setCombatBehaviour "AWARE";
	_g setBehaviour "COMBAT";
}] call _with;

// A death in the middle leaves nothing behind.
[_team, "a follower who dies planning", {
	_subject = _this;
	[_this] call bcombat_fnc_stride_try;
	_this setDamage 1;
}, { _this != leader _this }] call _with;
sleep 1.5;
[isNil { _subject getVariable "bcombat_stride" }, "record cleared on death"] call BCT_assertTrue;

// The waypoint stays the only destination.
private _east = (getPosATL leader _g) vectorAdd [250, 0, 0];
_wp setWaypointPosition [_east, 0];
sleep 6;
[((expectedDestination leader _g) select 0) distance2D _east < 3, "leader takes the edited route"] call BCT_assertTrue;
[_team] call BCT_cleanup;

// Somebody has to stay in COMBAT to show a new order, so a pair takes turns and a lone soldier never plans this way.
private _pair = [[3300, 5100, 0], 2] call _spawn;
[_pair, "one of a pair", {
	[[_this] call bcombat_fnc_stride_try, "first of the pair"] call BCT_assertTrue;
	private _other = (_pair - [_this]) select 0;
	[[_other] call bcombat_fnc_can_stride, "second waits"] call BCT_assertFalse;
}] call _with;
[_pair] call BCT_cleanup;
private _solo = [[4300, 5100, 0], 1] call _spawn;
private _alone = [{
	private _free = false;
	isNil {
		bcombat_allow_long_strides = true;
		_free = [_solo select 0] call bcombat_fnc_can_stride;
		bcombat_allow_long_strides = false;
	};
	_free
}, 10, 0.05] call BCT_waitUntil;
[_alone, "nobody left to show an order"] call BCT_assertFalse;
[_solo] call BCT_cleanup;

bcombat_allow_long_strides = _saved select 0;
bcombat_stride_leader_pause = _saved select 1;
BCT_paths = nil;
