// One initial order. The release panel includes explicit source removal controls.
// Capture each lane in memory so RPT writes do not compete with movement.
if !(call BCR_clearStock) exitWith { false };
if (_case in ["handoff","settle"]) exitWith { call compile preprocessFileLineNumbers "handoff.sqf" };
if (_case in ["site","room"]) exitWith { call compile preprocessFileLineNumbers "site.sqf" };
if (_case in ["advance","attack","lull","advanceWrite","attackWrite","lullWrite"]) exitWith {
    call compile preprocessFileLineNumbers "field.sqf"
};
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _watch = compile preprocessFileLineNumbers "watch.sqf";
private _boundary = _case in ["boundary","boundaryBend"];
private _onCue = _mode == "excluded";
private _first = compile preprocessFileLineNumbers "first.sqf";
if (_boundary || { _onCue }) then { call compile preprocessFileLineNumbers "boundary.sqf" };
private _stalled = compile preprocessFileLineNumbers "stalled.sqf";
private _order = compile preprocessFileLineNumbers "order.sqf";
private _after = compile preprocessFileLineNumbers "after.sqf";
if (_case == "induced") then { _after = compile preprocessFileLineNumbers "induce.sqf" };
private _interrupt = compile preprocessFileLineNumbers "interrupt.sqf";
private _deadline = _case in ["finishContact","finishTask"];
private _team = _case in ["suddenGroupOn","suddenGroupOff","suddenGroupChoice","suddenGroupTurn"];
private _timing = _case in ["concreteTiming","stoneTiming"];
private _extraSnap = _timing || { _case in ["snapTask","duelSnap","suddenSnap","snapHold","suddenHold","snapRace","suddenSnapOff","suddenHoldOff"] };
private _sudden = _case in ["suddenStop","suddenOn","suddenOff","suddenSnap","suddenHold","suddenSnapOff","suddenHoldOff"];
private _console = _case in ["poke","pokeAware"];
private _poke = compile preprocessFileLineNumbers "poke.sqf";
private _gapTest = _console || { _sudden } || { _deadline } || { _case in ["contactStop","contactBreak","taskBreak","snapTask","snapHold","snapRace"] };
private _writes = _case in ["suddenSignal","suddenOrigin","suddenFixed","suddenGate","suddenMeter"];
private _depth = _case in ["concreteDepth","stoneDepth"];
private _spread = _case in ["concreteSpread","stoneSpread"];
private _shape = _spread || { _depth } || { _timing } || { _case in ["concreteAngle","stoneAngle"] };
private _ranked = _shape || { _case in ["wallRank","duelRank","wallMargin","duelMargin","wallSpan","duelSpan","wallRay","duelRay","turnCourse","wallTurn","duelTurn","suddenGroupTurn"] };
private _endSlots = _ranked || { _case in ["wallEnds","duelEnds"] };
private _close = _shape || { _team } || { _gapTest } || { _writes } || { _case in ["close","walls","wallEnds","wallRank","wallMargin","wallSpan","wallRay","turnCourse","wallTurn","wallTrip","wallChoice","wallCourse"] };
private _sweep = _extraSnap || { _team } || { _console } || { _endSlots } || { _writes } || { _case in ["walls","wallModes","wallQuiet","wallTrip","duelTrip","wallChoice","wallCourse"] };
private _guard = compile preprocessFileLineNumbers "guards.sqf";
private _notice = _case in ["notice","noticeBend","lateNotice"];
private _issueTick = [0, 15] select (_case in ["delay","avoidLate","pulseLate","lateNotice"]);
private _catalog = call compile preprocessFileLineNumbers "cases.sqf";
if (count _catalog != 9) exitWith { false };
private _sign = [-1, 1] select (_cycles mod 2);
["world", worldName, _issueTick] call BCR_log;
private _sites = [];
if (worldName == "Altis") then { _sites = call compile preprocessFileLineNumbers "sites.sqf" };
if (worldName == "Altis" && { count _sites != 10 }) exitWith { false };
if (_case == "terrain") then {
    private _component = configFile >> "CfgBrains" >> "DefaultSoldierBrain" >> "Components" >> "AIBrainSuppressionComponent";
    { ["config", configName _x, getNumber _x] call BCR_log } forEach configProperties [_component, "isNumber _x", true];
};
private _machine = _onCue || { _case in ["machine","machineBend","machineCue","machineCueBend"] };
private _controls = [];
private _entries = [];
private _verify = {};
if (_machine) then {
    private _manifest = call compile preprocessFileLineNumbers "actors.sqf";
    _entries = _manifest select 1;
    _controls = _manifest select 2;
    _verify = compile preprocessFileLineNumbers "verify.sqf";
    ["controls",_manifest select 0,isClass (configFile >> "CfgPatches" >> "BCR_Controls")] call BCR_log;
};
if (_machine && { _controls findIf { !([objNull,-1,_x,_entries] call _verify) } >= 0 }) exitWith { false };
private _origins = _case in ["freshEarlyOrigin","freshEarlyRadar","suddenOrigin"];
private _early = (_origins && { !_writes }) || { _case in ["freshEarlyOn","freshEarlyOff","freshEarlySignal","freshEarlySense","freshEarlyRisk"] };
private _fresh = _early || { _case in ["freshOn","freshOff","freshSignal"] };
private _screened = _team || { _fresh } || { _sudden } || { _writes };
private _duel = _fresh || { _case in ["duelSnap","duelTrip","duelRay","duelTurn","duelSpan","duelMargin","duelRank","duelEnds","duel","duelDamage","rescue","routeLive","attentionLive","signalLive","revealOn","revealOff","answerOn","answerOff"] };
private _answer = _case in ["answerOn","answerOff"];
private _setting = _team || { _sudden } || { _answer } || { _case in ["revealOn","revealOff","freshOn","freshOff","freshEarlyOn","freshEarlyOff"] };
private _signal = _origins || { _writes } || { _case in ["signal","signalLive","freshSignal","freshEarlySignal","freshEarlySense","freshEarlyRisk"] };
if (_duel || { _console } || { _deadline } || { _screened } || { _extraSnap }) then {
    // Successive smoke and cover choices can exceed the usual ten diagnostic rows.
    [bcombat_owner_log_size == 10,"initial diagnostic limit"] call BCT_assertTrue;
    bcombat_owner_log_size = 64;
    ["history",bcombat_owner_log_size] call BCR_log;
};
if (_signal) then {
    if (_case == "freshEarlyRadar") then { bcombat_allow_cqb_radar = false };
    BCR_originalReveal = bcombat_fnc_reveal;
    call compile preprocessFileLineNumbers "signal.sqf";
    call compile preprocessFileLineNumbers "measured.sqf";
};
if (_setting || { _signal }) then {
    if (_setting) then { bcombat_allow_reveal = _case in ["revealOn","answerOn","freshOn","freshEarlyOn","suddenStop","suddenOn","suddenSnap","suddenHold","suddenGroupOn","suddenGroupChoice","suddenGroupTurn"] };
    ["awareness",bcombat_allow_reveal,bcombat_allow_cqb_radar] call BCR_log;
};
private _perception = _case in ["attention","attentionLive"];
if (_perception) then {
    ["awareness",bcombat_allow_reveal,bcombat_allow_cqb_radar] call BCR_log;
    call compile preprocessFileLineNumbers "perception.sqf";
};
private _review = _case in ["routeFirst","routeLive","routeGuard","race"];
if (_case in ["race","snapRace"]) then { call compile preprocessFileLineNumbers "orders.sqf" };
if (_review) then { call compile preprocessFileLineNumbers "review.sqf" };
private _paired = _team || { _case in ["roles","rolesBend","lightRoles"] };
private _all = [];
private _lanes = [];
private _rows = [];
BCB_foreignEvents = createHashMapFromArray [["hearing", 0], ["assignedTarget", 0], ["suppressed", 0], ["hit", 0]];
if (!_native) then {
    call BCB_beginIsolationCheck;
    call compile preprocessFileLineNumbers "variants.sqf";
    if (_case in ["wallChoice","wallCourse","suddenGroupChoice"]) then { call compile preprocessFileLineNumbers "choice.sqf" };
    if (_endSlots) then {
        if (_ranked) then { call compile preprocessFileLineNumbers "observe_slots.sqf" };
        BCR_originalOutdoor = bcombat_fnc_cover_eval_outdoor;
        BCR_ends = compile preprocessFileLineNumbers "ends.sqf";
        call compile preprocessFileLineNumbers "outdoor.sqf";
        ["outdoor",bcombat_cover_approach_bonus,bcombat_hop_max_dist] call BCR_log;
    };
    if (!_onCue) then { bcombat_allowed_sides = [west] };
    if (_case == "edge") then {
        BCR_due = [];
        BCR_frameCheck = addMissionEventHandler ["EachFrame", {
            BCR_due = BCR_due select {
                private _old = diag_frameNo > (_x getVariable "BCR_started");
                if (_old) then { [_x,"frame"] call BCR_signal };
                !_old
            };
        }];
    };
    if (_extraSnap || { _deadline } || { _case in ["length","events","resume"] }) then {
        call compile preprocessFileLineNumbers "alternate.sqf";
        (bcombat_task_registry get "bcombat_fnc_task_move_to_cover") set [0, BCR_alternate];
    };
    if (_case in ["pressure","upright","suddenMeter"]) then {
        if (_case != "suddenMeter") then { bcombat_allow_direct_hop = false };
        call compile preprocessFileLineNumbers "ablation.sqf";
    };
    if (_machine || { _case == "walk" }) then { bcombat_allow_direct_hop = false };
    ["defaults", bcombat_allow_direct_hop, bcombat_allow_cover, bcombat_degradation_distance] call BCR_log;
};

