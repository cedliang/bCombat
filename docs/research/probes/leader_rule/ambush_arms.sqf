// Two arms in every mission of the ambush of ../moving_start/fights, for a follower whose leader runs to cover too. Goes in
// front of fight.sqf (run.py --extra). The dev feature is on in every field. In every second one such a man may make a direct
// run with a doMove of his own, in the others the rule of master stands and he walks first. Mission by mission the fields
// change places.
//
// The question is put to bcombat_fnc_cover_behind_leader_wanted when a direct run has been found clear and his leader is on
// his way. So the same men are known in both arms, and up to that moment nothing sets them apart. The request's "what" gets
// after a "#": the arm (1 may run), seconds from the request to the question, his speed then. ambush_arms.py reads it.
bcombat_dev_body = true;
MS_mission = _this select 0;
MS_arm = { params ["_u"]; private _id = _u getVariable "MS_id"; !isNil "_id" && { ((_id select 0) + MS_mission) mod 2 == 1 } };
bcombat_fnc_cover_behind_leader_wanted = {
	params ["_u"];
	private _arm = [_u] call MS_arm;
	isNil {
		private _r = _u call MS_record;
		if (count _r > 0 && { !("#" in (_r get "what")) }) then {
			_r set ["what", [_r get "what", parseNumber _arm, (time - (_r get "t")) toFixed 3, (vectorMagnitude velocity _u) toFixed 1] joinString "#"];
		};
	};
	_arm
};
