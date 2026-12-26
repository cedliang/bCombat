// How far a holder without a view rises to look at a place that a squadmate has reported (lib/blind_hold.sqf): no higher than he has to.
//   R1: Prone behind a fence that a kneel clears: he kneels and does not stand up in all that time, though from one knee
//       his weapon does not clear it. The same behind a lower one that it clears.
//   R2: The same after a look that found nobody.
//   R3: Kneeling behind that fence he has the view already and rises for nothing.
//   R4: Prone behind a barrier that only a standing man clears: he stands up.
//   R5: Under a mission's order to stay down he does not rise at all.
(call compile preprocessFileLineNumbers "tests\blind_hold_helpers.sqf") params ["_make", "_begin"];
private _names = ["bcombat_degradation_distance", "bcombat_allow_initiative", "bcombat_allow_halt_cover", "bcombat_allow_contact_cover", "bcombat_corner_routine"];
private _saved = _names apply { [_x, missionNamespace getVariable _x] };
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = false;
bcombat_allow_halt_cover = false;
bcombat_allow_contact_cover = false;
bcombat_corner_routine = false;

private _all = [];
{
	_x params ["_label", "_site", "_wall", "_wallAt", "_holderAt", "_lies", "_expected"];
	// Hides the enemy from him until he has his stance.
	private _screen = createVehicle ["Land_CncWall4_F", _site vectorAdd _holderAt vectorAdd [0, 0.9, 0], [], 0, "CAN_COLLIDE"];
	_screen setPosATL (_site vectorAdd _holderAt vectorAdd [0, 0.9, 0]);
	([_site, true, _wall, _wallAt, _holderAt] call _make) params ["_u", "_mate", "_e", "_objects"];
	_all append ([_u, _mate, _e, _screen] + _objects);
	if (_lies) then {
		// He lies as bCombat has put him.
		_u setUnitPos "AUTO";
		_u setUnitPosWeak "DOWN";
		_u setVariable ["bcombat_stance", "Down"];
		[[{ stance _u == "PRONE" && { currentCommand _u == "STOP" } }, 10] call BCT_waitUntil, _label + " fixture: he lies"] call BCT_assertTrue;
	};
	deleteVehicle _screen;
	sleep 1;
	[[{ private _age = [_mate, _e] call bcombat_fnc_blind_sight_age; _age >= 0 && { _age < 1 } }, 10] call BCT_waitUntil, _label + " fixture: the squadmate sees the enemy"] call BCT_assertTrue;
	private _place = { ([_u, [_u targetKnowledge _e, time] call bcombat_fnc_knowledge_from_raw] call bcombat_fnc_anchor_from_knowledge) select 1 };
	private _placed = [{ _u reveal [_e, 4]; (call _place) distance (aimPos _e) < 0.5 }, 10] call BCT_waitUntil;
	[_placed, format ["%1 fixture: he has the enemy's place from his squad (%2, %3)", _label, call _place, aimPos _e]] call BCT_assertTrue;
	private _shown = {
		private _place = (call _place) vectorAdd [0, 0, -bcombat_blind_kneel_drop];
		([_u, "VIEW", _e] checkVisibility [(getPosASL _u) vectorAdd [0, 0, (bcombat_stance_heights get _this) select 1], _place]) > bcombat_visibility_threshold
	};
	private _offered = {
		private _blind = [_u] call bcombat_fnc_blind_situation;
		private _options = [["continue", 0]];
		private _s = createHashMapFromArray [["unit", _u], ["level", 0], ["bold", 0.5], ["stance", [_u] call bcombat_fnc_stance_get], ["options", _options]];
		if (count _blind > 0) then { [_s, _blind] call bcombat_fnc_blind_offer; };
		private _look = _options select { _x select 0 == "look" };
		if (_look isEqualTo []) then { "" } else { (_look select 0 select 2) select 2 }
	};
	BCT_brWho = _u;
	BCT_brSeen = [];
	private _eye = -1;
	private _said = "";
	bcombat_allow_initiative = true;
	isNil {
		[["Down", "Middle", "Up"] apply { _x call _shown }, [false, _label != "R4", true], _label + " fixture: what each stance shows"] call BCT_assertEqual;
		[_u, _mate, _e, 0] call _begin;
		_u enableAI "PATH";
		(group _u) setCombatMode "YELLOW";
		_u setUnitCombatMode "YELLOW";
		if (!_lies) then { _u setUnitPos "AUTO"; };
		[call _offered, _expected, _label + ": the rise that is offered"] call BCT_assertEqual;
		if (!_lies) exitWith {};
		_u setVariable ["bcombat_initiative", [time - 40, 1, "fire"]];
		[call _offered, _expected, _label + " (R2): the same after a look that found nobody"] call BCT_assertEqual;
		_u setVariable ["bcombat_initiative", nil];
		_u setUnitPos "DOWN";
		_u setVariable ["bcombat_stance", nil];
		[call _offered, "", _label + " (R5): a mission's order to stay down"] call BCT_assertEqual;
		_u setUnitPos "AUTO";
		_u setUnitPosWeak "DOWN";
		_u setVariable ["bcombat_stance", "Down"];
		_said = [_u, objNull, true, false, true] call bcombat_fnc_initiative_try;
		_eye = addMissionEventHandler ["EachFrame", { BCT_brSeen pushBackUnique (stance BCT_brWho); }];
	};
	if (_lies) then {
		[_said, "fire", _label + ": he takes the look"] call BCT_assertEqual;
		private _up = [{ stance _u == (["STAND", "CROUCH"] select (_expected == "Middle")) }, 6] call BCT_waitUntil;
		private _ended = [{ !([_u] call bcombat_fnc_has_task) }, 25] call BCT_waitUntil;
		removeMissionEventHandler ["EachFrame", _eye];
		// Beyond 50 m Arma may take 20 s to notice a man in plain view, so his own sight is not asked for.
		diag_log text format ["[blind rise] %1: stances %2, own sight %3", _label, BCT_brSeen, (_u targetKnowledge _e) select 2];
		[[_up, _ended], [true, true], format ["%1: he rises and the look ends (%2)", _label, BCT_brSeen]] call BCT_assertEqual;
		if (_expected == "Middle") then { ["STAND" in BCT_brSeen, format ["R1 he never stands up (%1)", BCT_brSeen]] call BCT_assertFalse; };
	};
	bcombat_allow_initiative = false;
} forEach [
	["R1", [3300, 7000, 0], "Land_BagFence_Long_F", [0, 0, 0], [0, -1.6, 0], true, "Middle"],
	["R1 lower", [3300, 7450, 0], "Land_CncBarrier_F", [0, 0, 0], [0, -1.6, 0], true, "Middle"],
	["R3", [3300, 7150, 0], "Land_BagFence_Long_F", [0, 0, 0], [0, -1.6, 0], false, ""],
	["R4", [3300, 7300, 0], "Land_HBarrier_3_F", [0, 0, -0.23], [0, -2.84, 0], true, "Up"]
];
BCT_brWho = nil;
BCT_brSeen = nil;
[_all select { !isNull _x }] call BCT_cleanup;
{ missionNamespace setVariable _x; } forEach _saved;
bcombat_player_positions_until = -1;