for "_i" from 0 to 8 do {
    private _arm = (_i + (_cycles - 1) * 4) mod 9;
    (_catalog select _arm) params ["_name", "_burst", "_length", ["_block", false], ["_miss", 1.5]];
    private _start = [1000 + (_i mod 3) * 3050, 1000 + floor (_i / 3) * 3050, 0];
    if (_sites isNotEqualTo []) then {
        private _site = if (_duel && { _i == 1 }) then { 9 } else { _i };
        _start = _sites select _site;
    };
    private _goal = _start vectorAdd [_sign * _length, 0, 0];
    if (_case == "induced") then { _goal set [1, (_start select 1) - 2] };
    private _range = if (_case == "range") then { [20,60,150] select floor (_arm/3) } else { 20 };
    if (_duel) then { _range = 40 };
    if (_close) then { _range = 15 };
    if (_case in ["freshEarlySense","freshEarlyRisk"]) then { _range = [25,40,90] select floor (_arm/3) };
    if (_answer) then { _range = [40,90,160] select floor (_arm/3) };
    if (_onCue) then { _range = 25 };
    private _bearing = if (_case == "bearing") then { _sign * ([-40,0,40] select floor (_arm/3)) } else { 0 };
    if (_shape) then {
        private _degrees = [20,15] select (_spread && { _cycles > 8 });
        _bearing = _sign * _degrees * (floor (_arm/3) - 1);
    };
    private _source = _start vectorAdd [_range * sin _bearing, _range * cos _bearing, 0];
    private _dir = [0,_goal getDir _source] select (_case == "bearing");
    private _wallPoint = _goal vectorAdd [1.45 * sin _dir, 1.45 * cos _dir, 0];
    private _wall = createVehicle ["Land_CncWall4_F", _wallPoint, [], 0, "CAN_COLLIDE"];
    _wall setDir _dir;
    if (_case in ["range","bearing"]) then { ["contact",_arm,_range,_bearing,_source,_dir] call BCR_log };
    _all pushBack _wall;
    if (_block) then {
        private _along = 6;
        private _offset = 0;
        private _facing = 90;
        if (_shape) then {
            private _orientation = [(_cycles - 1), (_cycles - 1) mod 8] select _spread;
            _facing = [90,270] select (_orientation >= 4);
        };
        if (_case in ["wallCourse","turnCourse"]) then {
            _along = [4.5,5.5,8] select floor (_arm / 3);
            _offset = [-1.2,0,1.2] select ((floor ((_cycles - 1) / 2)) mod 3);
            _facing = [90,270] select (_cycles > 6);
        };
        private _type = ["Land_CncWall4_F","Land_Stone_8m_F"] select (_case in ["stoneAngle","stoneTiming","stoneDepth","stoneSpread"]);
        private _barrier = createVehicle [_type, _start vectorAdd [_sign * _along, _offset, 0], [], 0, "CAN_COLLIDE"];
        _barrier setDir _facing;
        if (_shape || { _case in ["wallCourse","turnCourse"] }) then {
            // Reapply the centre after rotation. With rotation alone a ray can miss this shifted panel.
            _barrier setPosATL (_start vectorAdd [_sign * _along,_offset,0]);
            ["layout",_arm,_along,_offset,_facing,getDir _barrier,(getPosATL _barrier) vectorDiff _start] call BCR_log;
        };
        if (_answer || { _sweep }) then { _wall setVariable ["BCR_otherWall",_barrier] };
        _all pushBack _barrier;
        ["barrier", _arm, boundingBoxReal [_barrier, "Geometry"], getPosATL _barrier] call BCR_log;
        if (_name == "wideHit") then {
            {
                private _wing = createVehicle ["Land_CncWall4_F", _start vectorAdd [_sign * 6, _x, 0], [], 0, "CAN_COLLIDE"];
                _wing setDir 90;
                _all pushBack _wing;
            } forEach [-3.8, 3.8];
        };
    };
    // No captive or side transition in these encounters. Remove the sight screen at contact.
    if (_screened) then {
        private _screen = createVehicle ["Land_CncWall4_F",_start vectorAdd [0,_range * 0.75,0],[],0,"CAN_COLLIDE"];
        _screen setDir 0;
        private _second = createVehicle ["Land_CncWall4_F",_start vectorAdd [0,_range * 0.25,0],[],0,"CAN_COLLIDE"];
        _second setDir 0;
        private _veil = [_screen,_second];
        if (_team) then {
            // Some groups already knew of the other side at the end of setup.
            // Cover the head-height line and restore hearing for all actors at contact.
            private _p = _start vectorAdd [0,_range * 0.50,0.75];
            private _high = createVehicle ["Land_CncWall4_F",_p,[],0,"CAN_COLLIDE"];
            _high setDir 0;
            _high setPosATL _p;
            _veil pushBack _high;
        };
        _wall setVariable ["BCR_veil",_veil];
        _all append _veil;
    };
    private _class = if (_machine) then { (_controls select _arm) select 0 } else { "B_Soldier_F" };
    private _u = [west, _start, _class] call BCT_spawnUnit;
    if (_team) then { _u disableAI "HEARING" };
    if (_machine) then { [_u,_arm,_controls select _arm,_entries] call _verify };
    if (_paired) then {
        _u forceSpeed 0;
        if (_arm >= 3) then {
            private _back = _start vectorAdd [0,-8,0];
            private _other = (group _u) createUnit ["B_Soldier_F", _back, [], 0, "CAN_COLLIDE"];
            if (_team) then { _other disableAI "HEARING" };
            _other allowDamage false;
            _other allowFleeing 0;
            { _other disableAI _x } forEach ["MOVE","PATH","TARGET","AUTOTARGET","FIREWEAPON"];
            [_other, _i] call BCB_watchTrialUnit;
            _u setVariable ["BCR_partner",_other];
            if (_arm >= 6) then { (group _u) selectLeader _other };
            _all pushBack _other;
        };
    };
    private _s = [east, _source, ["O_Soldier_AR_F","O_Soldier_F"] select _duel] call BCT_spawnUnit;
    if (_team) then { _s disableAI "HEARING" };
    if (!_screened) then { _s setCaptive true };
    _u setPosATL _start;
    _s setPosATL _source;
    _u setDir (180 - 90 * _sign);
    (group _u) setBehaviour "AWARE";
    (group _u) setCombatMode "YELLOW";
    {
        _all pushBack _x;
        _x allowDamage false;
        _x allowFleeing 0;
        [_x, _i] call BCB_watchTrialUnit;
        if (_duel) then {
            _x addEventHandler ["Killed", { (_this select 0) setVariable ["BCR_kill",time] }];
        };
        _x setVariable ["BCR_rounds", []];
        _x addEventHandler ["FiredMan", { ((_this select 0) getVariable "BCR_rounds") pushBack time }];
    } forEach [_u, _s];
    { _s disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "AUTOCOMBAT"];
    _s setUnitPos "UP";
    (group _s) setBehaviour "COMBAT";
    (group _s) setCombatMode "BLUE";
    private _aim = _start vectorAdd [-_miss * _sign * cos _bearing - 4 * sin _bearing,
        _miss * _sign * sin _bearing - 4 * cos _bearing, 1.1];
    if (_close) then {
        _aim = _start vectorAdd [0,0,1];
        ["stream",_arm,_u distance2D _s,isDamageAllowed _u] call BCR_log;
    };
    _s setDir (_s getDir _aim);
    if (_duel) then {
        _s disableAI "FIREWEAPON";
        _s setDir ([(_s getDir _start),0] select _fresh);
    } else { _s doWatch _aim };
    _u setVariable ["BCR_pass", []];
    _u setVariable ["BCR_impact", []];
    _u setVariable ["BCR_path", []];
    _u setVariable ["BCR_goal", _goal];
    _u setVariable ["BCR_screen", _wall];
    if (_sweep) then { _u setVariable ["BCR_block",_wall getVariable "BCR_otherWall"] };
    _u setVariable ["BCR_arm", _name];
    if (_spread && { _arm mod 3 == 2 }) then { _u setVariable ["BCR_spread",true] };
    if (_depth) then { _u setVariable ["BCR_depth",(_arm mod 3) * 0.5] };
    if (_extraSnap) then {
        private _limit = ([ [0,12,18], [0,18,18] ] select (_case == "snapRace")) select (_arm mod 3);
        if (_timing) then {
            // Identical scoring. Check the longer route at dispatch or once after a stall.
            private _earlyRoute = _arm mod 3 == 1;
            _limit = [0,0,18] select (_arm mod 3);
            _u setVariable ["BCR_earlyRoute",_earlyRoute];
            ["timing",_arm,_earlyRoute,_limit] call BCR_log;
        };
        if (_case in ["snapHold","suddenHold","suddenHoldOff"]) then { _u setVariable ["BCR_wait",2.5] };
        if (_case == "snapRace") then {
            _u setVariable ["BCR_challenge",[floor (_arm/3),_arm mod 3]];
            _u setVariable ["BCR_trip",[time,_goal,_start,0]];
        };
        _u setVariable ["BCR_limit",_limit];
        ["allowance",_arm,_limit,bcombat_hop_snap_dist,bcombat_hop_max_dist] call BCR_log;
    };
    if (_origins) then {
        private _sources = [["incoming","hearing","danger"],["hearing","danger"],["incoming","danger"],
            ["incoming","hearing"],["incoming"],["hearing"],["danger"],[],["incoming","hearing","danger"]];
        _u setVariable ["BCR_sources",_sources select _arm];
    };
    if (_review) then { _u setVariable ["BCR_monitor",true] };
    if (_case == "race") then { _u setVariable ["BCR_race",[floor (_arm/3),_arm mod 3]] };
    _u setVariable ["BCR_launch", _name == "launchHit"];
    _u setVariable ["BCR_checks", []];
    _u setVariable ["BCR_route", []];
    if (_case == "injury" || { _duel } || { _close }) then {
        _u addEventHandler ["Hit", {
            ((_this select 0) getVariable "BCR_checks") pushBack [time,"physical",_this select 2];
        }];
    };
    if (_answer || { _deadline } || { _console }) then {
        _u setVariable ["BCR_response",[]];
        _u addEventHandler ["FiredMan", {
            params ["_u","_w"];
            private _ordinary = _w != "" && { _w in [primaryWeapon _u,handgunWeapon _u] };
            (_u getVariable "BCR_response") pushBack [time,_ordinary,_w == "Throw"];
        }];
    };
    _u addEventHandler ["Suppressed", {
        params ["_u", "_d"];
        (_u getVariable "BCR_pass") pushBack [time, _d];
    }];
    _u addEventHandler ["HitPart", {
        (((_this select 0) select 0) getVariable "BCR_impact") pushBack time;
    }];
    _u addEventHandler ["PathCalculated", {
        params ["_u", "_path"];
        private _p = getPosATL _u;
        private _len = 0;
        if (_u getVariable ["BCR_listen",false]) then {
            _u setVariable ["BCR_listen",false];
            if (isNil { _u getVariable "BCR_gate" }) then { _u setVariable ["BCR_gate",time] };
        };
        private _goal = _u getVariable "BCR_goal";
        private _farthest = 0;
        {
            _len = _len + (_p distance2D _x);
            _farthest = _farthest max (_x distance2D _goal);
            _p = _x;
        } forEach _path;
        (_u getVariable "BCR_route") pushBack [time, _len, _farthest];
        (_u getVariable "BCR_path") pushBack [time, count _path,
            if (_path isEqualTo []) then { -1 } else { (_path select -1) distance2D (_u getVariable "BCR_goal") }];
    }];
    if (_onCue) then { [_u] call _first };
    _lanes pushBack [_u, _s, _goal, _name, _burst, _start, _arm, _block, _miss];
};
if (_mode == "detail") then {
    { [[_x select 0, 8] call BCT_waitUnitInit, "subject init"] call BCT_assertTrue } forEach _lanes;
};
private _trace = scriptNull;
if (_case == "trace" && { isNil "U" }) then {
    missionNamespace setVariable ["U",(_lanes select 0) select 0];
    missionNamespace setVariable ["BCR_contact",(_lanes select 0) select 1];
    _trace = call compile preprocessFileLineNumbers "trace.sqf";
    missionNamespace setVariable ["BCR_contact",nil];
    missionNamespace setVariable ["U",nil];
};
sleep 3;
{
    _x params ["_u", "_s", "_goal", "_name", "_burst", "_start", "_arm", "_block", "_miss"];
    private _atGoal = (lineIntersectsSurfaces [eyePos _s, AGLToASL (_goal vectorAdd [0,0,1]), _s, _u, true, 1, "FIRE", "GEOM"]) isNotEqualTo [];
    private _obstacle = lineIntersectsSurfaces [AGLToASL (_start vectorAdd [0,0,1]), AGLToASL (_goal vectorAdd [0,0,1]), _s, _u, true, 1, "GEOM"];
    if (_shape || { _case in ["wallCourse","turnCourse"] }) then {
        private _wall = _u getVariable "BCR_block";
        private _p = getPosASL _wall;
        private _width = [-1.5,0,1.5] apply {
            private _hits = lineIntersectsSurfaces [_p vectorAdd [-2,_x,1],_p vectorAdd [2,_x,1],_s,_u,true,1,"GEOM"];
            _hits findIf { _x select 2 == _wall || { _x select 3 == _wall } } >= 0
        };
        private _onLine = _obstacle findIf { _x select 2 == _wall || { _x select 3 == _wall } } >= 0;
        ["solid",_arm,_onLine,_width,(getPosATL _wall) vectorDiff _start] call BCR_log;
        if (_shape) then {
            ["shape",_arm,typeOf _wall,(getPosATL _s) vectorDiff _start] call BCR_log;
        };
    };
    private _ok = _u distance2D _start < 0.25 && { vectorMagnitude velocity _u < 0.3 }
        && { _atGoal && { _block == (_obstacle isNotEqualTo []) } && { ([_u, _s] call BCB_isExposed) != _screened } }
        && { _u checkAIFeature "MOVE" && { _u checkAIFeature "PATH" } }
        && { (_s getVariable "BCR_rounds") isEqualTo [] && { (_u getVariable "BCR_rounds") isEqualTo [] } };
    ["lane", _arm, _forEachIndex, _name, _burst, _start, _goal, _block, _miss,
        _ok, _atGoal, count _obstacle, currentCommand _u, stance _u, behaviour _u, getSuppression _u, _u knowsAbout _s] call BCR_log;
    [_ok, format ["lane %1 start or geometry", _arm]] call BCT_assertTrue;
    if (_case == "snapRace") then { [_u] call BCR_listen };
    if (_paired) then {
        private _right = (leader _u == _u) == (_arm < 6) && { count units _u == ([1,2] select (_arm >= 3)) };
        ["role",_arm,_right,leader _u == _u,count units _u] call BCR_log;
        [_right,"intended group role"] call BCT_assertTrue;
        if (_team && { _arm >= 3 }) then {
            private _peer = _u getVariable "BCR_partner";
            ["pair",_arm,_peer knowsAbout _s,_s knowsAbout _peer,[_peer,_s] call BCB_isExposed,
                _peer distance2D _u,local _peer] call BCR_log;
        };
    };
    if (_screened) then {
        ["screen",_arm,captive _s,str side _s,_u knowsAbout _s,_s knowsAbout _u,[_u,_s] call BCB_isExposed] call BCR_log;
    };
    _u setVariable ["bcombat_owner_log", []];
} forEach _lanes;

