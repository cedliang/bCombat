// The corner routine (lib/corner.sqf, lib/step.sqf) across machines.
//   K1: a soldier hidden at his corner goes to the headless client and comes back. Nobody holds his fire over there, nor back
//       here. Nothing of the routine is left on either machine.
//   K2: the same in the middle of a step.
//   K3: a soldier of the headless client is seated there, comes out and goes back. At the end of the hold everything is returned.
//   K4: a soldier who leans on the headless client is taken by a player (remoteControl, as Zeus does it, and selectPlayer) and given
//       back 4 s later. While he is taken no command is given on him. Then he comes out of the lean.
if !([{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 10, 0.2] call BCT_waitUntil) exitWith {
	["HC1 not connected"] call BCT_skip;
};
private _saved = [bcombat_degradation_distance, bcombat_allow_grenades];
bcombat_degradation_distance = -1;
bcombat_allow_grenades = false;
BCT_hcCornerSaved = nil;
{
	BCT_hcCornerSaved = [bcombat_degradation_distance, bcombat_allow_grenades];
	bcombat_degradation_distance = -1;
	bcombat_allow_grenades = false;
} remoteExecCall ["call", owner HC1];
bcombat_player_positions_until = -1;

private _lanes = [[["hidden", "corner", 1], ["stepping", "corner", 1], ["client", "corner", 1]], [345, 2900, 0]] call compile preprocessFileLineNumbers "tests\corner_fixture.sqf";
private _all = [];
{ _all append ([_x get "u", _x get "e"] + (_x get "things")); } forEach _lanes;
{ [[_x get "u", 8] call BCT_waitUnitInit, "unit init"] call BCT_assertTrue; } forEach _lanes;
_lanes params ["_hidden", "_stepping", "_client"];

// What the machine that owns him now says of a soldier: [features off, state of the routine, step, fire held].
BCT_hcCornerSay = {
	params ["_u"];
	[["MOVE", "FIREWEAPON"] select { !(_u checkAIFeature _x) }, [_u] call bcombat_fnc_corner_state, [_u] call bcombat_fnc_step_active,
		[_u] call bcombat_fnc_corner_down]
};
publicVariable "BCT_hcCornerSay";

// K3 goes on over there, meanwhile.
BCT_hcCornerReply = nil;
[(group (_client get "u")) setGroupOwner owner HC1, "K3 handed to the client"] call BCT_assertTrue;
[[_client get "u", _client get "e", _client get "origin"], {
	params ["_u", "_e", "_origin"];
	call compile preprocessFileLineNumbers "tests\helpers.sqf";
	[[]] call compile preprocessFileLineNumbers "tests\corner_fixture.sqf";
	private _ready = [{ local _u && { local group _u } && { _u getVariable ["bcombat_init_done", false] } }, 15, 0.1] call BCT_waitUntil;
	doStop _u;
	_u setUnitPosWeak "Middle";
	_u setVariable ["bcombat_stance", "Middle"];
	[{ currentCommand _u == "STOP" && { ([_u] call bcombat_fnc_step_pose) == "Middle" } }, 14] call BCT_waitUntil;
	private _lane = createHashMapFromArray [["label", "client"], ["origin", _origin], ["mirror", 1], ["mode", "YELLOW"], ["seconds", 40], ["u", _u], ["e", _e], ["rounds", 0], ["hits", 0], ["hidden", 0]];
	isNil {
		// A client that has just joined can get the settings of the server after the test has set its own.
		bcombat_degradation_distance = -1;
		bcombat_allow_grenades = false;
		[_lane] call BCT_cornerHold;
	};
	private _r = _u getVariable ["bcombat_corner", createHashMap];
	_lane set ["record", _r];
	private _hushed = false;
	[{ _hushed = _hushed || { [_u] call bcombat_fnc_corner_down }; (_r getOrDefault ["turns", 0]) >= 1 }, 30, 0.02] call BCT_waitUntil;
	private _state = [_lane] call BCT_cornerState;
	isNil { [_u, "move"] call bcombat_fnc_owner_release; };
	private _after = [_u] call BCT_hcCornerSay;
	BCT_hcCornerReply = [_ready, _hushed, _r getOrDefault ["seats", 0], _r getOrDefault ["turns", 0], _after, _state];
	publicVariableServer "BCT_hcCornerReply";
}] remoteExec ["spawn", owner HC1];

private _kneeling = [{ [_hidden, _stepping] findIf { currentCommand (_x get "u") != "STOP" || { ([_x get "u"] call bcombat_fnc_step_pose) != "Middle" } } < 0 }, 14] call BCT_waitUntil;
[_kneeling, "both soldiers kneel under their STOP"] call BCT_assertTrue;
isNil { { [_x] call BCT_cornerHold; } forEach [_hidden, _stepping]; };

// Each is handed over in the moment the case is about, within the frame that shows it.
private _asked = {
	params ["_u"];
	BCT_hcCornerSaid = nil;
	[[_u], {
		params ["_u"];
		call compile preprocessFileLineNumbers "tests\helpers.sqf";
		private _there = [{ local _u && { local group _u } && { _u getVariable ["bcombat_init_done", false] } }, 15, 0.1] call BCT_waitUntil;
		BCT_hcCornerSaid = [_there] + ([_u] call BCT_hcCornerSay);
		publicVariableServer "BCT_hcCornerSaid";
	}] remoteExec ["spawn", owner HC1];
	[{ !isNil "BCT_hcCornerSaid" }, 25, 0.1] call BCT_waitUntil;
	if (isNil "BCT_hcCornerSaid") then { [] } else { BCT_hcCornerSaid }
};
{
	_x params ["_case", "_lane", "_when"];
	private _u = _lane get "u";
	private _before = [];
	private _went = false;
	private _came = [{
		if (!_went && { _u call _when }) then {
			_before = [_u] call BCT_hcCornerSay;
			_went = (group _u) setGroupOwner owner HC1;
		};
		_went
	}, 25, 0.005] call BCT_waitUntil;
	[_came, format ["%1 fixture: the moment came (%2)", _case, [_lane] call BCT_cornerState]] call BCT_assertTrue;
	[[{ !local _u }, 10, 0.02] call BCT_waitUntil, _case + " the server let him go"] call BCT_assertTrue;
	private _said = [_u] call _asked;
	[_said, [true, [], "", false, false], format ["%1 on the client everything is on and nothing of the routine is there (here before: %2)", _case, _before]] call BCT_assertEqual;
	[(_lane get "record") getOrDefault ["result", "none"] != "none", _case + " his record here has ended. " + ([_lane] call BCT_cornerState)] call BCT_assertTrue;
	(group _u) setGroupOwner 2;
	[[{ local _u && { local group _u } && { _u getVariable ["bcombat_init_done", false] } }, 15, 0.1] call BCT_waitUntil, _case + " he is back"] call BCT_assertTrue;
	[[{ ([_u] call BCT_hcCornerSay) isEqualTo [[], "", false, false] }, 5, 0.1] call BCT_waitUntil,
		format ["%1 back here everything is on again (%2, before %3)", _case, [_u] call BCT_hcCornerSay, _before]] call BCT_assertTrue;
} forEach [
	["K2", _stepping, { [_this] call bcombat_fnc_step_active }],
	["K1", _hidden, { ([_this] call bcombat_fnc_corner_state) == "hold" && { [_this] call bcombat_fnc_corner_down } }]
];

[[{ !isNil "BCT_hcCornerReply" }, 60, 0.1] call BCT_waitUntil, "K3 the client replied"] call BCT_assertTrue;
if (!isNil "BCT_hcCornerReply") then {
	BCT_hcCornerReply params ["_ready", "_hushed", "_seats", "_turns", "_after", "_state"];
	diag_log text ("[BCT_CORNER] on the client: " + _state);
	[_ready && { _hushed } && { _seats >= 1 } && { _turns >= 1 }, "K3 seated, hidden and out on the client. " + _state] call BCT_assertTrue;
	[_after, [[], "", false, false], "K3 with the hold everything is returned. " + _state] call BCT_assertEqual;
};

BCT_hcCornerTaken = nil;
{
	call compile preprocessFileLineNumbers "tests\helpers.sqf";
	private _me = player;
	private _rows = [];
	{
		private _way = _x;
		private _u = (createGroup [west, true]) createUnit ["B_Soldier_F", [345 + 20 * _forEachIndex, 3100, 0], [], 0, "CAN_COLLIDE"];
		_u allowDamage false;
		(group _u) setCombatMode "BLUE";
		[{ _u getVariable ["bcombat_init_done", false] }, 10] call BCT_waitUntil;
		doStop _u;
		_u setUnitPos "MIDDLE";
		[{ ([_u] call bcombat_fnc_step_pose) == "Middle" }, 12] call BCT_waitUntil;
		// The lean as the corner routine hands it over: the pose, its record and nobody else's claim.
		_u playMoveNow "AadjPknlMstpSrasWrflDleft";
		private _leans = { (animationState _u) find "aadjpknl" == 0 };
		private _leant = [_leans, 5, 0.02] call BCT_waitUntil;
		isNil {
			if (_way == "control") then { _me remoteControl _u; } else { selectPlayer _u; };
			_u setVariable ["bcombat_lean", ["LeanL", time, clientOwner], true];
			[_u, "corner"] call bcombat_fnc_lean_exit;
		};
		sleep 4;
		private _kept = call _leans && { (_u getVariable ["bcombat_lean", []]) isNotEqualTo [] };
		if (_way == "control") then { objNull remoteControl _u; } else { selectPlayer _me; };
		private _free = [{ !(call _leans) && { (_u getVariable ["bcombat_lean", []]) isEqualTo [] } }, 10, 0.05] call BCT_waitUntil;
		_rows pushBack [_way, _leant, _kept, _free];
		deleteVehicle _u;
	} forEach ["control", "player"];
	BCT_hcCornerTaken = _rows;
	publicVariableServer "BCT_hcCornerTaken";
} remoteExec ["spawn", owner HC1];
[{ !isNil "BCT_hcCornerTaken" }, 90, 0.1] call BCT_waitUntil;
[missionNamespace getVariable ["BCT_hcCornerTaken", []], [["control", true, true, true], ["player", true, true, true]],
	"K4 how he was taken, he leaned, the lean waited while he was taken, he is out of it afterwards"] call BCT_assertEqual;
BCT_hcCornerTaken = nil;
BCT_hcCornerReply = nil;
BCT_hcCornerSaid = nil;
BCT_hcCornerSay = nil;
{
	if (isNil "BCT_hcCornerSaved") exitWith {};
	BCT_hcCornerSaved params ["_distance", "_grenades"];
	bcombat_degradation_distance = _distance;
	bcombat_allow_grenades = _grenades;
	BCT_hcCornerSaved = nil;
} remoteExecCall ["call", owner HC1];
_saved params ["_distance", "_grenades"];
bcombat_allow_grenades = _grenades;
bcombat_degradation_distance = _distance;
{ deleteVehicle _x; } forEach (_all select { !(_x isKindOf "CAManBase") });
[_all select { _x isKindOf "CAManBase" }] call BCT_cleanup;
