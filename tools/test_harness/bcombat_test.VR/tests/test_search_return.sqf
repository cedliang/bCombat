// Search origin through the actual hearing, cover and hand-back issuers.
// Physical route turns for both investigations and pursuit are measured in
// bench_search_return. Use one harmless event source for these isolated orders.
call compile preprocessFileLineNumbers "tests\evidence_helpers.sqf";
private _hops = bcombat_allow_driven_movement;
bcombat_allow_driven_movement = false;
private _source = [east,[1900,6900,0]] call BCT_spawnUnit;
_source disableAI "ALL";
private _all = [_source];
private _actors = createHashMap;
private _point = { (_this getVariable "base") vectorAdd [0,195,0] };
private _west = { (_this getVariable "base") vectorAdd [-215,0,0] };
private _turn = {
	params ["_u","_goal"];
	private _wp = (group _u) addWaypoint [_goal,0];
	_wp setWaypointType "MOVE";
	_wp setWaypointCompletionRadius 8;
	(group _u) setCurrentWaypoint _wp;
};
private _planned = {
	params ["_u","_p"];
	currentCommand _u == "MOVE" && { (expectedDestination _u) select 1 == "LEADER PLANNED" }
		&& { ((expectedDestination _u) select 0) distance2D _p < 0.1 }
};
private _forgotten = { isNil { _this getVariable "bcombat_search_move" } };
private _expiry = {
	((_this getVariable "bcombat_owner") get "scout") set ["until",time - 1];
	[_this] call bcombat_fnc_scout_expire;
};
private _cover = {
	private _spot = getPosATL _this vectorAdd [7,0,0];
	[[_this,"bcombat_fnc_task_move_to_cover",bcombat_task_prio_cover,[[_spot,objNull,2]]] call bcombat_fnc_task_set,
		"detour admitted"] call BCT_assertTrue;
};
private _held = {
	currentCommand _this == "STOP" && { [_this] call bcombat_fnc_cover_owns_stop }
		&& { !([_this] call bcombat_fnc_cover_stop_pending) } && { !([_this] call bcombat_fnc_has_task) }
};
private _release = {
	[[_this,time - 2,time - 1] call bcombat_fnc_cover_hold_begin,"release needs an owned hold"] call BCT_assertTrue;
	[_this] call bcombat_fnc_task_rejoin;
};
private _walks = ["during","late","same","distinct","again","chain","stop","private","replace","member","near"];
private _lanes = _walks + ["sweep","leader","player","control","lock","group","masked","dead","scope","fake"];
{
	private _base = [1300 + 80 * _forEachIndex,3260,0];
	private _u = [west,_base] call BCT_spawnUnit;
	(group _u) setBehaviour "AWARE";
	(group _u) setCombatMode "YELLOW";
	(group _u) enableAttack false;
	if (_x in ["member","near"]) then {
		_u disableAI "PATH";
		_all pushBack _u;
		_u = (group _u) createUnit ["B_Soldier_F", _base vectorAdd [5,0,0], [], 0, "NONE"];
	};
	_u setVariable ["base",_base];
	_actors set [_x,_u];
	_all pushBack _u;
} forEach _lanes;
{ [[_x,8] call BCT_waitUnitInit,"search actor ready"] call BCT_assertTrue; } forEach _all;
{
	private _u = _actors get _x;
	if (_x == "fake") then {
		_u doMove (_u call _point);
		_u setVariable ["bcombat_debug_last_move",["investigate",time]];
		continue;
	};
	[leader _u,_u call _point,0,_source] call bcombat_fnc_investigate;
	private _issue = _u getVariable ["bcombat_search_move",createHashMap];
	[_issue getOrDefault ["source",objNull],_source,_x + " source at dispatch"] call BCT_assertEqual;
	[_issue getOrDefault ["issuer",""],"investigate",_x + " real hearing issuer"] call BCT_assertEqual;
	_u setVariable ["generation",_issue getOrDefault ["generation",-1]];
	if (_x in ["member","near"]) then { (leader _u) enableAI "PATH"; };
} forEach _lanes;
[[{ _lanes findIf { private _u = _actors get _x; !([_u,_u call _point] call _planned) } < 0 },4] call BCT_waitUntil,
	"initial searches planned"] call BCT_assertTrue;