private _actors = _all select { _x isKindOf "CAManBase" };
if (_sweep) then { call compile preprocessFileLineNumbers "sweep.sqf" };
private _snapshot = compile preprocessFileLineNumbers "snapshot.sqf";
// Both clocks use the same contact information, stream and partner observations.
// The caller supplies the current lane, scene flags and tick.
private _readContact = {
    if ((_setting || { _signal }) && { _tick in [10,40,79,130] }) then {
        _rows pushBack ["status",_arm,_tick,bcombat_allow_reveal,bcombat_allow_cqb_radar];
    };
    if (_screened && { _tick == 2 }) then {
        _rows pushBack ["unscreened",_arm,_t,captive _s,str side _s,[_u,_s] call BCB_isExposed];
    };
    if ((_screened || { _answer } || { _notice && { _case != "notice" } }) && { _tick mod 2 == 0 }) then {
        private _k = _u targetKnowledge _s;
        _rows pushBack ["recognition",_arm,_tick,time - _t0,_k select 0,_k select 1,_k select 2,
            _k select 3,str (_k select 4),(assignedTarget _u) == _s,_u knowsAbout _s];
    };
};
private _readStream = {
    if (_t < _burst && { !_gapTest || { !(_x call _interrupt) } }) then {
        private _w = currentWeapon _s;
        _s setAmmo [_w, 100];
        _s setWeaponReloadingTime [_s, currentMuzzle _s, 0];
        _s forceWeaponFire [_w, (getArray (configFile >> "CfgWeapons" >> _w >> "modes")) select 0];
    };
    if (_paired && { _arm >= 3 }) then {
        private _partner = _u getVariable "BCR_partner";
        _rows pushBack ["peer", _arm, _t, behaviour _partner, leader _u == _u,
            _partner checkAIFeature "AUTOCOMBAT", _partner checkAIFeature "PATH"];
        if (_team && { _tick mod 2 == 0 }) then {
            private _info = _partner targetKnowledge _s;
            _rows pushBack ["pairRead",_arm,_tick,_t,_partner knowsAbout _s,
                _info select 0,_info select 1,_info select 2,_partner distance2D _start,
                alive _partner,local _partner,_partner checkAIFeature "MOVE"];
        };
    };
};
private _readAlternate = {
    private _alt = _start vectorAdd [0,-16,0];
    _rows pushBack ["alternate",_arm,_tick,(_ed param [0,[0,0,0]]) distance2D _alt,_u distance2D _alt];
};
private _frameClock = _extraSnap || { _shape } || { _case in ["contactStop","suddenStop","duelTrip","duelTurn","wallChoice","suddenGroupChoice","wallCourse","turnCourse","wallTurn","suddenGroupTurn"] };
private _t0 = time;
private _tick = 0;
private _last = time;
private _gap = 0;
while { time - _t0 < _window && { !_frameClock || { _tick == 0 } } } do {
    private _t = time - _t0;
    _gap = _gap max (time - _last);
    _last = time;
    if (_t >= _tick * 0.1) then {
        isNil {
            {
                _x params ["_u", "_s", "_goal", "_name", "_burst", "_start", "_arm"];
                if (_paired && { _tick == 0 }) then { _u forceSpeed -1 };
                if (_tick == 0 && { _name find "empty" != 0 && { !(_name in ["meter","absent","absentMeter","neutral"]) } }) then {
                    if (_screened) then {
                        if (_team) then {
                            private _west = units group _u;
                            private _both = _west + [_s];
                            private _blocked = _west apply {
                                (lineIntersectsSurfaces [eyePos _s,eyePos _x,_s,_x,true,1,"VIEW","GEOM"]) isNotEqualTo []
                            };
                            private _before = _both apply { _x checkAIFeature "HEARING" };
                            { _x enableAI "HEARING" } forEach _both;
                            _rows pushBack ["unmute",_arm,_blocked,_before,_both apply { _x checkAIFeature "HEARING" }];
                        };
                        { deleteVehicle _x } forEach ((_u getVariable "BCR_screen") getVariable "BCR_veil");
                        if (_fresh) then { _s setDir (_s getDir _start) };
                    } else { _s setCaptive false };
                    private _amount = if (_notice) then { [0,1,2,4,0,0,0,0,0] select _arm } else {
                        [4,0] select ((_onCue && { _case != "farKnown" })
                            || { _setting } || { _signal && { _name != "fixedHit" } }
                            || { _name in ["ambush","observeOnlyHit","skipRevealHit"] })
                    };
                    if (_amount > 0) then { _u reveal [_s,_amount] };
                    if (_notice || { _onCue } || { _perception } || { _setting } || { _signal }) then {
                        _rows pushBack ["notice",_arm,_amount,_u knowsAbout _s];
                    };
                };
                if (_duel && { _tick == 0 }) then {
                    // Opponent stays at its start. Both AIs choose how and when to respond.
                    if (_case in ["duelDamage","freshEarlyRisk"]) then { _s allowDamage true; _u allowDamage true };
                    _s setUnitPos "AUTO";
                    { _s enableAI _x } forEach ["MOVE","TARGET","AUTOTARGET","AUTOCOMBAT","FIREWEAPON"];
                    (group _s) setCombatMode "YELLOW";
                    if (!_fresh || { _early }) then { _s reveal [_u,4] };
                    if (_early) then { _rows pushBack ["advantage",_arm,_s knowsAbout _u] };
                    _rows pushBack ["contact",_arm,_u distance2D _s,isDamageAllowed _u,isDamageAllowed _s,
                        _s checkAIFeature "PATH",_s checkAIFeature "TARGET",_s checkAIFeature "FIREWEAPON"];
                };
                if (!_native) then { [_u] call BCR_release };
                if (_review) then { [_u] call BCR_review };
                if (_case == "rescue") then { _x call _stalled };
                if (_case == "stalled") then {
                    _x call _stalled;
                    if (_tick == 40) then { _rows pushBack ["watch",_arm,[_u] call _watch] };
                };
                if (_case == "ready" && { _tick == 80 }) then {
                    deleteVehicle (_u getVariable "BCR_screen");
                    if (_name == "careless") then { _u setCombatBehaviour "COMBAT"; _u enableAI "AUTOCOMBAT" };
                    _u enableAI "TARGET";
                    _u enableAI "AUTOTARGET";
                    _u doTarget _s;
                    _rows pushBack ["open", _arm, _t, _u knowsAbout _s, behaviour _u, _u distance2D _goal];
                };
                call _readContact;
                if ((_answer || { _case == "resume" }) && { _tick == 80 }) then {
                    if (_answer) then {
                        private _other = (_u getVariable "BCR_screen") getVariable ["BCR_otherWall",objNull];
                        if (!isNull _other) then { deleteVehicle _other };
                    };
                    // No target assignment, stance or AI feature changes by the observer.
                    deleteVehicle (_u getVariable "BCR_screen");
                    _rows pushBack ["open", _arm, _t, _u knowsAbout _s, behaviour _u, _u distance2D _goal];
                };
                if (_case == "guards") then { _x call _guard };
                if (_case == "override") then {
                    if (_name == "lightLockHit" && { _tick == 0 }) then { _u disableAI "AUTOCOMBAT" };
                    if (_name == "lightGroupHit" && { _tick == 30 }) then {
                        (group _u) setBehaviour "SAFE";
                        _rows pushBack ["groupOrder", _arm, _t, behaviour _u];
                    };
                };
                if (_case == "injury" && { _tick == 0 }) then {
                    private _level = [0.1,0.4,0.55] select floor (_arm/3);
                    _u setDamage _level;
                    _rows pushBack ["injury",_arm,_level,damage _u,alive _u];
                };
                if ((_name in ["absent","absentMeter"] && { _tick == 0 }) ||
                    { _name == "gone" && { _tick == 10 * _burst } } || { _name == "withdraw" && { _tick == 20 } }) then {
                    _u setVariable ["BCR_eye", eyePos _s];
                    _u setVariable ["BCR_fired", +(_s getVariable "BCR_rounds")];
                    _rows pushBack ["withdraw", _arm, _t, alive _s, local _s, _u knowsAbout _s];
                    deleteVehicle _s;
                };
                if (_onCue) then {
                    private _clock = _u getVariable ["BCR_timing",[]];
                    if (_clock isNotEqualTo [] && { time - (_clock select 0) >= 1 }) then {
                        [_u,"limit"] call BCR_finish;
                    };
                } else {
                    if (_tick == _issueTick) then { _x call _order };
                };
                if ((_t < 8 && { _case == "releaseUp" || { _name in ["repeatUp","repeatLow"] } })
                    || { _native && { _case == "gaps" } && { _tick < 110 } }) then {
                    _u setUnitPosWeak (["Up","Middle"] select (_name == "repeatLow"));
                };
                if (_native && { _tick > _issueTick }) then {
                    if (_boundary) then { _x call BCR_follow } else { _x call _after };
                };
                if (_case == "hold" && { _tick < 80 && { _name in ["repeatBlue","freeBlue"] } }) then {
                    _rows pushBack ["modeBefore",_arm,_tick,unitCombatMode _u];
                    _u setUnitCombatMode "BLUE";
                };
                if (_t < 8 && { _name in ["meter", "raised", "absentMeter"] }) then { _u setSuppression 1 };
                if (_name == "reset" && { _tick < 80 }) then { _u setSuppression 0 };
                if (_case == "suddenMeter" && { _tick < 110 }) then {
                    if (_name == "clearMeterHit") then { _u setSuppression 0 };
                    if (_name == "fullFocusHit") then { _u setSuppression 1 };
                };
                if (_name == "neutral" && { _tick in [0,20,50,79,85] }) then {
                    _rows pushBack ["neutral",_arm,_tick,captive _s,str side _s,_u knowsAbout _s];
                };
                if (_notice && { _arm >= 4 && { _tick == _issueTick + ([0,1,5,10,20] select (_arm-4)) } }) then {
                    _rows pushBack ["later",_arm,_tick,_u knowsAbout _s];
                    _u reveal [_s,4];
                };
                call _readStream;
                if (_machine) then { _rows pushBack ["formation",_arm,_tick,formationTask _u] };
                private _ed = expectedDestination _u;
                if (_case in ["race","snapRace"]) then { call _readAlternate };
                call _snapshot;
                if (_console && { _tick == (_u getVariable ["BCR_mark",-1]) }) then { _x call _poke };
            } forEach _lanes;
            if (_case in ["release","releaseUp","isolate"]) then { _actors = _actors select { !isNull _x } };
            _actors call BCB_sampleTrialTargets;
            if (_frameClock) then {
                // Concurrent route checks can starve the scheduled sampler. After tick zero
                // these panels have only an optional stream, observations and no timed commands.
                BCR_readout = [_t0,_window,_lanes,_actors,_rows,_snapshot,1,_t0,0,
                    _team,_readContact,_readStream,_extraSnap,_sudden,_case,_interrupt,_readAlternate];
                BCR_reader = addMissionEventHandler ["EachFrame", {
                    BCR_readout params ["_t0","_window","_lanes","_actors","_rows","_snapshot","_tick","_last","_gap",
                        "_team","_readContact","_readStream","_extraSnap","_sudden","_case","_interrupt","_readAlternate"];
                    private _t = time - _t0;
                    if (_t >= _window) exitWith {};
                    BCR_readout set [7,time];
                    BCR_readout set [8,_gap max (time - _last)];
                    if (_t < _tick * 0.1) exitWith {};
                    private _native = false;
                    private _paired = _team;
                    private _screened = _team || { _sudden };
                    private _setting = _screened;
                    private _notice = false;
                    private _signal = false;
                    private _answer = false;
                    // In the timing comparison the observer can start after autonomous dispatch at tick zero.
                    private _gapTest = (_extraSnap && { _case != "duelSnap" }) || { _case in ["contactStop","suddenStop"] };
                    private _deadline = false;
                    private _console = false;
                    {
                        _x params ["_u","_s","_goal","_name","_burst","_start","_arm"];
                        if (_screened) then { call _readContact };
                        if (_burst > 0) then { call _readStream };
                        private _ed = expectedDestination _u;
                        if (_case == "snapRace") then { call _readAlternate };
                        call _snapshot;
                    } forEach _lanes;
                    _actors call BCB_sampleTrialTargets;
                    BCR_readout set [6,_tick + 1];
                }];
            };
        };
        _tick = _tick + 1;
    };
    sleep 0.001;
};

