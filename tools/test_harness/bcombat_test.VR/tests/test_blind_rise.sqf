// How far a holder without a view rises to look at a place that a squadmate has reported (lib/blind_hold.sqf): no higher than he has to.
//   R1: Prone behind a fence that a kneel clears: he kneels and does not stand up in all that time, though from one knee
//       his weapon does not clear it.
//   R2: The same after a look that found nobody.
//   R3: Kneeling behind that fence he has the view already and rises for nothing.
//   R4: Prone behind a barrier that only a standing man clears: he stands up.
//   R5: Under a mission's order to stay down he does not rise at all.
// And what he does once he has seen the enemy himself, from the kneel he took to look:
//   R6: Behind the fence he stands up to fire, and not before. Behind the lower one he fires from his knee.
//   R7: A mission orders him to kneel meanwhile: he does not stand, the look is over and the order stands.
//   R8: Standing would not clear his weapon either: the look is over and he goes down.
//   R9: A fight with the same enemy takes the look over: he does not stay on a knee from which he cannot fire.
(call compile preprocessFileLineNumbers "tests\blind_hold_helpers.sqf") params ["_make", "_begin"];
private _names = ["bcombat_degradation_distance", "bcombat_allow_initiative", "bcombat_allow_halt_cover", "bcombat_allow_contact_cover", "bcombat_corner_routine", "bcombat_fnc_blind_seen_ago"];
private _saved = _names apply { [_x, missionNamespace getVariable _x] };
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = false;
bcombat_allow_halt_cover = false;
bcombat_allow_contact_cover = false;
bcombat_corner_routine = false;

// Beyond 50 m Arma may take 20 s to notice a man in plain view. So the test says when he has. Where he is to fire the enemy walks, and
// Arma takes a second or two as a rule. He is asked to have fired where Arma has had the enemy in view for three seconds.
BCT_brAgo = -1;
private _real = bcombat_fnc_blind_seen_ago;
bcombat_fnc_blind_seen_ago = { BCT_brAgo };

