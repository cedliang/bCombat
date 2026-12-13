// Short paired walk. Keep the observer fixed through the verified fork.
call compile preprocessFileLineNumbers "tests\evidence_helpers.sqf";
call compile preprocessFileLineNumbers "bench\helpers.sqf";
call compile preprocessFileLineNumbers "bench\search.sqf";
call BCB_startSearch;
call BCB_beginIsolationCheck;
private _sweep = BCT_evidenceSaved select 0;
private _name = "walk";
private _assign = true;
private _window = 23;
private _cadence = 3;
private _trials = 2;
private _emit = BCB_emit;
BCB_emit = {
	params ["_name","_i","_pairs"];
	private _row = createHashMapFromArray _pairs;
	[_row get "seen",1,"personal sight before loss"] call BCT_assertEqual;
	[_row get "fork",1,"physical fork behind wall"] call BCT_assertEqual;
	[_row get "capture",1,"assignment sampled while movement locked"] call BCT_assertEqual;
	[_row get "issues",1,"one issue after sight loss"] call BCT_assertEqual;
	[_row getOrDefault ["fromSample",-1],0,"issued fixed observation despite drift"] call BCT_assertEqual;
	[_row get "shots",0,"quiet scene"] call BCT_assertEqual;
	diag_log text format ["walk %1 %2",_i,_row];
};
call compile preprocessFileLineNumbers "bench\corner.sqf";
BCB_emit = _emit;
[_name] call BCB_endIsolationCheck;
call BCB_stopSearch;
call BCT_endEvidence;
