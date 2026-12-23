// A squad under Arma's alarm can change machines while its leader has AUTOCOMBAT switched off for a long stride, or
// just after it was given back. Whichever machine owns him must end up with AUTOCOMBAT on, and so must the server
// when he comes back.
//   H1  transfer to the HC inside the planning moment
//   H2  transfer 0.05 s after AUTOCOMBAT was given back
//   H3  transfer 0.3 s after
if !([{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 10, 0.2] call BCT_waitUntil) exitWith {
	["HC1 not connected"] call BCT_skip;
};
private _hc = owner HC1;
private _saved = [bcombat_allow_long_strides, bcombat_allow_alarm_strides, bcombat_stride_leader_pause, bcombat_stride_alarm_pause];
bcombat_allow_long_strides = false;
bcombat_stride_leader_pause = 0;
bcombat_stride_alarm_pause = 0;
// His own strides leave the squad behind. This test is about the change of machine.
private _lead = bcombat_stride_alarm_lead;
bcombat_stride_alarm_lead = 1e5;
// The HC must not start strides of its own, or a reading could catch one.
[{ bcombat_allow_long_strides = false }] remoteExec ["call", _hc];

private _base = [4750, 600, 0];
private _g = createGroup [west, true];
private _team = [];
{
	private _pos = _base vectorAdd _x;
	private _u = _g createUnit ["B_Soldier_F", _pos, [], 0, "NONE"];
	_u setPosATL _pos;
	_u setDir 0;
	_u allowDamage false;
	_team pushBack _u;
} forEach [[0, 0, 0], [5, -5, 0], [-5, -5, 0], [10, -10, 0]];
{ [[_x] call BCT_waitUnitInit, "soldier initialized"] call BCT_assertTrue } forEach _team;
_g setBehaviour "AWARE";
// With rounds to fire, a leader on his way past the walls can pause to shoot at them or be sent to attack.
_g enableAttack false;
{
	private _u = _x;
	{ _u removeMagazine _x } forEach magazines _u;
	_u setAmmo [currentWeapon _u, 0];
} forEach _team;
private _wp = _g addWaypoint [_base vectorAdd [0, 350, 0], 0];
_wp setWaypointType "MOVE";
private _enemy = [east, _base vectorAdd [10, 60, 0]] call BCT_spawnUnit;
_enemy setPosATL (_base vectorAdd [10, 60, 0]);
_enemy allowDamage false;
{ _enemy disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET"];
(group _enemy) setCombatMode "BLUE";
private _hide = _base vectorAdd [80, 160, 0];
// Tall walls: a leader who can see the place he believes the opponent to be is engaged, and may not plan.
private _walls = [[0, 2.3, 0], [0, -2.3, 0], [2.3, 0, 90], [-2.3, 0, 90]] apply {
	private _w = createVehicle ["Land_CncWall4_F", _hide vectorAdd [_x select 0, _x select 1, 0], [], 0, "CAN_COLLIDE"];
	_w setDir (_x select 2);
	_w
};
(leader _g) reveal [_enemy, 4];
[[{ combatBehaviour _g == "COMBAT" }, 10, 0.1] call BCT_waitUntil, "Arma's alarm went up"] call BCT_assertTrue;
sleep 4;
_enemy setPosATL _hide;
_enemy setUnitPos "DOWN";
// A reveal alone can leave an older belief standing. He must believe the opponent to be behind the walls.
{ _x forgetTarget _enemy } forEach units _g;
(leader _g) reveal [_enemy, 4];
sleep (bcombat_stride_alarm_quiet + 1);

{
	_x params ["_label", "_wait"];
	private _subject = objNull;
	[[{
		isNil {
			bcombat_allow_long_strides = true;
			bcombat_allow_alarm_strides = true;
			private _l = leader _g;
			if (local _g && { combatBehaviour _g == "COMBAT" } && { [_l] call bcombat_fnc_can_stride }) then {
				_subject = _l;
				[_l] call bcombat_fnc_stride_try;
				if (_wait < 0) then { _g setGroupOwner _hc };
			};
			bcombat_allow_long_strides = false;
		};
		!isNull _subject
	}, 40, 0.02] call BCT_waitUntil, format ["%1 a leader planning under the alarm (refused: %2)", _label, [leader _g] call bcombat_fnc_stride_alarm_refusal]] call BCT_assertTrue;
	if (isNull _subject) then { continue };
	if (_wait >= 0) then {
		waitUntil { isNil { _subject getVariable "bcombat_stride" } };
		private _until = time + _wait;
		waitUntil { time >= _until };
		_g setGroupOwner _hc;
	};
	[[{ !local _subject }, 10, 0.02] call BCT_waitUntil, format ["%1 squad transferred", _label]] call BCT_assertTrue;
	BCT_alarmStrideReply = nil;
	[[_subject], {
		params ["_u"];
		private _until = time + 10;
		waitUntil { sleep 0.05; time > _until || { local _u } };
		private _arrived = _u checkAIFeature "AUTOCOMBAT";
		sleep 3;
		BCT_alarmStrideReply = [local _u, _arrived, _u checkAIFeature "AUTOCOMBAT"];
		publicVariableServer "BCT_alarmStrideReply";
	}] remoteExec ["spawn", _hc];
	[[{ !isNil "BCT_alarmStrideReply" }, 20, 0.05] call BCT_waitUntil, format ["%1 HC replied", _label]] call BCT_assertTrue;
	diag_log format ["[BCOMBAT_TEST] INFO alarm stride transfer %1 arrived as %2", _label, BCT_alarmStrideReply];
	[BCT_alarmStrideReply param [2, false], format ["%1 AUTOCOMBAT on with the HC %2", _label, BCT_alarmStrideReply]] call BCT_assertTrue;
	_g setGroupOwner 2;
	[[{ local _subject }, 10, 0.02] call BCT_waitUntil, format ["%1 squad back on the server", _label]] call BCT_assertTrue;
	sleep 1.5;
	[_subject checkAIFeature "AUTOCOMBAT", format ["%1 AUTOCOMBAT on with the server again", _label]] call BCT_assertTrue;
	[isNil { _subject getVariable "bcombat_stride_ai_state" }, format ["%1 nothing left to restore", _label]] call BCT_assertTrue;
	_subject setVariable ["bcombat_stride_stood", nil];
} forEach [["H1", -1], ["H2", 0.05], ["H3", 0.3]];

[{ bcombat_allow_long_strides = true }] remoteExec ["call", _hc];
[_team + [_enemy] + _walls] call BCT_cleanup;
bcombat_allow_long_strides = _saved select 0;
bcombat_allow_alarm_strides = _saved select 1;
bcombat_stride_leader_pause = _saved select 2;
bcombat_stride_alarm_pause = _saved select 3;
bcombat_stride_alarm_lead = _lead;
BCT_alarmStrideReply = nil;
