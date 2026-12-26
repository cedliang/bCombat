// ----------------------------------------
// bCombat Library: memory.sqf
// ----------------------------------------
// What a soldier remembers of the enemies he or his squad has seen (docs/plans/watching_corner.md). Work in progress behind
// bcombat_dev_body: with it off nothing is stored and nobody remembers.
//
// Arma keeps an enemy who is out of sight in its lists for minutes, but his place there runs on the way he last went and is
// 30 to 45 m off within nine seconds, a squadmate's report has no date, and the squad is told of every death within two
// seconds whether anybody saw it or not. So the mod keeps a sighting of its own: the place as it was at that moment, and when.
//
// One entry for each enemy: [enemy, place ASL, mission time of the sighting, who saw him, the side the enemy was taken for].
// It is written twice, on the soldier who saw and on his squad: he keeps his own when he joins another squad, and his squad
// keeps it when he falls. Both stores belong to this machine and are never sent.
//
// bcombat_fnc_memory_note writes, from where the mod sees a sighting confirmed anyway (geometry.sqf). bcombat_fnc_memory_known
// is the one way to read. An entry is a place for bcombat_initiative_memory_seconds and after that only a direction, and the
// reader is given no more than that. A look at where he was is the one exception (docs/plans/look_on_memory.md): it costs a few
// seconds and nothing is fired, so it is given the old place.

// Seconds until he forgets a sighting, and how many enemies he and his squad remember, the latest first.
bcombat_memory_seconds = 180;
bcombat_memory_most = 8;
// An old sighting nearer than this (m) says nothing: a man who walked for half a minute can be on any side of him.
bcombat_memory_near = 25;

// A look on memory: a holder looks at where an enemy was seen after 30 s too (lib/blind_hold.sqf).
if (isNil "bcombat_look_memory") then { bcombat_look_memory = true; };
bcombat_fnc_look_memory_on = { bcombat_dev_body && { bcombat_look_memory } };
// What it is worth of a look on a fresh report: nothing while his squad has had an enemy in view or has looked in the first number of
// seconds, all of it from the second on. Of that so much is left when the memory is about to go.
bcombat_look_memory_blind = [20, 60];
bcombat_look_memory_least = 1/3;

// _place is where _enemy was at _seen, already confirmed to be in the soldier's view. Same machine only.
bcombat_fnc_memory_note = {
	params ["_unit", "_enemy", "_place", "_seen", "_side"];
	if (!bcombat_dev_body || { isNull _enemy } || { !local _unit }) exitWith {};
	private _entry = [_enemy, _place, _seen, _unit, _side];
	{
		private _list = (_x getVariable ["bcombat_memory", []]) select {
			!isNull (_x select 0) && { time - (_x select 2) < bcombat_memory_seconds }
		};
		private _index = _list findIf { (_x select 0) == _enemy };
		if (_index < 0) then {
			_list pushBack _entry;
			if (count _list > bcombat_memory_most) then {
				private _dates = _list apply { _x select 2 };
				_list deleteAt (_dates find (selectMin _dates));
			};
		} else {
			if (_seen > ((_list select _index) select 2)) then { _list set [_index, _entry]; };
		};
		_x setVariable ["bcombat_memory", _list];
	} forEach [_unit, group _unit];
	[_unit, _seen, -1] call bcombat_fnc_memory_note_eyes;
};

// When his squad last had an enemy in view, and when one of them last began a look: [view, look], -1 for never. One pair on the
// group. Nobody is told to look by it: it only makes a look worth less to the others for a while.
bcombat_fnc_memory_note_eyes = {
	params ["_unit", "_view", "_look"];
	if (!bcombat_dev_body || { !local _unit }) exitWith {};
	([_unit] call bcombat_fnc_memory_eyes) params ["_viewed", "_looked"];
	(group _unit) setVariable ["bcombat_squad_eyes", [_viewed max _view, _looked max _look]];
};
bcombat_fnc_memory_eyes = {
	params ["_unit"];
	(group _unit) getVariable ["bcombat_squad_eyes", [-1, -1]]
};

