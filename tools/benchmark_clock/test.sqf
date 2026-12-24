// Loaded only by test_benchmark_clock.py --live, after the real build's census.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
["timer"] call BCB_runScenario;
private _probe = {
    BCClock_testStart = time;
    BCClock_ticks = 0;
    BCClock_delay = -1;
    BCClock_timedOut = -1;
    [{ BCClock_delay = time - BCClock_testStart }, [1,2], 2 - 1] call CBA_fnc_waitAndExecute;
    [{ false }, {}, [], 1, { BCClock_timedOut = time - BCClock_testStart }] call CBA_fnc_waitUntilAndExecute;
    [{ BCClock_ticks = BCClock_ticks + 1 }, 0.1] call CBA_fnc_addPerFrameHandler
};
(["probe", str _probe] call BCClock_rewrite) params ["_text", "_counts"];
[_counts, [1,1,1,0], "timer sites"] call BCT_assertEqual;
private _handle = call (call compile _text);
[{ false }, 1, 0.05] call BCT_waitUntil;
[time - BCClock_testStart, 1, 0.2, "polling deadline"] call BCT_assertNear;
sleep 0.2;
[_handle] call CBA_fnc_removePerFrameHandler;
[BCClock_delay, 1, 0.15, "delayed callback"] call BCT_assertNear;
[BCClock_timedOut, 1, 0.15, "conditional timeout"] call BCT_assertNear;
[BCClock_ticks, 12, 2, "periodic callback"] call BCT_assertNear;

["refusals"] call BCB_runScenario;
// Capture the scanner's own refusal, without reporting that the tested build failed.
private _reject = BCClock_reject;
BCClock_reject = { BCClock_error = _this select 1 };
{
    ["probe", _x] call BCClock_rewrite;
    [BCClock_error != "", "expected refusal for " + _x] call BCT_assertTrue;
    BCClock_error = "";
} forEach [
    "{diag_tickTime}", "{serverTime}", "{uiSleep 1}", "{CBA_missionTime}",
    "{_args call CBA_fnc_waitAndExecute}", "{[] call CBA_fnc_unknownTimer}",
    "{[{}, diag_deltaTime] call CBA_fnc_addPerFrameHandler}", "{""diag_deltaTime""}",
    "{'[] call CBA_fnc_waitAndExecute'}"
];
BCClock_reject = _reject;
sleep 1.5;
