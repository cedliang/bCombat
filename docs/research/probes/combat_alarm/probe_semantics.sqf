// What each read shows, and where an alarm or an order goes back to. Nine squads at once, one case each, bCombat left
// out unless the mode is "normal". A [LOG] line lists every change of [group, leader's order, leader's behaviour].
private _cases = [
	// name, starting behaviour, what happens at 3 s
	["order_combat", "AWARE"],     // setBehaviour COMBAT on the group, nobody to see
	["group_combat", "AWARE"],     // setCombatBehaviour COMBAT on the group only
	["seen_aware", "AWARE"],       // an opponent in view for 6 s, then deleted
	["seen_safe", "SAFE"],
	["seen_stealth", "STEALTH"],
	["order_then_seen", "AWARE"],  // the order at 3 s, the opponent at 6 s for 6 s, then deleted
	["wp_combat", "AWARE"],        // a waypoint whose behaviour is COMBAT
	["seen_then_aware", "AWARE"],  // an opponent in view, setBehaviour AWARE on the group at 10 s while he is there
	["group_combat_seen", "AWARE"] // setCombatBehaviour COMBAT on the group, then an opponent for 6 s
];
private _recs = [];
{
	_x params ["_name", "_beh"];
	private _pos = [_forEachIndex] call CA_cell;
	private _g = [_pos, 3, _beh] call CA_squad;
	private _s = objNull;
	if (_name in ["seen_aware", "seen_safe", "seen_stealth", "order_then_seen", "seen_then_aware", "group_combat_seen"]) then {
		_s = [[_forEachIndex] call CA_park] call CA_enemy;
	};
	private _rec = [_g, _s, time] call CA_sample;
	_rec set ["name", _name];
	_recs pushBack _rec;
	[_name, _g, _s, _pos, _rec] spawn {
		params ["_name", "_g", "_s", "_pos", "_rec"];
		private _show = { _s setPosATL (_pos vectorAdd [0, 70, 0]); (leader _g) reveal [_s, 4]; };
		sleep 3;
		switch (_name) do {
			case "order_combat": { _g setBehaviour "COMBAT" };
			case "group_combat": { _g setCombatBehaviour "COMBAT" };
			case "wp_combat": {
				private _wp = _g addWaypoint [_pos vectorAdd [0, 5, 0], 0];
				_wp setWaypointBehaviour "COMBAT";
				_g setCurrentWaypoint _wp;
			};
			case "order_then_seen": {
				_g setBehaviour "COMBAT";
				sleep 3;
				call _show;
				sleep 6;
				deleteVehicle _s;
			};
			case "seen_then_aware": {
				call _show;
				sleep 7;
				_g setBehaviour "AWARE";
				sleep 0.5;
				diag_log text format ["[LOG] %1 just after setBehaviour AWARE: %2", _name, [combatBehaviour _g, combatBehaviour leader _g, behaviour leader _g]];
				sleep 5;
				deleteVehicle _s;
			};
			case "group_combat_seen": {
				_g setCombatBehaviour "COMBAT";
				sleep 3;
				call _show;
				sleep 6;
				deleteVehicle _s;
			};
			default {
				call _show;
				sleep 6;
				deleteVehicle _s;
			};
		};
		// Followers too: does an order reach them, and the alarm?
		diag_log text format ["[LOG] %1 members after stimulus: %2", _name, units _g apply { [combatBehaviour _x, behaviour _x] }];
	};
} forEach _cases;
sleep (_window max 60);
{
	_x set ["stop", true];
	private _g = _x get "g";
	diag_log text format ["[LOG] %1 %2", _x get "name", _x get "log"];
	diag_log text format ["[LOG] %1 members at end: %2", _x get "name", units _g apply { [combatBehaviour _x, behaviour _x] }];
	[["arm", _x get "name"], ["up", str ((_x get "up") apply { _x call CA_r })], ["down", str ((_x get "down") apply { _x call CA_r })],
		["end", str (_x get "last")]] call MX_row;
} forEach _recs;
{ [units (_x get "g")] call BCT_cleanup } forEach _recs;
true
