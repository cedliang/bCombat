// Disposable server mission only. Work from str of the *loaded* code. Only direct calls
// with literal argument arrays are understood. A new clock or call shape blocks the mission.
BCClock_error = "";
BCClock_reject = {
    params ["_name", "_reason"];
    BCClock_error = _name + " " + _reason;
    diag_log text ("[BC_CLOCK] refused " + BCClock_error);
};

// Find the top-level arguments of [...] call CBA_fnc_... ending at _position.
// Skip quoted text and nested arrays, code and parentheses, including nested callbacks.
BCClock_arguments = {
    params ["_body", "_position"];
    private _tokens = (_body select [0, _position]) regexFind ["""(?:""""|[^""])*""|'(?:''|[^'])*'|[\[\](){},]|\bcall\b|\S"];
    reverse _tokens;
    if (count _tokens < 3 || { ((_tokens select 0) select 0) select 0 != "call" }
        || { ((_tokens select 1) select 0) select 0 != "]" }) exitWith { [] };
    private _depth = 0;
    private _bounds = [];
    {
        (_x select 0) params ["_token", "_index"];
        if (_token in ["]", ")", "}"]) then { _depth = _depth + 1 };
        if (_depth == 1 && { _token == "," || { _forEachIndex == 1 } }) then { _bounds pushBack _index };
        if (_token in ["[", "(", "{"]) then { _depth = _depth - 1 };
        if (_depth == 0 && { _forEachIndex > 1 }) exitWith { _bounds pushBack _index };
    } forEach _tokens;
    reverse _bounds;
    _bounds
};

BCClock_rewrite = {
    params ["_name", "_original"];
    private _body = toLowerANSI _original;
    private _clocks = "\b(?:diag_\w+|cba_\w+|uisleep|servertime|systemtime(?:utc)?|acctime|clientfps|servertimeestimated)\b";
    private _sites = _body regexFind [_clocks];
    private _counts = [0,0,0,0];
    private _text = _original;
    if (_sites isEqualTo []) exitWith { [_text, _counts] };
    private _strings = _body regexFind ["""(?:""""|[^""])*""|'(?:''|[^'])*'"];
    // Work backwards so that offsets in the unmodified string remain valid.
    reverse _sites;
    {
        (_x select 0) params ["_token", "_position"];
        if (_token in ["diag_frameno", "diag_log", "cba_fnc_execnextframe", "cba_fnc_removeperframehandler",
            "cba_fnc_addclasseventhandler", "cba_fnc_addeventhandler", "cba_fnc_addplayereventhandler",
            "cba_fnc_addsetting", "cba_fnc_directcall", "cba_fnc_globalevent", "cba_fnc_targetevent"]) then { continue };
        // These three functions timestamp debug samples and report raw performance.
        if (_token == "diag_ticktime" && { _name in ["bcombat_fnc_debug_unit_sample", "bcombat_fnc_debug_balloons"] }) then { continue };
        if (_token in ["diag_ticktime","diag_fps","diag_fpsmin"] && { _name == "bcombat_fnc_fps" }) then { continue };
        if (_strings findIf {
            (_x select 0) params ["_literal", "_start"];
            _position >= _start && { _position < _start + count _literal }
        } >= 0) exitWith { [_name, "quoted clock " + _token] call BCClock_reject };
        private _kind = ["cba_fnc_waitandexecute","cba_fnc_addperframehandler","cba_fnc_waituntilandexecute","diag_deltatime"] find _token;
        if (_kind < 0) exitWith { [_name, "unknown clock or CBA function " + _token] call BCClock_reject };
        if (_kind == 3) then {
            _text = (_text select [0, _position]) + "(diag_deltaTime * BCClock_factor)" + (_text select [_position + count _token]);
        } else {
            private _bounds = [_body, _position] call BCClock_arguments;
            private _n = count _bounds - 1;
            if !(_n in ([[3], [1,2,3], [2,3,4,5]] select _kind)) exitWith {
                [_name, "unrecognised arguments for " + _token] call BCClock_reject
            };
            private _arg = [2,1,3] select _kind;
            if (_arg >= _n) then { continue }; // No period or timeout.
            private _from = (_bounds select _arg) + 1;
            private _to = _bounds select (_arg + 1);
            private _value = _text select [_from, _to - _from];
            // Earlier edits must never shift another site's offsets. A nested
            // callback in the code argument is fine, a clock in the period is not.
            if (((toLowerANSI _value) regexFind [_clocks]) isNotEqualTo []) exitWith {
                [_name, "nested clock in argument for " + _token] call BCClock_reject
            };
            if (_kind == 1 && { _value regexMatch "\s*0(?:\.0+)?\s*" }) then { continue };
            // Scale the expression once. Keep references in the other arguments intact.
            private _scaled = if (_kind == 2) then { "((" + _value + ") call BCClock_timeout)" }
                else { "((" + _value + ") / BCClock_factor)" };
            _text = (_text select [0, _from]) + _scaled + (_text select [_to]);
        };
        if (BCClock_error != "") exitWith {};
        _counts set [_kind, (_counts select _kind) + 1];
    } forEach _sites;
    [_text, _counts]
};
BCClock_timeout = { if (_this < 0) then { _this } else { _this / BCClock_factor } };

private _names = (allVariables missionNamespace) select { _x select [0,8] == "bcombat_" && { (missionNamespace getVariable _x) isEqualType {} } };
_names sort true;
private _patches = [];
{
    private _body = str (missionNamespace getVariable _x);
    ([_x, _body] call BCClock_rewrite) params ["_text", "_counts"];
    if (BCClock_error != "") exitWith {};
    if (_body isNotEqualTo _text) then {
        private _code = call compile _text;
        if (isNil "_code" || { !(_code isEqualType {}) }) exitWith {
            [_x, "could not recompile clock changes"] call BCClock_reject
        };
        _patches pushBack [_x, _code, _counts, hashValue _body];
    };
} forEach _names;
if (BCClock_error != "") exitWith {};
if (count _patches == 0) exitWith { ["bcombat", "no timing sites found"] call BCClock_reject };
{
    _x params ["_name", "_code", "_counts", "_before"];
    missionNamespace setVariable [_name, _code];
    private _after = hashValue str (missionNamespace getVariable _name);
    if (_before == _after) exitWith { [_name, "code did not change"] call BCClock_reject };
    diag_log text format ["[BC_CLOCK] rewrite %1", [_name, _counts, _before, _after]];
} forEach _patches;
diag_log text format ["[BC_CLOCK] census %1", [count _names, count _patches]];
