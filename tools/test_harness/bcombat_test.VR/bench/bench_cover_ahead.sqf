// Research benchmark: the scenes of bench_advance_contact with every cover decision logged. Same fixture
// (bench\advance_contact_body.sqf), same metrics, plus [BCA] lines from bench\cover_trace.sqf: each decision of a west
// soldier with every option it scored, a shadow of the same candidate search that keeps candidates scoring at or
// below zero, the fixture's objects and every owner-log entry. docs/research/probes/cover_ahead/read.py reads them from
// the worker logs of an `ab` run. The shadow search adds load, so compare behaviour on bench_advance_contact.
//   trace_assault      as contact_assault: damage on, 150 s
//   trace_sustained    as contact_sustained: no damage, 120 s, waypoints moved 70 m east at 75 s
//   trace_dense        no damage, 120 s, no edit, with a belt about every 20 m instead of every 40 m
// [id, window (s), trials, damage, edit time (s) or -1, dense]
private _scenarios = [
	["trace_assault", 150, 2, true, -1],
	["trace_sustained", 120, 2, false, 75],
	["trace_dense", 120, 2, false, -1, true]
];
private _trace = true;
call compile preprocessFileLineNumbers "bench\advance_contact_body.sqf";
