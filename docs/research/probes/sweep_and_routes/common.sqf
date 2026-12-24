// Output of the route probe. It runs on whichever machine is under test: the server or a Headless Client.
CM_out = [];
CM_say = { CM_out pushBack format _this; };
CM_reply = {
	params ["_name"];
	CM_done = [_name, clientOwner, isServer, CM_out];
	if (isServer) then { CM_doneHere = CM_done; } else { CM_doneThere = CM_done; publicVariableServer "CM_doneThere"; };
};
