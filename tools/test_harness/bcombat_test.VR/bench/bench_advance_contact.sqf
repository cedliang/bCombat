// A/B benchmark: two squads advancing through contact toward a MOVE waypoint 190 m away.
// Per trial two six-man west squads (one YELLOW, one RED, WEDGE, AWARE at the start) walk north across four belts of
// mixed low and tall cover toward MOVE waypoints just short of a six-man east squad that holds behind low cover at
// 196-206 m without a waypoint. One sighting each way starts contact in every trial at the same moment. Both sides run
// bCombat. Every 0.5 s the bench samples each west soldier. The fixture is bench\advance_contact_body.sqf.
//   contact_assault    damage on, 150 s: does the attack keep going as defenders fall, and at what cost?
//   contact_sustained  no damage, 120 s: contact never ends. At 75 s both waypoints move 70 m east. Forward metrics stop
//                      at the edit; the edit metrics start there.
// Metrics per trial (attackers only, "living samples" are samples of a living soldier):
//   gain, gainLive, slowGain  mean northward gain of all twelve (a casualty counts where he fell), of the survivors, and
//                      of the slowest survivor, in metres. Sustained: measured at the edit.
//   leadGain           mean gain of the two original leaders
//   still              share of living samples below 0.3 m/s
//   standMove          share of living samples still, with a MOVE command, no bCombat task and no cover hold
//   standMoveLead      the same among samples of a current leader. standMoveLate: all attackers after 90 s
//   leadTask, leadHeld share of a current leader's samples in a bCombat cover move, and holding bCombat's movement claim
//   stop4              share of living samples whose stationary clock has reached 4 s. stops10: episodes of at least
//                      10 s per original soldier
//   moving, four       mean number moving at 0.8 m/s or more, and share of samples with four or more advancing north
//                      at 0.5 m/s or more
//   exposed            share of living samples visible (FIRE LOD, BCB_isExposed) to a living defender
//   screened           share of opposed samples unexposed for 3 s or more (BCB_sampleAdvance)
//   held               share of living samples holding bCombat's movement claim
//   covers, bounds     cover moves requested per original soldier, and those with the trigger "advance"
//   coverFwd, coverSide, coverBack  of the cover moves requested before any edit while the group had a live MOVE
//                      waypoint, the shares whose destination lay within 45 degrees of the direction to the waypoint,
//                      between 45 and 135 degrees, and beyond 135 degrees, seen from where the soldier stood at the
//                      sample before the request
//   coverGain, coverLen  the mean metres those moves gained toward the waypoint along that direction, and their mean
//                      length
//   wShots, eShots     rounds fired per soldier on each side
//   wAlive, eAlive     soldiers alive at the end (assault)
//   eastGain, leadPlan, leadEast  after the edit (sustained): mean eastward gain, share of leader samples from 10 s
//                      after the edit planning within 25 m of the new waypoint, and the leaders' eastward gain
// [id, window (s), trials, damage, edit time (s) or -1]
private _scenarios = [
	["contact_assault", 150, 2, true, -1],
	["contact_sustained", 120, 2, false, 75]
];
private _trace = false;
call compile preprocessFileLineNumbers "bench\advance_contact_body.sqf";
