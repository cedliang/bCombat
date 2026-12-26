// ----------------------------------------
// bCombat Library: lean.sqf
// ----------------------------------------
// The rifleman's native lateral lean (the kneeling AdjustR / AdjustL poses) as a firing pose at the side of
// cover. It is one more pose in the opening comparison (bcombat_fnc_cover_rises, bcombat_fnc_opening_choice),
// used by a voluntary look and by the fire task's peek when no rise clears, and is carried out by that peek,
// never by a separate controller.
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
// - The engine fires from the lean only at a contact it is still tracking. When a wall cuts the view, the
//   soldier's own last sighting stays current for six to seven seconds, then freezes. A lean in that time fires
//   within about half a second and hits within about one. Once the sighting is 1.5 s old or more, the lean's first
//   rounds miss and a clear eye line does not renew it for about fifteen seconds.
// - In that same time the engine often keeps firing at the contact: 11 to 20 rounds into the wall, each stopping
//   about a metre from the muzzle. Those shots restart the initiative lull, which then outlasts the sighting.
// - playMoveNow and playActionNow are scripted commands: a disableAI "ANIM" lock does not stop them (nine of nine
//   locked soldiers entered the transition). Every lean command checks the lock itself (bcombat_fnc_lean_permitted).
// - A restore leaves the adjusted states within about 0.6 s (the exit transition). Until the animation shows it,
//   the soldier is still leaning, whatever any record says.

// Per pose: model-frame shift of the eye [x, z], of pelvis, spine2 and spine3 [x], the entry transition, the
// settled state and the residual [x] a restore leaves. Shifts are from the neutral rifle kneel.
bcombat_lean_poses = createHashMapFromArray [
	["LeanR", [0.42, -0.08, [0.18, 0.35, 0.40], "AmovPknlMstpSrasWrflDnon_AadjPknlMstpSrasWrflDright", "aadjpknlmstpsraswrfldright", 0.17]],
	["LeanL", [-0.51, 0, [-0.25, -0.32, -0.36], "AmovPknlMstpSrasWrflDnon_AadjPknlMstpSrasWrflDleft", "aadjpknlmstpsraswrfldleft", -0.22]]
];
// Each restore leaves a fixed sideways residual, so two leans per hold bound the drift to about 0.4 m.
bcombat_lean_per_hold = 2;
// The neutral rifle kneel, the only pose a lean starts from.
bcombat_lean_base_anim = "amovpknlmstpsraswrfldnon";
// Oldest personal sighting (s) a lean may follow: the engine must still be tracking the contact.
bcombat_lean_sight_age = 2;
// Torso samples (of pelvis, spine2, spine3) that must stay behind hard cover, both in the lean and in the kneel
// its restore leaves. The utility prices exposure; a lean is only worth having while it keeps most of the body
// screened, and each restore moves him a residual closer to the end of the cover.
bcombat_lean_min_screen = 2;
// Seconds a restore may take before it counts as failed.
bcombat_lean_restore_wait = 2.5;

bcombat_fnc_lean_is_pose = {
	params ["_pose"];
	_pose in bcombat_lean_poses
};

// True for the adjusted (leaned) states, including the transitions into and out of them.
bcombat_fnc_lean_adjusted = {
	params ["_anim"];
	_anim find "aadj" == 0 || { _anim find "_aadj" >= 0 }
};

// Whether bCombat may hold a lean now: the switch, its own STOP (an order or an engine ATTACK in its place ends the
// lean) and the mission's animation permission.
bcombat_fnc_lean_permitted = {
	params ["_unit"];
	bcombat_allow_lean && { currentCommand _unit == "STOP" } && { _unit checkAIFeature "ANIM" }
};

