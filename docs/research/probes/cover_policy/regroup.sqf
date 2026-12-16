// Only the mission changes membership. Each observation reads the
// original two actors even if they no longer have a common group.
if (_since >= 0.40 && { !("left" in _st) }) then {
	_st set ["left",true];
	if (_role in ["back","pointBack","offsetBack"]) then { [_p] joinSilent (createGroup [west,true]); };
	[_u,"afterSplit"] call CP_during;
};
if (_since >= 1 && { !("order" in _st) }) then {
	_st set ["order",true];
	[_u,"whenAssigned"] call CP_during;
	if (_role in ["pointBack","offsetBack","samePoint","otherPoint"]) then { _u doMove _goal; };
};
if (_since >= 1.75 && { !("back" in _st) }) then {
	_st set ["back",true];
	[_u,"beforeRejoin"] call CP_during;
	if (_role in ["back","pointBack","offsetBack"]) then { [_p] joinSilent _g; };
	[_u,"afterRejoin"] call CP_during;
};
