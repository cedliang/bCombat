// Issue a matching private or team order alongside the edit, or give
// the route two frames to settle first. Test the late visible snapshot.
if (_u getVariable "CP_afterEdit") then { sleep 0.08; };
if (_kind in ["earlyTeam","earlyPersonal","personal"]) then {
	[_u,"newInput"] call CP_mark;
	if (_kind == "earlyTeam") then { (units _g) doMove _next; } else { _u doMove (_u getVariable "CP_goal"); };
};
sleep 0.2;
[_u,"settledProbe"] call CP_mark;
