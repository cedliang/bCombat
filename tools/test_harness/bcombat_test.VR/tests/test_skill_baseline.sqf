// A soldier's normal aiming accuracy and spotting distance on the server: bCombat's own penalty never becomes normal, a
// mission's change always does. The cases N1 to N5 and M1 to M4 are listed in skill_baseline_fixture.sqf.
{
	_x params ["_case", "_passed", "_detail"];
	[_passed, format ["%1: %2", _case, _detail]] call BCT_assertTrue;
} forEach ([[3000, 125, 0]] call compile preprocessFileLineNumbers "tests\skill_baseline_fixture.sqf");
