// ----------------------------------------
// bCombat Library: lean.sqf
// ----------------------------------------
// The rifleman's native lateral lean (the kneeling AdjustR / AdjustL poses) as a firing pose at the side of
// cover. It is one more pose in the opening comparison (bcombat_fnc_cover_rises, bcombat_fnc_opening_choice)
// and is carried out by the fire task's existing peek, never by a separate controller.
//
// Engine facts, measured in VR on Arma 2.22 with B_Soldier_F (docs/research/native_lateral_adjustment.md):
// - Reached through the AdjustR / AdjustL actions, the adjusted kneel counts as a move in progress until its
//   7.2 s idle loop has played once. Until then the AI does not fire, doMove waits and setUnitPos is ignored.
//   playMoveNow of the entry transition finishes that move with the transition (~0.4 s): the soldier fires and
//   obeys orders at once. The animation is the same.
// - setUnitPos is ignored while leaned (orders and the AI's own stance changes alike), so every posture change
//   restores first. playMoveNow of the prone transition still works.
// - The exit transition keeps little of the entry's root motion. Every restore leaves the soldier 0.17 m to
//   the right (right lean) or 0.22 m to the left (left lean) of where he leaned from, so leans per hold are
//   capped. PlayerCrouch issued before the entry transition has started is a no-op and the lean still plays.

// Per pose: model-frame shift of the eye [x, z], of pelvis, spine2 and spine3 [x], the entry transition and
// the settled state. Shifts are from the neutral rifle kneel to the settled lean.
bcombat_lean_poses = createHashMapFromArray [
	["LeanR", [0.42, -0.08, [0.18, 0.35, 0.40], "AmovPknlMstpSrasWrflDnon_AadjPknlMstpSrasWrflDright", "aadjpknlmstpsraswrfldright"]],
	["LeanL", [-0.51, 0, [-0.25, -0.32, -0.36], "AmovPknlMstpSrasWrflDnon_AadjPknlMstpSrasWrflDleft", "aadjpknlmstpsraswrfldleft"]]
];
// Each restore leaves a fixed sideways residual, so two leans per hold bound the drift to about 0.4 m.
bcombat_lean_per_hold = 2;
// The neutral rifle kneel, the only pose a lean starts from.
bcombat_lean_base_anim = "amovpknlmstpsraswrfldnon";

bcombat_fnc_lean_is_pose = {
	params ["_pose"];
	_pose in bcombat_lean_poses
};

// [eye, muzzle, [pelvis, spine2, spine3]] (ASL) the lean would put where the soldier now kneels neutrally.
// The body samples are the actual hitpoints moved sideways. A projection, never an observation.
bcombat_fnc_lean_projection = {
	params ["_unit", "_pose"];
	(bcombat_lean_poses get _pose) params ["_eyeX", "_eyeZ", "_bodyX"];
	private _side = _unit vectorModelToWorld [1, 0, 0];
	private _eye = (eyePos _unit) vectorAdd (_side vectorMultiply _eyeX) vectorAdd [0, 0, _eyeZ];
	(bcombat_stance_heights get "Middle") params ["_muzzleZ", "_eyeKneel"];
	private _muzzle = _eye vectorAdd [0, 0, _muzzleZ - _eyeKneel];
	private _body = [];
	{
		private _offset = _unit selectionPosition [_x, "HitPoints"];
		if (_offset isEqualTo [0, 0, 0]) exitWith { _body = []; };
		_body pushBack ((_unit modelToWorldWorld _offset) vectorAdd (_side vectorMultiply (_bodyX select _forEachIndex)));
	} forEach ["pelvis", "spine2", "spine3"];
	[_eye, _muzzle, _body]
};

// Hard-cover screening of projected body samples from _point: the count within the opening range, -1 unknown.
bcombat_fnc_lean_screen = {
	params ["_unit", "_enemy", "_point", "_body"];
	if (count _body < 3) exitWith { -1 };
	{
		([_point, _x, _unit, _enemy] call bcombat_fnc_hard_occlusion_hit) params ["_hit", "_pos"];
		_hit && { (_x distance2D _pos) <= bcombat_cover_opening_range }
	} count _body
};

// A short muzzle ray and the eye line from a lean (projected or actual) towards the estimate.
bcombat_fnc_lean_clear = {
	params ["_unit", "_enemy", "_point", "_eye", "_muzzle"];
	private _dir = _point vectorDiff _muzzle;
	if (vectorMagnitude _dir < 0.01) exitWith { false };
	private _end = _muzzle vectorAdd ((vectorNormalized _dir) vectorMultiply bcombat_cover_opening_range);
	!([_end, _muzzle, _unit, _enemy] call bcombat_fnc_is_hard_occluded)
		&& { ([_unit, "VIEW", _enemy] checkVisibility [_eye, _point]) > bcombat_visibility_threshold }
};

