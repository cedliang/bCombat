// Exercise the other direction. The partner must reach a real cover
// hold on the shared route while the leader is still holding.
[[_leader,"ordinary","control"] call BCT_submitCoverLaunch,"leader accepted the first detour"] call BCT_assertTrue;
[[{
	currentCommand _leader == "STOP" && { !([_leader] call bcombat_fnc_has_task) }
		&& { [_leader] call bcombat_fnc_cover_owns_stop } && { [_peer,_goals select 0] call BCT_routePlan }
		&& { count formationMembers _peer == 1 }
},14,0.05] call BCT_waitUntil,"promoted partner on the original route"] call BCT_assertTrue;
[[_leader,time + 60,time + 60] call bcombat_fnc_cover_hold_begin,"overlap the holds"] call BCT_assertTrue;
[(([_leader,"routePeer",[]] call bcombat_fnc_cover_field) param [0,objNull]),_peer,"first named peer"] call BCT_assertEqual;
// Return
[[_holder,"routeGroup",grpNull] call bcombat_fnc_cover_field,_g,"promoted partner kept the shared route"] call BCT_assertEqual;
[[_leader,time - 1,time - 1] call bcombat_fnc_cover_hold_begin,"end the first hold"] call BCT_assertTrue;
[_leader] call bcombat_fnc_task_rejoin;
[[{
	[_leader,_goals select 0] call BCT_routePlan && { count formationMembers _leader == 1 }
		&& { ([_leader,"routePeer",[]] call bcombat_fnc_cover_field) isEqualTo [] }
},8,0.05] call BCT_waitUntil,"leader resumed its route alone"] call BCT_assertTrue;
[call _activePeer,"partner still names the returning leader"] call BCT_assertTrue;
{ _x forceSpeed 0; } forEach [_leader,_control];