// The share of a fresh report's worth that a look at a sighting of _age seconds has for him now.
bcombat_fnc_memory_worth = {
	params ["_unit", "_age"];
	private _last = selectMax ([_unit] call bcombat_fnc_memory_eyes);
	private _blind = if (_last < 0) then { _age } else { time - _last };
	bcombat_look_memory_blind params ["_from", "_full"];
	(linearConversion [_from, _full, _blind, 0, 1, true])
		* (linearConversion [bcombat_initiative_memory_seconds, bcombat_memory_seconds, _age, 1, bcombat_look_memory_least, true])
};

// How far (m) he may have gone from there: half a metre for each second after which it is no place any more.
bcombat_fnc_memory_error = { (((_this - bcombat_initiative_memory_seconds) max 0) / 2) };

// The enemies he remembers, the latest first, each as
//   [enemy, seconds since the sighting, bearing from _from, place ASL, who saw him]
// The place is [] once it is older than bcombat_initiative_memory_seconds, but for _placed, which is for a look alone. An old one closer
// than bcombat_memory_near is left out.
// The enemy may be dead or gone from there, unknown to him: ask nothing of the object that he cannot know. He is only the name of the entry.
bcombat_fnc_memory_known = {
	params ["_unit", ["_from", []], ["_placed", false]];
	if (!bcombat_dev_body || { isNull _unit } || { !local _unit }) exitWith { [] };
	if (_from isEqualTo []) then { _from = getPosASL _unit; };
	private _entries = [];
	private _his = _unit getVariable ["bcombat_memory", []];
	{
		private _entry = _x;
		private _same = _entries findIf { (_x select 0) == (_entry select 0) };
		if (_same < 0) then { _entries pushBack _entry; } else {
			if ((_entry select 2) > ((_entries select _same) select 2)) then { _entries set [_same, _entry]; };
		};
	} forEach (_his + ((group _unit) getVariable ["bcombat_memory", []]));

	private _side = side group _unit;
	private _known = [];
	private _order = [];
	{
		_x params ["_enemy", "_place", "_seen", "_who", "_enemySide"];
		private _age = time - _seen;
		// The mission's word goes before a memory: a changed alliance, a captive, ignoreTarget and forgetTarget.
		if (isNull _enemy || { _age < 0 } || { _age >= bcombat_memory_seconds } || { _side getFriend _enemySide >= 0.6 } || { captive _enemy }) then { continue };
		(_unit targetKnowledge _enemy) params ["_group", "_personal", "", "", "", "", "", "_ignored"];
		if (_ignored || { !_group && { !_personal } }) then { continue };
		private _old = _age >= bcombat_initiative_memory_seconds;
		if (_old && { _from distance2D _place < bcombat_memory_near }) then { continue };
		_order pushBack [_age, count _known];
		_known pushBack [_enemy, _age, _from getDir _place, [+_place, []] select (_old && { !_placed }), _who];
	} forEach _entries;
	_order sort true;
	_order apply { _known select (_x select 1) }
};

// An enemy died. Arma tells every squad that knew him, and "alive" would tell the mod. A soldier knows it when he or a man of his
// squad had the spot in view as it happened. The others go on remembering where he was seen, until that is too old or a look
// there shows nobody. Called on every machine for its own soldiers.
bcombat_fnc_memory_death = {
	params ["_dead"];
	if (!bcombat_dev_body) exitWith {};
	private _has = { ((_this getVariable ["bcombat_memory", []]) findIf { (_x select 0) == _dead }) >= 0 };
	{
		private _holders = ([_x] + units _x) select { _x call _has };
		if (_holders isEqualTo []) then { continue };
		private _witness = (units _x) findIf {
			alive _x && { local _x } && { lifeState _x != "INCAPACITATED" }
				&& { ([_x, "VIEW", _dead] checkVisibility [eyePos _x, aimPos _dead]) > bcombat_visibility_threshold }
		};
		if (_witness < 0) then { continue };
		{
			_x setVariable ["bcombat_memory", (_x getVariable ["bcombat_memory", []]) select { (_x select 0) != _dead }];
		} forEach _holders;
	} forEach allGroups;
};

// Nothing is carried to another machine, and nothing kept for a return: a death he sees meanwhile would not reach what lies here.
bcombat_fnc_memory_forget = {
	params ["_unit"];
	_unit setVariable ["bcombat_memory", nil];
	if (!local group _unit) then {
		(group _unit) setVariable ["bcombat_memory", nil];
		(group _unit) setVariable ["bcombat_squad_eyes", nil];
	};
};
