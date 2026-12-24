// What rounds that pass close do to Arma's alarm when their shooter stands where they come from, and how long bCombat's
// COMBAT order then lasts. Nine squads per mission. Case: kind-distance-behaviour[-gap]
//   created   four created rounds, 1.5 s apart, pass 2 m from the leader. The shooter is hidden and never fires
//   real      a hidden, suppressed machine gunner who knows the leader fires at him for 12 s
//   pause     mode normal. bCombat's order is given (bcombat_fnc_danger), the squad has a MOVE waypoint, and four
//             created rounds pass, gap seconds apart. Rows say when the order went back
// The shooter's position matters: Arma reports no pass for a round that does not come from where he stands.
private _bits = _case splitString "-";
_bits params ["_kind", "_dist", "_beh", ["_gap", "1.5"]];
_dist = parseNumber _dist;
_gap = parseNumber _gap;
private _pass = {
	params ["_u", "_s"];
	private _to = (getPosASL _u) vectorAdd [2, 0, 1.3];
	private _dir = vectorNormalized ((eyePos _s) vectorDiff _to);
	_dir set [2, 0];
	isNil {
		private _b = createVehicle ["B_65x39_Caseless", [0, 0, 1000], [], 0, "CAN_COLLIDE"];
		_b setPosASL (_to vectorAdd (_dir vectorMultiply 100));
		_b setShotParents [_s, _s];
		_b setVectorDirAndUp [_dir vectorMultiply -1, [0, 0, 1]];
		_b setVelocity (_dir vectorMultiply -800);
	};
};
private _recs = [];
for "_i" from 0 to 8 do {
	private _pos = [_i] call CA_cell;
	private _g = [_pos, 4, _beh] call CA_squad;
	if (_kind == "pause") then {
		{ _x disableAI "PATH" } forEach units _g;
		(_g addWaypoint [_pos vectorAdd [0, 900, 0], 0]) setWaypointType "MOVE";
	};
	private _s = (createGroup [east, true]) createUnit [["O_Soldier_F", "O_Soldier_AR_F"] select (_kind == "real"), _pos vectorAdd [0, _dist, 0], [], 0, "NONE"];
	_s allowDamage false;
	_s hideObjectGlobal true;
	_s setDir 180;
	if (_kind == "real") then { _s addPrimaryWeaponItem "muzzle_snds_H_MG"; _s disableAI "PATH" } else { _s disableAI "ALL" };
	{ _x addEventHandler ["Suppressed", {
		private _u = _this select 0;
		private _g = group _u;
		_g setVariable ["NM_n", (_g getVariable ["NM_n", 0]) + 1];
		_g setVariable ["NM_last", time];
		if (isNil { _g getVariable "NM_first" }) then { _g setVariable ["NM_first", combatBehaviour _g] };
	}] } forEach units _g;
	_recs pushBack [_g, _s];
};
sleep 4;
private _t0 = time;
{ _x pushBack ([_x select 0, _x select 1, _t0] call CA_sample) } forEach _recs;
switch (_kind) do {
	case "real": {
		{ _x params ["_g", "_s"]; (group _s) setCombatMode "RED"; _s reveal [leader _g, 4]; _s doTarget leader _g; _s doSuppressiveFire leader _g } forEach _recs;
		sleep 12;
		{ private _s = _x select 1; (group _s) setCombatMode "BLUE"; _s disableAI "ALL"; { _s removeMagazine _x } forEach magazines _s; _s setAmmo [currentWeapon _s, 0] } forEach _recs;
		sleep 60;
	};
	default {
		if (_kind == "pause") then { { [leader (_x select 0), objNull] call bcombat_fnc_danger } forEach _recs };
		for "_k" from 1 to 4 do {
			{ [leader (_x select 0), _x select 1] call _pass } forEach _recs;
			sleep _gap;
		};
		sleep (60 - _gap);
	};
};
{
	_x params ["_g", "_s", "_rec"];
	_rec set ["stop", true];
	private _last = (_g getVariable ["NM_last", _t0]) - _t0;
	// When the leader's order left COMBAT, in seconds from the start.
	private _back = ((_rec get "log") select { (_x select 1 select 1) != "COMBAT" }) apply { parseNumber (_x select 0) };
	// Did the leader carry an order for COMBAT? Only bCombat gives one here.
	private _ordered = ((_rec get "log") findIf { (_x select 1 select 1) == "COMBAT" }) >= 0;
	[["arm", _case], ["i", _forEachIndex], ["ordered", parseNumber _ordered], ["events", _g getVariable ["NM_n", 0]], ["alarmAtFirst", _g getVariable ["NM_first", "none"]],
		["ups", str ((_rec get "up") apply { _x call CA_r })], ["downs", str ((_rec get "down") apply { _x call CA_r })],
		["lastPass", _last call CA_r], ["lapse", ((((_rec get "down") select { _x > _last }) param [0, _last - 1]) - _last) call CA_r],
		["orderBack", ([-1, _back param [0, -1]] select (_kind == "pause")) call CA_r], ["knows", ((leader _g) knowsAbout _s) call CA_r]] call MX_row;
} forEach _recs;
{ [units (_x select 0) + [_x select 1]] call BCT_cleanup } forEach _recs;
true