if (_frameClock) then {
    waitUntil { time - _t0 >= _window };
    removeMissionEventHandler ["EachFrame",BCR_reader];
    _tick = BCR_readout select 6;
    _gap = BCR_readout select 8;
    _rows pushBack ["frameClock",_tick,_gap,(BCR_readout select 7) - _t0];
    BCR_readout = nil;
    BCR_reader = nil;
};
if (_sweep) then {
    removeMissionEventHandler ["EachFrame",BCR_sweepId];
    _rows append BCR_sweeps;
    {
        _rows pushBack (["steps",_x select 2] + (_x select [6,4]) + [(_x select 10)-_t0,_x select 11]);
    } forEach BCR_tracks;
};
["clock", _t0, time - _t0, _tick, _gap, _sign] call BCR_log;
// Snapshot the end counts and event arrays in one frame before any RPT writes.
isNil {
    {
        _x params ["_u", "_s", "_goal", "_name", "_burst", "_start", "_arm"];
        private _gone = _name in ["gone","withdraw","absent","absentMeter"];
        if (_duel) then {
            _rows pushBack ["outcome", _arm, alive _u, alive _s,
                (_u getVariable ["BCR_kill",-1]) - _t0, (_s getVariable ["BCR_kill",-1]) - _t0,
                damage _u, damage _s];
        };
        private _ok = { local _this && { alive _this || { _case in ["duelDamage","freshEarlyRisk"] } } };
        [(_u call _ok) && { if (_gone) then { isNull _s } else { _s call _ok } }, "life and locality"] call BCT_assertTrue;
        if (!_native) then { [_u, true] call BCR_release };
        if (_case in ["race","snapRace"]) then { [_u] call BCR_finishListening };
        private _rounds = if (_gone) then { _u getVariable "BCR_fired" } else { _s getVariable "BCR_rounds" };
        _rows pushBack ["end", _arm, count _rounds, (_rounds param [0,-1]) - _t0, (_rounds param [(count _rounds - 1) max 0,-1]) - _t0,
            count (_u getVariable "BCR_rounds"), count (_u getVariable "BCR_pass"), count (_u getVariable "BCR_impact")];
        {
            _x params ["_who", "_what"];
            { _rows pushBack ["event", _arm, _what, _x] } forEach (_who getVariable [_what, []]);
        } forEach [[_u,"BCR_path"], [_u,"BCR_pass"], [_u,"BCR_impact"], [_u,"BCR_rounds"], [_u,"bcombat_owner_log"], [_u,"BCR_checks"], [_u,"BCR_route"], [_u,"BCR_response"]];
        { _rows pushBack ["event", _arm, "source", _x] } forEach _rounds;
    } forEach _lanes;
};
if (_case == "trace") then {
    [_trace isEqualType scriptNull && { scriptDone _trace }, "debug session finished"] call BCT_assertTrue;
};
[(values BCB_foreignEvents findIf { _x > 0 }) == -1, "no cross-trial interactions"] call BCT_assertTrue;
if (!_native) then {
    if (_machine || { _case == "walk" }) then { bcombat_allow_direct_hop = true };
    if (_case == "edge") then {
        removeMissionEventHandler ["EachFrame",BCR_frameCheck];
        [BCR_due isEqualTo [],"frame controls finished"] call BCT_assertTrue;
    };
    [_case] call BCB_endIsolationCheck;
    bcombat_fnc_hop_probe = BCR_originalHop;
    bcombat_fnc_cover_travel = BCR_originalTravel;
    if (_endSlots) then { bcombat_fnc_cover_eval_outdoor = BCR_originalOutdoor };
    if (_ranked || { _case in ["wallChoice","wallCourse","suddenGroupChoice"] }) then { bcombat_fnc_cover_evaluate = BCR_evaluate };
    if (_case in ["suddenFixed","suddenGate","suddenMeter"]) then { bcombat_fnc_cover_dispatch = BCR_dispatch };
    if (_perception || { _signal }) then { bcombat_fnc_reveal = BCR_originalReveal };
    if (_origins) then {
        bcombat_fnc_hearing_leader = BCR_hearing;
        bcombat_fnc_bullet_incoming = BCR_incoming;
        bcombat_fnc_process_danger_queue = BCR_danger;
        if (_case == "freshEarlyRadar") then { bcombat_allow_cqb_radar = true };
    };
    if (_setting) then { bcombat_allow_reveal = true };
    if (_duel || { _console } || { _deadline } || { _screened } || { _extraSnap }) then { bcombat_owner_log_size = 10 };
    if (_extraSnap || { _deadline } || { _case in ["length","events","resume"] }) then {
        (bcombat_task_registry get "bcombat_fnc_task_move_to_cover") set [0, bcombat_fnc_task_move_to_cover];
    };
    if (_case in ["pressure","upright","suddenMeter"]) then {
        bcombat_fnc_save_ai_state = BCR_originalSave;
        bcombat_fnc_suppression_accumulate = BCR_originalAccumulate;
        bcombat_fnc_stance_set = BCR_originalStance;
        bcombat_allow_direct_hop = true;
    };
};
[_all select { !isNull _x }] call BCT_cleanup;
{ _x call BCR_log } forEach _rows;
true
