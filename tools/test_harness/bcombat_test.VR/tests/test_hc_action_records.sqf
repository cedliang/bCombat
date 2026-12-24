// The action records (lib/action.sqf) across machines. Every machine writes the records of its own soldiers.
//   H1: a soldier of the headless client runs to cover there: the whole chain, with ids of the client's machine number.
//   H2: a soldier handed to the client on the way: the server closes his action as "changed machine", once.
if !([{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 10, 0.2] call BCT_waitUntil) exitWith {
	["HC1 not connected"] call BCT_skip;
};
private _savedLevel = bcombat_action_record;
private _savedSteady = bcombat_allow_steady_travel;
bcombat_allow_steady_travel = false;
private _o = [7700, 1675, 0];
private _spawn = {
	params ["_pos"];
	private _s = [west, _pos] call BCT_spawnUnit;
	_s setPosATL _pos;
	_s allowDamage false;
	_s setDir 90;
	(group _s) setBehaviour "AWARE";
	(group _s) setCombatMode "BLUE";
	_s
};
private _a = [_o] call _spawn;
private _b = [_o vectorAdd [0, 30, 0]] call _spawn;
{ [[_x] call BCT_waitUnitInit, "soldier initialized"] call BCT_assertTrue; } forEach [_a, _b];
sleep 1;

BCT_actLines = [];
private _tap = ["bcombat_actionLine", { BCT_actLines pushBack _this }] call CBA_fnc_addEventHandler;
// As a benchmark switches them on: one event for every machine.
["bcombat_actionRecord", [1, "test_hc_action_records"]] call CBA_fnc_globalEvent;
[bcombat_action_record, 1, "the event sets the level on the server"] call BCT_assertEqual;

// H1
[(group _a) setGroupOwner owner HC1, "H1 handed to the client"] call BCT_assertTrue;
BCT_hcActReply = nil;
[[_a, _o vectorAdd [10, 0, 0]], {
	params ["_u", "_dest"];
	call compile preprocessFileLineNumbers "tests\helpers.sqf";
	BCT_hcActLines = [];
	private _tap = ["bcombat_actionLine", { BCT_hcActLines pushBack _this }] call CBA_fnc_addEventHandler;
	// The group arrives after its soldier, and a cover task needs both.
	private _ready = [{ local _u && { local group _u } && { _u getVariable ["bcombat_init_done", false] } && { bcombat_action_record == 1 } }, 15, 0.1] call BCT_waitUntil;
	private _started = [_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_dest, objNull, 2, createHashMap], objNull, "hit", -1]] call bcombat_fnc_task_set;
	[{ BCT_hcActLines findIf { (_x select 0) == "CLOSE" } >= 0 }, 30, 0.1] call BCT_waitUntil;
	["bcombat_actionLine", _tap] call CBA_fnc_removeEventHandler;
	BCT_hcActReply = [clientOwner, _ready, _started, BCT_hcActLines select { (_x select 0) in ["OPEN", "LEG", "CLOSE"] }];
	BCT_hcActLines = nil;
	publicVariableServer "BCT_hcActReply";
}] remoteExec ["spawn", owner HC1];

// H2, meanwhile
private _base = getPosATL _b;
[[_b, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_base vectorAdd [25, 0, 0], objNull, 2, createHashMap], objNull, "hit", -1]] call bcombat_fnc_task_set,
	"H2 the cover task should start"] call BCT_assertTrue;
[[{ _b distance2D _base > 3 }, 12, 0.05] call BCT_waitUntil, "H2 the soldier should be on his way"] call BCT_assertTrue;
[(group _b) setGroupOwner owner HC1, "H2 handed over on the way"] call BCT_assertTrue;
[[{ !local _b }, 10, 0.02] call BCT_waitUntil, "H2 the server let him go"] call BCT_assertTrue;
sleep 0.5;
private _openB = BCT_actLines select { (_x select 0) == "OPEN" && { (_x select 3) == netId _b } };
[count _openB, 1, "H2 one action on the server"] call BCT_assertEqual;
private _idB = (_openB param [0, []]) param [1, ""];
private _closeB = BCT_actLines select { (_x select 0) == "CLOSE" && { (_x select 1) isEqualTo _idB } };
[_closeB apply { _x select 3 }, ["changed machine"], format ["H2 closed as changed machine, once (%1)", _closeB]] call BCT_assertEqual;
[_idB select [0, 2], format ["%1:", clientOwner], "H2 the id carries the server's machine number"] call BCT_assertEqual;
[isNil { _b getVariable "bcombat_action" }, "H2 no record is left on the soldier"] call BCT_assertTrue;

// H1, back from the client
[[{ !isNil "BCT_hcActReply" }, 60, 0.1] call BCT_waitUntil, "H1 the client replied"] call BCT_assertTrue;
if (!isNil "BCT_hcActReply") then {
	BCT_hcActReply params ["_machine", "_ready", "_started", "_lines"];
	[[_machine, _ready, _started], [owner HC1, true, true], "H1 the client owned him, recorded and started the move"] call BCT_assertEqual;
	[_machine != clientOwner, "H1 the client's machine number differs from the server's"] call BCT_assertTrue;
	private _open = _lines select { (_x select 0) == "OPEN" };
	[count _open, 1, format ["H1 one action on the client (%1)", _lines]] call BCT_assertEqual;
	private _id = (_open param [0, []]) param [1, ""];
	[_id select [0, count str _machine + 1], format ["%1:", _machine], "H1 the id carries the client's machine number"] call BCT_assertEqual;
	[(_open param [0, []]) param [3, ""], netId _a, "H1 the soldier is named by his netId"] call BCT_assertEqual;
	[count (_lines select { (_x select 0) == "LEG" && { (_x select 1) isEqualTo _id } }) >= 1, format ["H1 an order went out (%1)", _lines]] call BCT_assertTrue;
	[(_lines select { (_x select 0) == "CLOSE" && { (_x select 1) isEqualTo _id } }) apply { _x select 3 }, ["arrived"], format ["H1 arrived, once (%1)", _lines]] call BCT_assertEqual;
};
BCT_hcActReply = nil;

["bcombat_actionRecord", [_savedLevel, "suite"]] call CBA_fnc_globalEvent;
[BCT_actLines findIf { (_x select 0) == "END" && { (_x select 3) == (_x select 4) } } >= 0, "the server's flush counts as many closed as opened"] call BCT_assertTrue;
["bcombat_actionLine", _tap] call CBA_fnc_removeEventHandler;
BCT_actLines = nil;
bcombat_allow_steady_travel = _savedSteady;
[[_a, _b]] call BCT_cleanup;
