// Independent readings of real and mission time. No addon or harness timers replaced.
BCR_trigger = [];
BCR_zero = [time,diag_tickTime];
[{ BCR_trigger = [time-(BCR_zero select 0),diag_tickTime-(BCR_zero select 1)] },[],2] call CBA_fnc_waitAndExecute;
private _sim = time;
private _wall = diag_tickTime;
sleep 2;
private _slept = [time-_sim,diag_tickTime-_wall];
_sim = time;
_wall = diag_tickTime;
[{false},1,0.02] call BCT_waitUntil;
private _timeout = [time-_sim,diag_tickTime-_wall];
private _seq = [];
{
    private _n = diag_frameNo;
    private _t = time;
    for "_i" from 1 to 10 do { sleep _x };
    _seq pushBack [_x,diag_frameNo-_n,time-_t];
} forEach [0.05,0.1,0.25];
diag_log format ["[PACE] timers %1",[_slept,_timeout,BCR_trigger,_seq]];
