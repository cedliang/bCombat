if (!_hc) exitWith { false };
if !(call BCR_clearStock) exitWith { false };
private _peer = owner HC1;
private _serial = 0;
private _broken = false;
private _rpc = {
	params ["_machine", "_op", ["_args", []]];
	if (_broken) exitWith { [false] };
	private _response = [false];
	private _start = diag_tickTime;
	if (_machine == clientOwner) then {
		_response = [_op, _args] call BCR_node;
	} else {
		_serial = _serial + 1;
		BCR_ack = [];
		[[_serial, _op, _args], {
			params ["_serial", "_op", "_args"];
			if (_op == "boot") then { call compile preprocessFileLineNumbers "node.sqf" };
			private _out = [_op, _args] call BCR_node;
			BCR_ack = [_serial, clientOwner, _out, diag_tickTime, time];
			publicVariableServer "BCR_ack";
		}] remoteExec ["spawn", _machine];
		private _ok = [{ (BCR_ack param [0, -1]) == _serial }, 24, 0.02] call BCT_waitUntil;
		if (_ok && { (BCR_ack select 1) == _machine }) then {
			_response = BCR_ack select 2;
			["ack", _serial, _machine, _op, _start, BCR_ack select 3, diag_tickTime, BCR_ack select 4, time] call BCR_log;
		};
	};
	if (isNil "_response" || { !(_response param [0, false]) }) exitWith {
		_broken = true;
		[false, format ["event peer %1 failed %2 at request %3", _machine, _op, _serial]] call BCT_assertTrue;
		[false]
	};
	_response
};
private _both = [clientOwner, _peer];
private _collect = {
	{
		private _reply = [_x, "drain"] call _rpc;
		{ _x call BCR_log } forEach (_reply param [1, []]);
	} forEach _both;
};
private _execute = {
	params ["_op", ["_args", []]];
	{ [_x, _op, _args] call _rpc } forEach _both;
	!_broken
};
private _program = switch (_case) do {
	case "transferCap";
	case "transferSwapped";
	case "transferNeutral";
	case "transferControl";
	case "transfer";
	case "transferReverse";
	case "commands";
	case "migrate": { ["commands", "orders.sqf"] };
	case "contactsHold";
	case "contactsHoldReverse";
	case "contactsExpiry";
	case "contactsDecay";
	case "contactsLate";
	case "contactsRepeat";
	case "contactsWait";
	case "contactsReset";
	case "contactsResetReverse";
	case "contactsNeutral";
	case "contactsNeutralForget";
	case "contactsNeutralWait";
	case "contactsNeutralReverse";
	case "contactsFollow";
	case "contactsFollowReverse";
	case "contactsSplit";
	case "contactsSplitQuiet";
	case "contactsSplitReverse";
	case "contactsHC";
	case "contactsHCReverse";
	case "contacts";
	case "contactsReverse": { ["knowledge", "contacts.sqf"] };
	case "unseenAged";
	case "unseenEarly";
	case "unseen";
	case "unseenReverse": { ["unknown", "unseen.sqf"] };
	case "loss";
	case "lossReverse";
	case "lossCreditAged";
	case "lossCreditHidden";
	case "lossCredit";
	case "lossControl";
	case "lossCreditReverse";
	case "lossHidden";
	case "lossHiddenReverse";
	case "lossDown";
	case "lossDownReverse";
	case "lossView";
	case "lossViewReverse": { ["losses", "loss.sqf"] };
	case "effectTrackEarlyParent";
	case "effectTrackEarlyParentReverse";
	case "effectTrackEarly";
	case "effectTrackEarlyNatural";
	case "effectTrackNaturalReverse";
	case "effectTrack";
	case "effectTrackNatural";
	case "effectNaturalRelocated";
	case "effectNaturalDefault";
	case "effectWaitLong";
	case "effectContactAll";
	case "effectContact";
	case "effectNatural";
	case "effectNaturalReverse";
	case "effectWait";
	case "effectAll";
	case "effectAllNatural";
	case "effectPilot";
	case "effect";
	case "effectReverse";
	case "effectDefault": { ["effect", "effects.sqf"] };
	default { ["notifications", "paired.sqf"] };
};
_program params ["_family", "_scene"];
call compile preprocessFileLineNumbers "node.sqf";
["boot", [_mode, _family]] call _execute;
if (!_broken) then { call compile preprocessFileLineNumbers _scene };
if (!_broken) then {
	call _collect;
	{
		private _reply = [_x, "finish"] call _rpc;
		["end", _x, _reply param [1, -1]] call BCR_log;
	} forEach _both;
};
BCR_ack = nil;
!_broken
