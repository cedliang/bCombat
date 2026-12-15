// A private, unscored observation exercise. Every cover decision and
// subsequent movement belongs to the loaded addon or the engine.
params ["_case"];
private _live = _case == "live";
private _late = _case in ["apart","point"];
private _second = _case in ["again","personal"];
private _back = -1;
private _marked = false;
private _east = createGroup [east,true];
private _west = createGroup [west,true];
private _base = [2000,2000,0];
private _north = _base vectorAdd [0,510,0];
private _westward = _base vectorAdd [-390,105,0];
private _a = _west createUnit ["B_Soldier_F",_base,[],0,"NONE"];
private _b = _west createUnit ["B_Soldier_F",_base vectorAdd [5,-5,0],[],0,"NONE"];
private _pair = [_a,_b];
private _opponent = _east createUnit ["O_Soldier_F",_base vectorAdd [0,165,0],[],0,"NONE"];
private _walls = [];
private _place = {
	params ["_position"];
	private _obstacle = createVehicle ["Land_Stone_8m_F",_position,[],0,"CAN_COLLIDE"];
	_obstacle setDir 0;
	_obstacle setPosATL _position;
	_walls pushBack _obstacle;
};
private _notice = {
	params ["_text"];
	diag_log format ["[COVER_VIEW] %1 %2 %3",_case,time,_text];
	if (hasInterface) then { hintSilent _text; };
};
private _incoming = {
	params ["_actor"];
	_actor setVariable ["bcombat_suppression_level",100];
	[_actor,_opponent,getPosATL _opponent,1] call bcombat_fnc_bullet_incoming;
};
{
	_x allowDamage false;
	_x allowFleeing 0;
	_x setDir 0;
	if (!_live) then {
		_x disableAI "AUTOCOMBAT";
		_x setUnitPos "UP";
	};
} forEach _pair;
_west setCombatMode (["BLUE","YELLOW"] select _live);
_west setBehaviour "AWARE";
_opponent allowDamage false;
_opponent allowFleeing 0;
_opponent setDir 180;
_opponent disableAI "PATH";
if (_live) then {
	{ [_base vectorAdd _x] call _place; } forEach [[-11,6,0],[13,3,0],[10,35,0],[-10,50,0]];
	_east setBehaviour "COMBAT";
	_east setCombatMode "YELLOW";
} else {
	_opponent disableAI "ALL";
	_east setCombatMode "BLUE";
};
BCP_actors = _pair;
private _until = time + 8;
waitUntil { sleep 0.1; time > _until || { _pair findIf { !(_x getVariable ["bcombat_init_done",false]) } < 0 } };
private _ready = _pair findIf { !(_x getVariable ["bcombat_init_done",false]) } < 0;
if (!_live) then { _a reveal [_opponent,4]; };
private _wp = _west addWaypoint [_north,0];
["North is ahead. L is the original leader. P is the partner."] call _notice;
if (!_live) then {
	_until = time + 6;
	waitUntil { sleep 0.05; time > _until || { currentCommand _a == "MOVE" && {
		(expectedDestination _a select 0) distance2D _north < 0.15
	} } };
	_ready = _ready && { currentCommand _a == "MOVE" } && { (expectedDestination _a select 0) distance2D _north < 0.15 };
	if (_case == "point") then { _pair doMove _north; };
	sleep 4;
};
private _start = time;
private _cues = 0;
isNil {
	_start = time;
	if (!_live) then {
		if (!_late) then { [(getPosATL _a) vectorAdd [-12,0,0]] call _place; };
		if (_case != "edit" && { !_second }) then { [(getPosATL _b) vectorAdd [12,0,0]] call _place; };
		if (_case == "leader" || _second) then { [_a] call _incoming; };
		if (_case != "edit" && { !_second }) then { [_b] call _incoming; };
		if (_case in ["partner","edit"]) then { [_a] call _incoming; };
		if (_case == "edit") then { _wp setWaypointPosition [_base vectorAdd [-200,160,0],0]; };
		_cues = [2,1] select (_late || _second || _case == "edit");
	};
};
[switch (_case) do {
	case "live": { "Live contact. Watch for initiative, pauses and shots from shelter." };
	case "leader": { "Independent cues. Leader first, then partner in the same frame." };
	case "partner": { "Independent cues. Partner first, then leader in the same frame." };
	case "point": { "Both have a fixed Move to the north waypoint. Watch the partner leave first." };
	case "apart": { "Editable north route. Watch the partner leave first." };
	case "again"; case "personal": { "L reacts first. P will receive an independent cue after ten seconds." };
	default { "Objective changed during the first reaction. Watch for a new decision." };
}] call _notice;
private _withdraw = [30,35] select _live;
private _change = [42,58] select _live;
if (_second) then { _withdraw = 50; _change = 70; };
private _edited = false;
private _next = 0;
private _positions = [];
waitUntil {
	sleep 0.1;
	private _t = time - _start;
	if (_second && { _cues < 3 }) then {
		if (_t >= 10 && { _cues == 1 }) then {
			[(getPosATL _b) vectorAdd [12,0,0]] call _place;
			[_b] call _incoming;
			_cues = 2;
			["P just received a cue. Watch for L to leave the first shelter."] call _notice;
		};
		if (_back < 0) then {
			private _returned = (_a getVariable ["bcombat_owner_log",[]]) findIf {
				(_x select 1) == "cover" && { (_x select 2) == "released" } && { (_x select 4) == "doFollow self" }
			} >= 0;
			if (_returned || { _t >= 35 }) then {
				_back = _t;
				diag_log format ["[COVER_VIEW] hand-back %1",[_case,_t,_returned,[_b,"move"] call bcombat_fnc_owner_holds]];
				if (!_returned) then { ["No shared return observed. Treat this as a different sequence."] call _notice; };
			};
		};
		if (_back >= 0 && { _cues == 2 }) then {
			if (!_marked && { _t >= _back + 0.4 }) then {
				_marked = true;
				if (_case == "personal") then {
					_a doMove _north;
					["L just received a fixed Move north. Only P should follow the later turn."] call _notice;
				} else {
					["No replacement order. Both should take the later turn."] call _notice;
				};
			};
			if (_t >= 14.5 && { _t >= _back + 5.25 }) then {
				[(getPosATL _a) vectorAdd [-11,3,0]] call _place;
				[_a] call _incoming;
				_cues = 3;
				["Another cue for L. Is P still away? Watch where each soldier goes after cover."] call _notice;
			};
		};
	};
	if (_late && { _cues < 10 } && { _t >= 4.5 + 0.65 * (_cues - 1) }) then {
		if (_cues == 1) then {
			[(getPosATL _a) vectorAdd [-10,3,0]] call _place;
			["Pressure on the leader. Watch the partner return and the next decision."] call _notice;
		};
		[_a] call _incoming;
		_cues = _cues + 1;
	};
	if (_t >= _withdraw && { !isNull _opponent }) then {
		deleteVehicle _opponent;
		["Opponent withdrawn. Watch the return to travel."] call _notice;
	};
	if (_t >= _change && { !_edited }) then {
		_edited = true;
		_positions = _pair apply { getPosATL _x };
		_wp setWaypointPosition [_westward,0];
		[switch (_case) do {
			case "point": { "Waypoint turned left. The two earlier fixed Moves should still carry the soldiers north." };
			case "personal": { "Waypoint turned left. L should continue north while P takes the turn." };
			default { "Waypoint turned left. Watch both soldiers through the turn." };
		}] call _notice;
	};
	if (_t >= _next) then {
		_next = _t + 1;
		diag_log format ["[COVER_VIEW] path %1",[_case,_t,_pair apply {
			[getPosATL _x,currentCommand _x,expectedDestination _x,_pair find formLeader _x,_pair find formationLeader _x,
				[_x] call bcombat_fnc_cover_moving,[_x] call bcombat_fnc_cover_owns_stop]
		}]];
	};
	_t >= _change + 20
};
private _answer = [_ready,_cues,_edited,_positions,_pair apply { getPosATL _x }];
diag_log format ["[COVER_VIEW] end %1 %2",_case,_answer];
["Observation complete. Use the action menu to run another scene."] call _notice;
BCP_actors = [];
{ deleteVehicle _x; } forEach (_pair + _walls);
if (!isNull _opponent) then { deleteVehicle _opponent; };
if (!isNull _west) then { deleteGroup _west; };
if (!isNull _east) then { deleteGroup _east; };
_answer