// A scheduled caller must not separate an owned command from its note.
// Keep the actual same-point external replacement below as the next order.
private _direct = _actors get "same";
private _pointNow = _direct call _point;
_direct setVariable ["BCT_notes",[]];
BCT_savedNote = bcombat_fnc_owner_note_issued;
bcombat_fnc_owner_note_issued = {
	params ["_u","_resource","_value"];
	private _notes = _u getVariable "BCT_notes";
	if (!isNil "_notes") then {
		_notes pushBack [canSuspend,currentCommand _u,_value select 0,"clearing" in (_u getVariable ["bcombat_search_move",createHashMap])];
	};
	_this call BCT_savedNote;
};
[canSuspend,"scheduled command caller"] call BCT_assertTrue;
[_direct,_pointNow,"MOVE"] call bcombat_fnc_owner_move_order;
[_direct,_pointNow] call bcombat_fnc_cover_travel;
bcombat_fnc_owner_note_issued = BCT_savedNote;
BCT_savedNote = nil;
[_direct getVariable "BCT_notes",[[false,"MOVE","MOVE",false],[false,"MOVE","MOVE",false]],
	"scheduled issue and travel note the command unscheduled with the clear exception closed"] call BCT_assertEqual;
[!(_direct call _forgotten),"owned commands retain the original search"] call BCT_assertTrue;
[[{ [_direct,_pointNow] call _planned },3] call BCT_waitUntil,"reissued point settled before replacement"] call BCT_assertTrue;
// Loss of one soldier cannot retire the local watch on a remaining scout.
private _member = _actors get "member";
[group _member,leader _member] call bcombat_fnc_owner_unwatch_group;
[!isNil { (group _member) getVariable "bcombat_origin_watch" } && { !(_member call _forgotten) },
	"partial departure keeps a local scout watched"] call BCT_assertTrue;
private _sweep = _actors get "sweep";
isNil {
	[_sweep,_sweep call _west] call _turn;
	[[_sweep] call bcombat_fnc_search_rejoin,"active scout still reserves movement"] call BCT_assertFalse;
	_sweep call _expiry;
	[[_sweep] call bcombat_fnc_search_rejoin,"background owner can now yield the live search"] call BCT_assertTrue;
	[[_sweep] call bcombat_fnc_search_rejoin,"release once"] call BCT_assertFalse;
};
{
	private _u = _actors get _x;
	if (_x != "fake") then { _u call _expiry; };
	switch _x do {
		case "same": { _u doMove (_u call _point); };
		case "distinct": { _u doMove ((_u getVariable "base") vectorAdd [190,0,0]); };
		case "leader": {
			private _replacement = (group _u) createUnit ["B_Soldier_F",getPosATL _u,[],0,"NONE"];
			_all pushBack _replacement;
			(group _u) selectLeader _replacement;
			(group _u) selectLeader _u;
		};
		case "group": { [_u] joinSilent group _sweep; };
		case "player";
		case "masked": {
			// No human client here. Stand in for player leadership or a
			// detected attack solely at the control boundary.
			isNil {
				private _predicate = ["bcombat_fnc_is_player_led","bcombat_fnc_in_engine_attack"] select (_x == "masked");
				private _old = missionNamespace getVariable _predicate;
				missionNamespace setVariable [_predicate,{ true }];
				[[_u] call bcombat_fnc_search_rejoin,"control loss bars release"] call BCT_assertFalse;
				missionNamespace setVariable [_predicate,_old];
			};
		};
		case "control": {
			_u setVariable ["BIS_fnc_moduleRemoteControl_owner",_source];
			[[_u] call bcombat_fnc_search_rejoin,"Zeus owns movement"] call BCT_assertFalse;
			_u setVariable ["BIS_fnc_moduleRemoteControl_owner",nil];
		};
		case "lock": {
			_u disableAI "PATH";
			[[_u] call bcombat_fnc_search_rejoin,"mission lock bars release"] call BCT_assertFalse;
			_u enableAI "PATH";
		};
		case "dead": { _u setDamage 1; };
		case "fake": {
			[_u,_u call _west] call _turn;
			[[_u] call bcombat_fnc_search_rejoin,"debug tag cannot identify an order"] call BCT_assertFalse;
		};
	};
} forEach (_lanes - ["sweep"]);
private _dead = _actors get "dead";
[[{ !alive _dead && { _dead call _forgotten } },3] call BCT_waitUntil,"killed event clears the issue"] call BCT_assertTrue;
private _invalid = ["same","distinct","leader","player","control","lock","group","masked","dead","fake"];
{
	private _u = _actors get _x;
	[_u call _forgotten,_x + " must invalidate the search"] call BCT_assertTrue;
} forEach _invalid;
private _distinct = _actors get "distinct";
private _east = (_distinct getVariable "base") vectorAdd [190,0,0];
[[{ [_distinct,_east] call _planned },4] call BCT_waitUntil,"private point has settled"] call BCT_assertTrue;
{ (_actors get _x) call _cover; } forEach _walks;
private _settled = { _walks findIf { !((_actors get _x) call _held) } < 0 };
[[{ call _settled },14] call BCT_waitUntil,"first holds reached"] call BCT_assertTrue;
{
	private _u = _actors get _x;
	private _hold = [_u] call bcombat_fnc_cover_hold;
	[(_hold param [2,[]]) distance2D ([_u call _point,_east] select (_x == "distinct")),0,0.1,_x + " captured point"] call BCT_assertNear;
	private _generation = [_u,"search",-1] call bcombat_fnc_cover_field;
	[_generation,[_u getVariable "generation",-1] select (_x in ["same","distinct"]),_x + " generation"] call BCT_assertEqual;
} forEach _walks;

