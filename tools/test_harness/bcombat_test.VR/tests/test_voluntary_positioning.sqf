// One idle soldier, an original personal point and a physical wall.
// No order or forced claim supplies the angle. A route edit during
// travel must revoke the volunteer even on the first animation leg.
private _saved = [bcombat_degradation_distance,bcombat_allow_initiative,bcombat_allow_halt_cover,
	+bcombat_cover_radius,bcombat_allow_contact_cover,bcombat_allow_pursuit];
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = false;
bcombat_allow_halt_cover = false;
bcombat_allow_contact_cover = false;
bcombat_allow_pursuit = false;

private _long = [3,30,0,"Up",true,false] call bcombat_fnc_position_value;
private _short = [3,16,16,"Up",true,false] call bcombat_fnc_position_value;
[_long > _short && { _long > 0 },"sheltered distance can earn a crossing"] call BCT_assertTrue;
[_long < ([3,16,0,"Up",true,false] call bcombat_fnc_position_value),"no profit from extra sheltered metres"] call BCT_assertTrue;
[_long > ([8,30,0,"Up",true,false] call bcombat_fnc_position_value),"older observations lose value"] call BCT_assertTrue;
[([3,16,0,"Up",true,false,2] call bcombat_fnc_position_value) > ([3,16,0,"Up",true,false,0] call bcombat_fnc_position_value),
	"a firing angle is better with a real torso screen"] call BCT_assertTrue;
