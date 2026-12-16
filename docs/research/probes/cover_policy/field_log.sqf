// Only after measurement. Long six-member rosters can exceed one RPT
// line. Encode those entries as contiguous, checkable character blocks.
{
	private _entry = [_name,_id,_index,_forEachIndex,_x];
	private _chars = toArray str _entry;
	if (count _chars <= 720) then {
		diag_log format ["[POLICY] %1",_entry];
	} else {
		for "_offset" from 0 to (count _chars - 1) step 160 do {
			diag_log format ["[CP_PART] %1",[count _chars,_offset,_chars select [_offset,160]]];
		};
	};
} forEach _events;