private _again = _actors get "again";
private _chain = _actors get "chain";
_again call _release;
[[{ [_again,_again call _point] call _planned },4] call BCT_waitUntil,"expiry alone preserves the investigation"] call BCT_assertTrue;
[_again getVariable ["bcombat_search_move",createHashMap] getOrDefault ["generation",-1],_again getVariable "generation","same issue on replay"] call BCT_assertEqual;
[[_again] call bcombat_fnc_scout_active,"replay never renews the reservation"] call BCT_assertFalse;
{ _x call _cover; } forEach [_again,_chain];
[[{ call _settled },14] call BCT_waitUntil,"second holds reached"] call BCT_assertTrue;
private _stop = _actors get "stop";
private _private = _actors get "private";
doStop _stop;
_private doMove (_private call _point);
{
	private _u = _actors get _x;
	if !(_x in ["late","replace"]) then {
		[_u,[_u call _west,(_u call _point) vectorAdd [3,0,0]] select (_x == "near")] call _turn;
	};
} forEach _walks;
[[{ [leader _member,_member call _west] call _planned },5] call BCT_waitUntil,"leader actually travelling west"] call BCT_assertTrue;
{
	[_x call _forgotten && { !([_x,"move"] call bcombat_fnc_owner_holds) },"external order replaces claim and origin"] call BCT_assertTrue;
} forEach [_stop,_private];
[currentCommand _stop,"STOP","replacement stop survives"] call BCT_assertEqual;
{ (_actors get _x) call _release; } forEach (_walks - ["stop","private","replace"]);
private _replace = _actors get "replace";
isNil {
	_replace call _release;
	// Do not grant even a single frame of immunity after our own command.
	_replace doMove (_replace call _point);
	[_replace call _forgotten,"same-point order in the replay frame"] call BCT_assertTrue;
	[_replace,_replace call _west] call _turn;
	[[_replace] call bcombat_fnc_search_rejoin,"never take back the same-point replacement"] call BCT_assertFalse;
};
private _late = _actors get "late";
[[{ [_late,_late call _point] call _planned },3] call BCT_waitUntil,"later turn starts on a replay"] call BCT_assertTrue;
isNil {
	[_late,_late call _west] call _turn;
	[[_late] call bcombat_fnc_search_rejoin,"later MOVE supersedes the replay"] call BCT_assertTrue;
};
{
	private _u = _actors get _x;
	[([_u,"cover"] call bcombat_fnc_owner_log_last) select 4,"doMove prior move",_x + " private or permitted point"] call BCT_assertEqual;
} forEach ["same","distinct","near"];
{
	private _u = _actors get _x;
	[([_u,"cover"] call bcombat_fnc_owner_log_last) select 4,["doFollow self","doFollow leader"] select (_x == "member"),_x + " route hand-back"] call BCT_assertEqual;
	[_u call _forgotten,_x + " release spends the issue"] call BCT_assertTrue;
} forEach ["during","again","chain","member"];
private _duty = ["during","again","chain","late"];
[[{ _duty findIf { private _u = _actors get _x; !([_u,_u call _west] call _planned) } < 0 },5] call BCT_waitUntil,
	"new westward duty planned"] call BCT_assertTrue;
private _same = _actors get "same";
[[{ [_same,_same call _point] call _planned && { [_private,_private call _point] call _planned }
	&& { [_distinct,_east] call _planned } && { [_replace,_replace call _point] call _planned } },4] call BCT_waitUntil,"both private orders and the replacement survive"] call BCT_assertTrue;
private _scope = _actors get "scope";
isNil {
	private _enabled = bcombat_enable;
	bcombat_enable = false;
	call bcombat_fnc_maintenance_release_out_of_scope;
	bcombat_enable = _enabled;
};
[_scope call _forgotten,"scope loss discards origin"] call BCT_assertTrue;
[_all] call BCT_cleanup;
bcombat_allow_driven_movement = _hops;
call BCT_endEvidence;