private _offers = [["position",_long],["fire",26],["recover",2]];
[([_offers] call bcombat_fnc_utility_best) select 0,"fire","preserve effective fire"] call BCT_assertEqual;
reverse _offers;
[([_offers] call bcombat_fnc_utility_best) select 0,"fire","choice is stable on reversal"] call BCT_assertEqual;
private _base = [3720,6770,0];
private _start = _base vectorAdd [0,-2.4,0];
private _u = [west,_start] call BCT_spawnUnit;
private _e = [east,_base vectorAdd [0,75,0]] call BCT_spawnUnit;
private _g = group _u;
{
	_x allowDamage false;
	_x allowFleeing 0;
	_x disableAI "PATH";
	(group _x) setBehaviour "COMBAT";
	(group _x) setCombatMode "BLUE";
	[[_x,8] call BCT_waitUnitInit,"observer initialised"] call BCT_assertTrue;
} forEach [_u,_e];
_u setDir 0;
_u setPosATL _start;
_e setUnitPos "UP";
private _ready = [{
	([_g] call bcombat_fnc_group_halt_state) select 0 && { ([_u,_u targetKnowledge _e,time] call bcombat_fnc_sight_fix) isNotEqualTo [] }
},12] call BCT_waitUntil;
[_ready,"natural personal knowledge before the wall"] call BCT_assertTrue;
private _walls = [];
private _sent = false;
private _raw = [];
private _p = [];
if (_ready) then {
	isNil {
		bcombat_allow_initiative = true;
		_raw = _u targetKnowledge _e;
		private _report = +_raw;
		_report set [1,false];
		[_u,_e,_report,1] call bcombat_fnc_position_observe;
		[isNil { _u getVariable "bcombat_position_sight" },"a report cannot create personal memory"] call BCT_assertTrue;
		[_u,_e,_raw] call bcombat_fnc_position_observe;
		private _memory = _u getVariable ["bcombat_position_sight",[]];
		[count _memory,5,"remember while PATH and pursuit are off"] call BCT_assertEqual;
		if (_memory isNotEqualTo []) then {
			private _wrong = (_raw select 6) vectorAdd [40,0,0];
			private _fix = [_u,_e,_raw,_wrong] call bcombat_fnc_position_evidence;
			[(_fix select 1) distance2D (_memory select 3) < 0.1,"same sight cannot drift"] call BCT_assertTrue;
			[isNil { _u getVariable "bcombat_last_sight" } || { ((_u getVariable "bcombat_last_sight") select 3) isEqualTo [] },
				"observation never grants pursuit"] call BCT_assertTrue;
		};
		{
			private _p = _base vectorAdd [_x,0,0];
			private _w = createVehicle ["Land_Stone_8m_F",_p,[],0,"CAN_COLLIDE"];
			_w setDir 0;
			_w setPosATL _p;
			_walls pushBack _w;
		} forEach [-7.8,0,7.8,15.6,23.4];
		_p = _base vectorAdd [31,-1,-0.23];
		private _wall = createVehicle ["Land_HBarrier_3_F",_p,[],0,"CAN_COLLIDE"];
		_wall setDir 0;
		_wall setPosATL _p;
		_walls pushBack _wall;
	};
	// Allow the engine to register the occluder under hold fire.
	// A shot between the proposal and first issue correctly vetoes it.
	// The engine can advance the personal timestamp for several
	// seconds after the physical ray closes. Check the ray itself.
	private _built = time;
	private _blind = [{ time > _built + 1 && { !([_u,_e] call bcombat_fnc_is_visible) } },5] call BCT_waitUntil;
	[_blind,"screen settled before enabling travel"] call BCT_assertTrue;
	isNil {
		_raw = _u targetKnowledge _e;
		private _later = +_raw;
		_later set [2,time];
		_later set [6,(_later select 6) vectorAdd [4,0,0]];
		private _savedSight = _u getVariable ["bcombat_position_sight",[]];
		[_u,_e,_later,0] call bcombat_fnc_position_observe;
		private _dated = [_u,_e,_later,_later select 6] call bcombat_fnc_position_evidence;
		[_dated select 2,_savedSight param [2,-1],"closed view cannot rearm the dated point"] call BCT_assertEqual;
		_g setCombatMode "YELLOW";
		_u setUnitCombatMode "YELLOW";
		_u setVariable ["bcombat_task_end_time",time];
		_u setVariable ["bcombat_disposition",0.5];
		private _ask = { _u setVariable ["bcombat_position_next",nil]; [_u,_e,false,false,true] call bcombat_fnc_initiative_try };
		_u enableAI "PATH";
		[call _ask,"","no free detour with Halt off"] call BCT_assertEqual;
		bcombat_allow_halt_cover = true;
		_u disableAI "COVER";
		[call _ask,"","COVER veto"] call BCT_assertEqual;
		_u enableAI "COVER";
		bcombat_cover_radius = [0,0];
		[call _ask,"","zero means no cover"] call BCT_assertEqual;
		bcombat_cover_radius = [8,0];
		[call _ask,"","honour reduced reach"] call BCT_assertEqual;
		bcombat_cover_radius = [40,25];
		private _point = ([_u,_e] call bcombat_fnc_get_threat_anchor) select 1;
		private _positions = [];
		private _area = [_u] call bcombat_fnc_position_area;
		private _episode = createHashMapFromArray [["area",_area],["history",[]],["legs",3]];
		{
			bcombat_cover_radius = [_x,25];
			private _plans = [];
			[_u,_e,_point,3,_episode,_plans] call bcombat_fnc_position_moves;
			private _best = [_plans] call bcombat_fnc_utility_best;
			_positions pushBack (_best param [1,-1000]);
			[_best isNotEqualTo [] && { _u distance2D ((_best select 2) select 0) > 25 },format ["far slot at %1 m %2",_x,_plans]] call BCT_assertTrue;
		} forEach [35,40];
		[_positions select 0,_positions select 1,"same outcome at two horizons"] call BCT_assertEqual;
		_u setVariable ["bcombat_position_trip",[_g,_e,_raw select 2,_start,_p,time,_start]];
		[call _ask,"","never launch twice on one personal sight"] call BCT_assertEqual;
		// Use a second actor merely as a distinct key. No commands here.
		[_u,_u,_start,createHashMapFromArray [["origin",_start],["sighting",time]]] call bcombat_fnc_position_depart;
		[[_u,_e,_raw select 2] call bcombat_fnc_position_fresh,"switching back cannot recycle the old sight"] call BCT_assertFalse;
		[[_u,_e,(_raw select 2)+1] call bcombat_fnc_position_fresh,"a later sight can reopen the choice"] call BCT_assertTrue;
		_u setVariable ["bcombat_position_trip",nil];
		_sent = call _ask == "position";
		[_sent,format ["free decision without Contact cmd=%1 plan=%2 ready=%3 hold=%4 log=%5",currentCommand _u,expectedDestination _u,unitReady _u,[_g] call bcombat_fnc_group_halt_state,[_u] call BCT_ownerEntries]] call BCT_assertTrue;
	};
};
if (_sent) then {
	private _moving = [{ _u distance2D _start > 1.5 && { [_u] call bcombat_fnc_cover_moving } },9,0.05] call BCT_waitUntil;
	[_moving,format ["body left the wall %1",[_u] call BCT_ownerEntries]] call BCT_assertTrue;
	private _wp = _g addWaypoint [_base vectorAdd [0,-70,0],0];
	_wp setWaypointType "MOVE";
	_g setCurrentWaypoint _wp;
	private _released = [{ !([_u,"move"] call bcombat_fnc_owner_holds) && { !([_u] call bcombat_fnc_cover_moving) }
		&& { !([_u] call bcombat_fnc_hop_active) } },10] call BCT_waitUntil;
	[_released,format ["new route ends the approach %1",[_u] call BCT_ownerEntries]] call BCT_assertTrue;
	[_u checkAIFeature "PATH" && { _u checkAIFeature "MOVE" && { getForcedSpeed _u < 0 } },"release movement overrides"] call BCT_assertTrue;
	[currentCommand _u != "STOP","no residual STOP"] call BCT_assertTrue;
};
[_u,false] call bcombat_fnc_on_unit_local;
{ [isNil { _u getVariable _x },"local release of " + _x] call BCT_assertTrue; } forEach ["bcombat_position_sight","bcombat_position_trip","bcombat_position_next"];
[[_u,_e] + _walls] call BCT_cleanup;
bcombat_degradation_distance = _saved select 0;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = _saved select 1;
bcombat_allow_halt_cover = _saved select 2;
bcombat_cover_radius = _saved select 3;
bcombat_allow_contact_cover = _saved select 4;
bcombat_allow_pursuit = _saved select 5;

