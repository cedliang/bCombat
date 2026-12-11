// ----------------------------------------
// bCombat Library: utility.sqf
// ----------------------------------------
// The cover decision as one scored choice (roadmap A12 part 2, B4's first slice). A soldier under fire weighs, in
// bcombat_fnc_cover_score's units:
//   stay      the protection where he stands, as a candidate with no travel, plus bcombat_cover_stay_bonus
//   continue  the protection at the point he is already walking to, scored the same way
//   press     carrying on: fire from here, or keep advancing (bcombat_fnc_cover_press_utility)
//   cover     the best spot bcombat_fnc_find_cover_pos found
// and the highest wins (bcombat_fnc_evasive_cover). Mission locks and orders stay hard gates in front of it: they
// decide whose soldier it is, not what he prefers. How the winner is carried out (doMove or moveTo, the posture) is
// left to the code that already does it.

// Being in cover already is worth this much over reaching the same cover: no run, no arrival tolerance. At 20 a
// protected stance or a protected destination always outscores a move (bcombat_cover_score_ceiling).
bcombat_cover_stay_bonus = 20;
// The best score a cover candidate can reach with a threat anchor: full-height hard cover (55) with a sheltered
// approach (8). The direction term cannot add to it while bcombat_cover_forward_weight <= 1, because a candidate
// never gains more metres along the heading than it costs in travel. The search runs only when the best option that
// does not move scores below this.
bcombat_cover_score_ceiling = 63;

// The [name, score, ...] entry of _options with the highest score; the earlier one wins a tie. [] for none.
bcombat_fnc_utility_best = {
	params [["_options", [], [[]]]];

	private _best = [];
	{
		if (_best isEqualTo [] || { (_x select 1) > (_best select 1) }) then { _best = _x; };
	} forEach _options;
	_best
};

// The value of carrying on rather than moving to cover. 0 keeps the old rule: any cover spot scoring above 0 wins.
bcombat_fnc_cover_press_utility = {
	params ["_unit"];
	0
};

// Records the decision for the dev overlay and the debug log: [time, winner, [[name, score], ...], winner terms].
bcombat_fnc_cover_decision_note = {
	params ["_unit", "_winner", "_options", ["_terms", createHashMap]];

	private _scores = _options apply { [_x select 0, round (_x select 1)] };
	_unit setVariable ["bcombat_cover_decision", [time, _winner, _scores, _terms]];
	[{ format ["A12 cover decision unit=%1 -> %2 %3 terms=%4", _unit, _winner, _scores, _terms] }, 30] call bcombat_fnc_debug;
};