// Lean entries for the opening comparison, in bcombat_fnc_cover_rises' [pose, screen now, projected] form,
// and the rays spent: [entries, probes]. Only a settled neutral rifle kneel can lean.
bcombat_fnc_cover_leans = {
	params ["_unit", "_enemy", "_point", "_stance", "_screen"];
	if (!bcombat_allow_lean || { _stance != "Middle" } || { animationState _unit != bcombat_lean_base_anim }
		|| { !isNull objectParent _unit }
		|| { ([_unit, "leans", 0] call bcombat_fnc_cover_field) >= bcombat_lean_per_hold }) exitWith { [[], 0] };
	private _entries = [];
	private _probes = 0;
	{
		([_unit, _x] call bcombat_fnc_lean_projection) params ["_eye", "_muzzle", "_body"];
		_probes = _probes + 2;
		if !([_unit, _enemy, _point, _eye, _muzzle] call bcombat_fnc_lean_clear) then { continue };
		_probes = _probes + 3;
		_entries pushBack [_x, _screen, [_unit, _enemy, _point, _body] call bcombat_fnc_lean_screen];
	} forEach ["LeanR", "LeanL"];
	[_entries, _probes]
};

// Whether a lean the fire task holds still opens on _point. During the entry transition the soldier is
// between poses, so the projection from where he started stands in for the eye.
bcombat_fnc_lean_opening_intact = {
	params ["_unit", "_pose", "_point", "_enemy"];
	if !([_unit] call bcombat_fnc_peek_reached) exitWith {
		private _lean = _unit getVariable ["bcombat_lean", []];
		time - (_lean param [1, -1e6]) < 1.5
	};
	(bcombat_stance_heights get "Middle") params ["_muzzleZ", "_eyeKneel"];
	private _eye = eyePos _unit;
	[_unit, _enemy, _point, _eye, _eye vectorAdd [0, 0, _muzzleZ - _eyeKneel]] call bcombat_fnc_lean_clear
};

// Enter a lean the opening comparison chose. Only from the neutral rifle kneel, on a local AI soldier.
bcombat_fnc_lean_enter = {
	params ["_unit", "_pose"];
	if (!local _unit || { !alive _unit } || { isPlayer _unit } || { animationState _unit != bcombat_lean_base_anim }) exitWith { false };
	_unit playMoveNow ((bcombat_lean_poses get _pose) select 3);
	// Public, so a new owner after a locality change can restore it (bcombat_fnc_lean_guard).
	_unit setVariable ["bcombat_lean", [_pose, time], true];
	[_unit] call bcombat_fnc_cover_note_lean;
	[_unit, "lean", "entered", "playMoveNow", _pose, "initiative"] call bcombat_fnc_owner_log;
	[{ format ["lean enter unit=%1 pose=%2", _unit, _pose] }, 7] call bcombat_fnc_debug;
	true
};

// Restore the neutral kneel after a lean bCombat entered. Idempotent. Only where the soldier is local: a
// remote one keeps the public record for its owner's guard.
bcombat_fnc_lean_exit = {
	params ["_unit", ["_reason", ""]];
	private _lean = _unit getVariable ["bcombat_lean", []];
	if (_lean isEqualTo [] || { !local _unit }) exitWith { false };
	_unit setVariable ["bcombat_lean", nil, true];
	if (!alive _unit || { isPlayer _unit }) exitWith { false };
	private _anim = animationState _unit;
	private _command = switch (true) do {
		// Kneeling, still or walking (an order can walk him off leaned): the native crouch action.
		case (_anim find "aadjpknl" == 0 || { _anim find "amovpknlmstpsraswrfldnon_aadjpknl" == 0 }): {
			_unit playActionNow "PlayerCrouch";
			"playActionNow"
		};
		// The transition may not have started yet; PlayerCrouch would be a no-op and let it play.
		case (_anim == bcombat_lean_base_anim && { time - (_lean select 1) < 1 }): {
			_unit playMoveNow "AmovPknlMstpSrasWrflDnon";
			"playMoveNow"
		};
		// Stood or went prone while leaned: the opposite adjustment returns to neutral.
		case (_anim find "aadj" == 0): {
			_unit playActionNow (["AdjustR", "AdjustL"] select (_anim find "right" >= 0));
			"playActionNow"
		};
		default { "" };
	};
	[_unit, "lean", "restored", _command, _reason] call bcombat_fnc_owner_log;
	[{ format ["lean exit unit=%1 pose=%2 anim=%3 reason=%4", _unit, _lean select 0, _anim, _reason] }, 7] call bcombat_fnc_debug;
	true
};

// Maintenance safety net: a lean whose peek no longer exists here (a missed exit path, a new owner after a
// locality change, bCombat switched off), or that has lost its fire task or its STOP, is restored.
bcombat_fnc_lean_guard = {
	params ["_unit"];
	private _lean = _unit getVariable ["bcombat_lean", []];
	if (_lean isEqualTo [] || { !local _unit }) exitWith {};
	if ((_unit getVariable ["bcombat_peek_stance", ""]) == (_lean select 0)
		&& { currentCommand _unit == "STOP" }
		&& { ([_unit] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_fire" }
		&& { [_unit] call bcombat_fnc_in_scope }) exitWith {};
	[_unit, "orphan"] call bcombat_fnc_lean_exit;
};