// [eye, muzzle, [pelvis, spine2, spine3], the same after the restore] (ASL) the lean would put where the soldier
// now kneels neutrally. The body samples are the actual hitpoints moved sideways. A projection, never an
// observation.
bcombat_fnc_lean_projection = {
	params ["_unit", "_pose"];
	(bcombat_lean_poses get _pose) params ["_eyeX", "_eyeZ", "_bodyX", "", "", "_residual"];
	private _side = _unit vectorModelToWorld [1, 0, 0];
	private _eye = (eyePos _unit) vectorAdd (_side vectorMultiply _eyeX) vectorAdd [0, 0, _eyeZ];
	(bcombat_stance_heights get "Middle") params ["_muzzleZ", "_eyeKneel"];
	private _muzzle = _eye vectorAdd [0, 0, _muzzleZ - _eyeKneel];
	private _body = [];
	private _after = [];
	{
		private _offset = _unit selectionPosition [_x, "HitPoints"];
		if (_offset isEqualTo [0, 0, 0]) exitWith { _body = []; _after = []; };
		private _at = _unit modelToWorldWorld _offset;
		_body pushBack (_at vectorAdd (_side vectorMultiply (_bodyX select _forEachIndex)));
		_after pushBack (_at vectorAdd (_side vectorMultiply _residual));
	} forEach ["pelvis", "spine2", "spine3"];
	[_eye, _muzzle, _body, _after]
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
// and the rays spent: [entries, probes]. Only a settled neutral rifle kneel can lean, under bCombat's own STOP and
// with animation permitted, only at a contact he has personally seen within bcombat_lean_sight_age (_age from
// bcombat_fnc_opening_age), and only when the lean and the kneel after it each keep bcombat_lean_min_screen torso
// samples behind cover. Without them the other entries are compared as usual.
bcombat_fnc_cover_leans = {
	params ["_unit", "_enemy", "_point", "_stance", "_screen", "_age"];
	if (!bcombat_allow_lean || { _age < 0 } || { _age > bcombat_lean_sight_age }
		|| { _stance != "Middle" } || { animationState _unit != bcombat_lean_base_anim }
		|| { !isNull objectParent _unit }
		|| { !([_unit] call bcombat_fnc_lean_permitted) }
		|| { (_unit getVariable ["bcombat_lean", []]) isNotEqualTo [] }
		|| { ([_unit, "leans", 0] call bcombat_fnc_cover_field) >= bcombat_lean_per_hold }) exitWith { [[], 0] };
	private _entries = [];
	private _probes = 0;
	{
		([_unit, _x] call bcombat_fnc_lean_projection) params ["_eye", "_muzzle", "_body", "_after"];
		_probes = _probes + 2;
		if !([_unit, _enemy, _point, _eye, _muzzle] call bcombat_fnc_lean_clear) then { continue };
		private _leaned = [_unit, _enemy, _point, _body] call bcombat_fnc_lean_screen;
		_probes = _probes + 3;
		if (_leaned < bcombat_lean_min_screen) then { continue };
		_probes = _probes + 3;
		if (([_unit, _enemy, _point, _after] call bcombat_fnc_lean_screen) < bcombat_lean_min_screen) then { continue };
		_entries pushBack [_x, _screen, _leaned];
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

// Enter a lean the opening comparison chose, for a voluntary look ("initiative") or the fire task's own peek
// ("fire"). Only from the neutral rifle kneel, on a local AI soldier, while bcombat_fnc_lean_permitted holds and no
// earlier lean is still being restored.
bcombat_fnc_lean_enter = {
	params ["_unit", "_pose", ["_trigger", "initiative"]];
	if (!local _unit || { !alive _unit } || { isPlayer _unit } || { animationState _unit != bcombat_lean_base_anim }
		|| { !([_unit] call bcombat_fnc_lean_permitted) }
		|| { (_unit getVariable ["bcombat_lean", []]) isNotEqualTo [] }) exitWith { false };
	_unit playMoveNow ((bcombat_lean_poses get _pose) select 3);
	// Public, so a new owner after a locality change can restore it (bcombat_fnc_lean_guard). The machine says
	// whose clock the entry time is on.
	_unit setVariable ["bcombat_lean", [_pose, time, clientOwner], true];
	[_unit] call bcombat_fnc_cover_note_lean;
	[_unit, "lean", "entered", "playMoveNow", _pose, _trigger] call bcombat_fnc_owner_log;
	[{ format ["lean enter unit=%1 pose=%2", _unit, _pose] }, 7] call bcombat_fnc_debug;
	true
};

// Restore the neutral kneel after a lean bCombat entered. One command per exit: the record stays, with
// bcombat_lean_restore on this machine, until the animation has been seen out of the adjusted states
// (bcombat_fnc_lean_confirm). Nothing is issued over a body bCombat no longer owns: an incapacitated or dead soldier,
// or a pose that is no longer the lean (a mission or engine animation, a vehicle). Those release the record. While a
// mission has claimed the body (an animation lock, a captive), carries him, or a player or Zeus has him, the record
// waits, with no command, for the guard: nobody else takes him out of the lean, and he would come back in it.
// Only where the soldier is local: a remote one keeps the public record for its owner's guard.
bcombat_fnc_lean_exit = {
	params ["_unit", ["_reason", ""], ["_attempt", 0]];
	private _lean = _unit getVariable ["bcombat_lean", []];
	if (_lean isEqualTo [] || { !local _unit }) exitWith { false };
	if (!isNil { _unit getVariable "bcombat_lean_restore" }) exitWith { true };
	private _anim = animationState _unit;
	// An entry time from another machine's clock is at least a locality change old.
	private _fresh = (_lean param [2, -1]) == clientOwner && { time - (_lean select 1) < 1 };
	private _command = switch (true) do {
		case (!alive _unit || { lifeState _unit == "INCAPACITATED" }): { "" };
		// Kneeling, still or walking (an order can walk him off leaned), or entering: the native crouch action.
		case (_anim find "aadjpknl" == 0 || { _anim find "amovpknlmstpsraswrfldnon_aadjpknl" == 0 }): { "PlayerCrouch" };
		// The transition may not have started yet; PlayerCrouch would be a no-op and let it play.
		case (_anim == bcombat_lean_base_anim && { _fresh }): { "AmovPknlMstpSrasWrflDnon" };
		// Stood or went prone while leaned: the opposite adjustment returns to neutral.
		case (_anim find "aadj" == 0): { ["AdjustR", "AdjustL"] select (_anim find "right" >= 0) };
		default { "" };
	};
	if (_command == "") exitWith {
		_unit setVariable ["bcombat_lean", nil, true];
		[_unit, "lean", "released", "", _reason] call bcombat_fnc_owner_log;
		[{ format ["lean release unit=%1 pose=%2 anim=%3 reason=%4", _unit, _lean select 0, _anim, _reason] }, 7] call bcombat_fnc_debug;
		false
	};
	if ([_unit] call bcombat_fnc_body_claimed || { isPlayer _unit } || { !isNull remoteControlled _unit } || { [_unit] call bcombat_fnc_body_taken }) exitWith {
		private _logged = (_unit getVariable ["bcombat_owner_log", []]) select { _x select 1 == "lean" };
		if (_logged isEqualTo [] || { ((_logged select -1) select 2) != "deferred" }) then {
			[_unit, "lean", "deferred", "", _reason] call bcombat_fnc_owner_log;
		};
		false
	};
	if (_command == "AmovPknlMstpSrasWrflDnon") then { _unit playMoveNow _command; } else { _unit playActionNow _command; };
	private _restore = [time, _reason, _command, _attempt];
	_unit setVariable ["bcombat_lean_restore", _restore];
	[_unit, "lean", "restoring", _command, _reason] call bcombat_fnc_owner_log;
	[{ format ["lean exit unit=%1 pose=%2 anim=%3 command=%4 reason=%5", _unit, _lean select 0, _anim, _command, _reason] }, 7] call bcombat_fnc_debug;
	[bcombat_fnc_lean_confirm, bcombat_fnc_lean_restored, [_unit, _restore], bcombat_lean_restore_wait, bcombat_fnc_lean_unconfirmed] call CBA_fnc_waitUntilAndExecute;
	true
};

// While a restore is in flight: done once the animation is out of the adjusted states (from half a second on, so a
// transition that has not yet started cannot pass for the neutral kneel), or once the record is no longer this
// restore's.
bcombat_fnc_lean_confirm = {
	params ["_unit", "_restore"];
	isNull _unit || { !local _unit } || { !alive _unit }
		|| { !((_unit getVariable ["bcombat_lean_restore", []]) isEqualRef _restore) }
		|| { time - (_restore select 0) >= 0.5 && { !([animationState _unit] call bcombat_fnc_lean_adjusted) } }
};

bcombat_fnc_lean_restored = {
	params ["_unit", "_restore"];
	if (isNull _unit || { !((_unit getVariable ["bcombat_lean_restore", []]) isEqualRef _restore) }) exitWith {};
	_unit setVariable ["bcombat_lean_restore", nil];
	// A new owner restores for itself (bcombat_fnc_lean_guard).
	if (!local _unit) exitWith {};
	_unit setVariable ["bcombat_lean", nil, true];
	[_unit, "lean", ["released", "restored"] select (alive _unit), _restore select 2,
		format ["%1 s", (round ((time - (_restore select 0)) * 100)) / 100]] call bcombat_fnc_owner_log;
};

// The restore did not show within bcombat_lean_restore_wait. One more command, chosen for the pose he is in now,
// then the record is released: never a pulse of commands. Not while somebody else has the body, for whom lean_exit lets it wait.
bcombat_fnc_lean_unconfirmed = {
	params ["_unit", "_restore"];
	if (isNull _unit || { !((_unit getVariable ["bcombat_lean_restore", []]) isEqualRef _restore) }) exitWith {};
	_unit setVariable ["bcombat_lean_restore", nil];
	if (!local _unit) exitWith {};
	[_unit, "lean", "unconfirmed", _restore select 2, animationState _unit] call bcombat_fnc_owner_log;
	private _taken = [_unit] call bcombat_fnc_body_claimed || { isPlayer _unit } || { !isNull remoteControlled _unit } || { [_unit] call bcombat_fnc_body_taken };
	if ((_restore select 3) > 0 && { !_taken }) exitWith { _unit setVariable ["bcombat_lean", nil, true]; };
	[_unit, "retry", 1] call bcombat_fnc_lean_exit;
};

// Maintenance safety net: a lean whose peek no longer exists here (a missed exit path, a new owner after a
// locality change, bCombat switched off), that has lost its fire task, or that may no longer be held (the switch,
// its STOP, a mission animation lock that has since lifted) is restored.
bcombat_fnc_lean_guard = {
	params ["_unit"];
	private _lean = _unit getVariable ["bcombat_lean", []];
	if (_lean isEqualTo [] || { !local _unit } || { !isNil { _unit getVariable "bcombat_lean_restore" } }) exitWith {};
	if ((_unit getVariable ["bcombat_peek_stance", ""]) == (_lean select 0)
		&& { [_unit] call bcombat_fnc_lean_permitted }
		&& { ([_unit] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_fire" }
		&& { [_unit] call bcombat_fnc_in_scope }) exitWith {};
	[_unit, ["orphan", "disabled"] select !bcombat_allow_lean] call bcombat_fnc_lean_exit;
};

// --- A round stopped by his own cover ---
// A holder in the neutral kneel sees his own round strike his cover a metre or two from his muzzle. That is his own
// evidence that the cover blocks his firing lane. When a wall cuts a view the engine keeps firing at the contact
// for several seconds, all into the wall, and the lull after those shots then outlasts the sighting. The voluntary
// look's comparison therefore runs at once, while the sighting is still current (bcombat_fnc_initiative_try with
// its struck flag). A round that passes through the obstacle is fire through it, not an obstruction: the engine
// raises the projectile's Penetrated after its HitPart in the same frame, so the decision waits one frame.

// How far (m) from the muzzle a strike counts as the soldier's own cover.
bcombat_lean_struck_range = 3;

// FiredMan, local AI only. Watches the round of a soldier who could take the look: the switch, his own cover STOP,
// the neutral kneel, no task of his own and no lean in progress. At most one decision per maintenance clock.
bcombat_fnc_lean_watch_shot = {
	params ["_unit", "_weapon", "_bullet"];
	if (isNull _bullet || { !local _unit } || { !local _bullet } || { _weapon != primaryWeapon _unit }
		|| { time - (_unit getVariable ["bcombat_lean_struck", -1e6]) < bcombat_features_clock }
		|| { animationState _unit != bcombat_lean_base_anim }
		|| { (_unit getVariable ["bcombat_lean", []]) isNotEqualTo [] }
		|| { [_unit] call bcombat_fnc_has_task }
		|| { !([_unit] call bcombat_fnc_lean_permitted) }
		|| { !([_unit, "move"] call bcombat_fnc_owner_holds) }) exitWith {};
	_bullet setVariable ["bcombat_lean_shot", [_unit, getPosASL _bullet]];
	_bullet addEventHandler ["HitPart", { _this call bcombat_fnc_lean_shot_hit }];
	_bullet addEventHandler ["Penetrated", { _this call bcombat_fnc_lean_shot_through }];
};

// Projectile HitPart. Only the round's first strike counts.
bcombat_fnc_lean_shot_hit = {
	params ["_bullet", "_hit", "", "_pos"];
	(_bullet getVariable ["bcombat_lean_shot", []]) params [["_unit", objNull], ["_from", []]];
	if (isNull _unit || { _bullet getVariable ["bcombat_lean_hit", false] }) exitWith {};
	_bullet setVariable ["bcombat_lean_hit", true];
	if (isNull _hit || { _hit isKindOf "CAManBase" } || { _from distance2D _pos > bcombat_lean_struck_range }) exitWith {};
	[{ _this call bcombat_fnc_lean_struck }, [_unit, diag_frameNo]] call CBA_fnc_execNextFrame;
};

// Projectile Penetrated: the round went through whatever it struck near the muzzle.
bcombat_fnc_lean_shot_through = {
	params ["_bullet", "", "", "_entry"];
	(_bullet getVariable ["bcombat_lean_shot", []]) params [["_unit", objNull], ["_from", []]];
	if (isNull _unit || { _from distance2D _entry > bcombat_lean_struck_range }) exitWith {};
	_unit setVariable ["bcombat_lean_through", diag_frameNo];
};

// The frame after a near strike that did not pass through. The look itself rechecks every permission.
bcombat_fnc_lean_struck = {
	params ["_unit", "_frame"];
	if (isNull _unit || { !alive _unit } || { !local _unit } || { (_unit getVariable ["bcombat_lean_through", -1]) >= _frame }
		|| { time - (_unit getVariable ["bcombat_lean_struck", -1e6]) < bcombat_features_clock }) exitWith {};
	_unit setVariable ["bcombat_lean_struck", time];
	private _holding = [_unit, "move"] call bcombat_fnc_owner_holds;
	private _choice = [_unit, _unit findNearestEnemy _unit, _holding, true] call bcombat_fnc_initiative_try;
	// The outcome names the pose a look took, "edge" for the walk to the end of the cover, or "none".
	private _outcome = switch (_choice) do {
		case "fire": { ((_unit getVariable ["bcombat_fire_state", createHashMap]) getOrDefault ["opening", []]) param [0, "fire"] };
		case "shift": { "edge" };
		default { "none" };
	};
	[_unit, "look", "considered", _outcome, "round stopped by own cover", "struck"] call bcombat_fnc_owner_log;
};