private _all = [];
{
	_x params ["_label", "_site", "_wall", "_wallAt", "_holderAt", "_lies", "_expected", ["_case", ""]];
	BCT_brAgo = -1;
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
		private _state = _u getVariable ["bcombat_fire_state", createHashMap];
		private _goal = ["STAND", "CROUCH"] select (_expected == "Middle");
		private _up = [{ stance _u == _goal }, 6] call BCT_waitUntil;
		[_up, format ["%1: he rises (%2)", _label, BCT_brSeen]] call BCT_assertTrue;
		private _peek = { _u getVariable ["bcombat_peek_stance", ""] };
		private _over = { !([_u] call bcombat_fnc_has_task) };
		if (_case in ["stands", "stays"]) then {
			_e enableAI "ALL";
			{ _e disableAI _x; } forEach ["TARGET", "AUTOTARGET", "AUTOCOMBAT", "FSM", "WEAPONAIM"];
			_e setBehaviour "CARELESS";
			_e forceWalk true;
			_e doMove (_e getPos [30, 90]);
		};
		if (_case != "") then {
			sleep 1.5;
			[["STAND" in BCT_brSeen, _state getOrDefault ["visible", false], "opening" in _state], [false, false, true], _label + ": he kneels as long as he has not seen the enemy"] call BCT_assertEqual;
			switch (_case) do {
				case "ordered": { _u setUnitPos "MIDDLE"; };
				case "slit": {
					// A slit for the eyes of a man on one knee: above it a wall higher than a standing man.
					private _board = createVehicle ["Land_CncWall4_F", _site, [], 0, "CAN_COLLIDE"];
					_board enableSimulationGlobal false;
					_board setPosATL (_site vectorAdd [0, 0.6, 1.15]);
					_all pushBack _board;
				};
				case "fight": {
					isNil {
						[[_u, "bcombat_fnc_task_fire", bcombat_task_prio_hit_return_fire, [_e, 1]] call bcombat_fnc_task_set, _label + " fixture: the fight takes the look over"] call BCT_assertTrue;
						[[(_u getVariable ["bcombat_fire_state", createHashMap]) isEqualRef _state, (call _peek) != "Middle"], [true, true], _label + ": he does not keep the kneel"] call BCT_assertEqual;
					};
				};
			};
			sleep 0.1;
			if (_case != "fight") then { BCT_brAgo = 0.2; };
		};
		if (_case in ["stands", "stays"]) then {
			private _to = [["CROUCH", "Middle"], ["STAND", "Up"]] select (_case == "stands");
			private _fires = [{ _state getOrDefault ["visible", false] && { stance _u == (_to select 0) } }, 10] call BCT_waitUntil;
			[[_fires, call _peek], [true, _to select 1], format ["%1: he has the enemy as his target and is up as far as he must be (%2)", _label, BCT_brSeen]] call BCT_assertEqual;
			private _changes = [];
			private _inView = 0;
			private _last = time;
			[{
				private _now = call _peek;
				_changes pushBackUnique _now;
				private _ago = [_u, _e] call _real;
				if (_now != "" && { _ago >= 0 } && { _ago < 1 }) then { _inView = _inView + time - _last; };
				_last = time;
				call _over
			}, 25, 0.02] call BCT_waitUntil;
			[_changes - [""], [_to select 1], _label + ": he does not go down and up again"] call BCT_assertEqual;
			private _fired = _u getVariable ["bcombat_fire_time", -1] > 0;
			diag_log text format ["[blind rise] %1: in view for %2 s, fired %3", _label, _inView toFixed 1, _fired];
			[_inView < 3 || { _fired }, format ["%1: he has fired, with the enemy in view for %2 s", _label, _inView]] call BCT_assertTrue;
		};
		if (_case == "fight") then { [{ (call _peek) == "Up" || { call _over } }, 4] call BCT_waitUntil; };
		if (_case in ["ordered", "slit"]) then {
			[[_over, 1.5] call BCT_waitUntil, _label + ": the look is over"] call BCT_assertTrue;
			sleep 1.5;
			[[call _peek, toUpperANSI (unitPos _u)], ["", ["AUTO", "MIDDLE"] select (_case == "ordered")], _label + ": his stance is no longer the look's"] call BCT_assertEqual;
		};
		if (_case == "") then { [[_over, 25] call BCT_waitUntil, _label + ": the look ends"] call BCT_assertTrue; };
		removeMissionEventHandler ["EachFrame", _eye];
		diag_log text format ["[blind rise] %1: stances %2, then %3", _label, BCT_brSeen, stance _u];
		if (_goal == "CROUCH" && { !(_case in ["stands", "fight"]) }) then { ["STAND" in BCT_brSeen, format ["%1: he never stands up (%2)", _label, BCT_brSeen]] call BCT_assertFalse; };
	};
	bcombat_allow_initiative = false;
	// In the open, and walking, he would become the target of the next one, and an enemy whom a man sees himself ends his look.
	_e setCaptive true;
} forEach [
	["R1", [3300, 7000, 0], "Land_BagFence_Long_F", [0, 0, 0], [0, -1.6, 0], true, "Middle"],
	["R3", [3300, 7150, 0], "Land_BagFence_Long_F", [0, 0, 0], [0, -1.6, 0], false, ""],
	["R4", [3300, 7300, 0], "Land_HBarrier_3_F", [0, 0, -0.23], [0, -2.84, 0], true, "Up"],
	["R6", [3300, 7450, 0], "Land_BagFence_Long_F", [0, 0, 0], [0, -1.6, 0], true, "Middle", "stands"],
	["R6 lower", [3300, 7600, 0], "Land_CncBarrier_F", [0, 0, 0], [0, -1.6, 0], true, "Middle", "stays"],
	["R7", [3300, 7750, 0], "Land_BagFence_Long_F", [0, 0, 0], [0, -1.6, 0], true, "Middle", "ordered"],
	["R8", [3300, 7900, 0], "Land_BagFence_Long_F", [0, 0, 0], [0, -1.6, 0], true, "Middle", "slit"],
	["R9", [3300, 8050, 0], "Land_BagFence_Long_F", [0, 0, 0], [0, -1.6, 0], true, "Middle", "fight"]
];
BCT_brWho = nil;
BCT_brSeen = nil;
BCT_brAgo = nil;
[_all select { !isNull _x }] call BCT_cleanup;
{ missionNamespace setVariable _x; } forEach _saved;
bcombat_player_positions_until = -1;
