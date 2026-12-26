// Empty-map sensitivity test. Compare with the two recorded answers
// before using any alternative stop length or direction.
{
	_x params ["_arm","_key","_index","_pos","_speed","_heading","_aim","_slide"];
	_pos params ["_i","_j","_dx","_dy","_z"];
	private _origin = [_i*100+_dx,_j*100+_dy,_z];
	bcombat_dev_body = _arm == "surface";
	bcombat_hop_house_ends = true;
	private _boxes = [objNull,ASLToAGL _origin,30] call bcombat_fnc_hop_boxes_collect;
	private _limit = 0.2 * bcombat_hop_turn_rate;
	private _delta = ((_aim - _heading + 540) mod 360) - 180;
	private _next = _heading + ((_delta max -_limit) min _limit);
	private _knee = _origin vectorAdd ([sin _heading,cos _heading,0] vectorMultiply (0.2 * _speed));
	private _first = [objNull,_origin,_knee,0.25,_boxes,true] call bcombat_fnc_hop_boxes_clear;
	private _answers = [_first];
	{
		private _tip = _knee vectorAdd ([sin _x,cos _x,0] vectorMultiply _slide);
		_answers pushBack (_first && { [objNull,_knee,_tip,0.25,_boxes,true] call bcombat_fnc_hop_boxes_clear });
	} forEach [_heading,_next,_heading - _limit,_heading + _limit];
	diag_log text ("[SWEEP] " + str [_arm,_key,_index,_answers]);
} forEach ST_rows;
true
