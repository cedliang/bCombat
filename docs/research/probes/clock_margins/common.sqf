// Shared by the clock-margin probes. Runs on whichever machine is under test: the server or a Headless Client.
// One long frame of _len seconds, from unscheduled code. A while loop ends after 10,000 rounds there, a for loop does not.
CM_hitch = {
	params ["_len"];
	private _t = diag_tickTime;
	for "_i" from 0 to 1e7 do { if (diag_tickTime - _t >= _len) exitWith {}; };
	diag_tickTime - _t
};
CM_out = [];
CM_say = { CM_out pushBack format _this; };
CM_reply = {
	params ["_name"];
	CM_done = [_name, clientOwner, isServer, CM_out];
	if (isServer) then { CM_doneHere = CM_done; } else { CM_doneThere = CM_done; publicVariableServer "CM_doneThere"; };
};