// Supply a lost view to the executor on a clear range. With the same
// gun, knowledge and safety checks a permitted burst must actually issue.
private _rifle = [west, [3820,6770,0]] call BCT_spawnUnit;
private _contact = [east, [3820,6870,0]] call BCT_spawnUnit;
private _squad = group _rifle;
_squad setCombatMode "BLUE";
_rifle disableAI "PATH";
_rifle allowDamage false;
removeAllWeapons _contact;
_contact disableAI "PATH";
_contact allowDamage false;
_contact setUnitPos "UP";
_rifle setDir 0;
_rifle doWatch (ASLToAGL (eyePos _contact));
private _observed = [{
	_rifle getVariable ["bcombat_init_done",false] && { canFire _rifle }
		&& { ([_rifle,_rifle targetKnowledge _contact,time] call bcombat_fnc_sight_fix) isNotEqualTo [] }
},10] call BCT_waitUntil;
[_observed,"rifleman sees burst target"] call BCT_assertTrue;
if (_observed) then {
	isNil {
		private _enabled = bcombat_allow_initiative;
		bcombat_allow_initiative = true;
		_squad setCombatMode "YELLOW";
		_rifle setUnitCombatMode "YELLOW";
		private _admit = {
			private _s = createHashMapFromArray [
				["unit",_rifle], ["target",_contact], ["order",[_rifle] call bcombat_fnc_order_snapshot],
				["options",[]], ["held",false], ["point",(_rifle targetKnowledge _contact) select 6]
			];
			[[_s,[_this,1]] call bcombat_fnc_voluntary_commit,_this,format ["admit %1",_this]] call BCT_assertEqual;
		};
		private _issued = {
			private _state = _rifle getVariable "bcombat_fire_state";
			if (isNil "_state") exitWith { false };
			[_rifle,_state,0] call bcombat_fnc_task_fire_engage;
			(_rifle getVariable ["bcombat_lof_suppress_until",0]) > time
		};
		"fire" call _admit;
		[call _issued,"losing a direct lane cannot volunteer suppression"] call BCT_assertFalse;
		[[_rifle,"bcombat_fnc_task_fire",bcombat_task_prio_return_fire,[_contact,1]] call bcombat_fnc_task_set,
			"return fire refreshes the existing task"] call BCT_assertTrue;
		[call _issued,"reactive refresh restores ordinary burst permissions"] call BCT_assertTrue;
		[_rifle] call bcombat_fnc_task_clear;
		"suppress" call _admit;
		[isNil { _squad getVariable "bcombat_initiative_burst_time" },"neither a reaction nor admission spends the group burst"] call BCT_assertTrue;
		_squad setVariable ["bcombat_initiative_burst_time",time - 1];
		[call _issued,"a competing group burst wins before dispatch"] call BCT_assertFalse;
		[_rifle] call bcombat_fnc_task_clear;
		_squad setVariable ["bcombat_initiative_burst_time",nil];
		"suppress" call _admit;
		[call _issued,"an eligible voluntary burst issues"] call BCT_assertTrue;
		[_squad getVariable ["bcombat_initiative_burst_time",-1],time,"only issue starts the group cooldown"] call BCT_assertEqual;
		[_rifle] call bcombat_fnc_task_clear;
		bcombat_allow_initiative = _enabled;
	};
};
[[_rifle,_contact]] call BCT_cleanup;
