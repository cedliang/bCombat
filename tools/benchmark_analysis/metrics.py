"""Optional display hints. Always look up the full benchmark and metric name."""

UNITS = {
    "bench_attack": {
        "moves/west": "wCovMove wCovArr wCovRepl wCovLost",
        "decisions/west": "wDecPress wDecCover",
        "m/west": "wAdvance",
        "s/west": "wLostSec wDragSec",
        "sample fraction": "wAttack wExposed wAtkExpSt wIdle wIdleHold wNoCmd wSupHigh",
        "loss fraction": "wLostShare",
        "rounds/soldier": "wShots eShots",
        "soldiers": "wAlive eAlive",
        "alertness": "wAlert",
    },
    "bench_cover_hold": {
        "trial fraction": "coverTask held releasedUnderFire rejoined endStop",
        "sample fraction": "exposedDuringFire exposedAfter",
        "count": "coverMoves holds",
        "s": "tHold tRelease tRejoin",
        "m": "endDistLeader leaderMoved",
    },
    "bench_evasive_cover": {
        "trial fraction": "coverTask protected endExposed fireTask reachedOrder",
        "sample fraction": "exposedFrac proneFrac",
        "s": "tProtected idleS maxIdleS",
        "m": "moved",
        "rounds": "shotsSubject shotsShooter",
        "ms": "meanMs",
    },
    "bench_advance": {
        "m/west": "wAdvance wAfter",
        "m": "wLeadAdv wSlotGap",
        "sample fraction": "wStill wPaused wExposed wExpStill wIdle wSlotFar wScreened",
        "rounds/soldier": "wShots eShots",
        "soldiers": "wAlive eAlive wCutStill wStillTen wTen",
        "count": "wReleases wResumed",
        "s": "wTenS",
    },
    "bench_waypoint": {
        "trial fraction": "leaderScout",
        "members": "memberScouts otherFormLeader",
        "m": "leaderEast memberEast leaderRemaining",
    },
    "bench_hop": {
        "degrees": "turn inStride peak",
        "frames": "turnFrames",
        "s": "gap delay duration",
        "m": "miss drift",
        "trial fraction": "arrived inArea native",
    },
    "bench_cover_route": {
        "trial fraction": "editInPhase held replayed resumed endStop",
        "s": "turnSeconds",
        "m": "leaderGain leastGain maxGap",
    },
    "bench_cover_launch": {
        "trial fraction": "started physical",
        "m": "eastPeak finalEast",
        "s": "delay",
    },
    "bench_teamfight": {
        "sample fraction": (
            "aSync4 aSync6 aShortMv aSustStp aLagFrac aFlwPauM aStaleM "
            "protObs supRec blindSt expIdle sightOpp locSrv"
        ),
        "soldier fraction": "aEvFire aEvCov aAlive dAlive aObjArr blind12",
        "event fraction": "covPhysM covProtL editPlan",
        "soldiers": "aConcFwd",
        "m": "aStrideM aSlowGn aFwdM aLatM editGain",
        "s": "aResS regSightS regFireS",
        "count": "aLeadPau covReq covMov covArr covHold covAband aObjEnd srchTot srchMaxF",
        "rounds/soldier": "covUseSh",
        "impacts/soldier": "covHitLk",
        "damage": "aDmg dDmg",
        "ratio": "simWall",
        "FPS": "fpsMean",
        "ms": "ftP95 ftP99 obsMs",
    },
    "bench_teamfight_altis": {
        "sample fraction": (
            "aSync4 aSync6 aShortMv aSustStp aLagFrac aFlwPauM aStaleM "
            "protObs supRec blindSt expIdle sightOpp locSrv"
        ),
        "soldier fraction": "aEvFire aEvCov aAlive dAlive aObjArr blind12",
        "event fraction": "covPhysM covProtL editPlan",
        "soldiers": "aConcFwd",
        "m": "aStrideM aSlowGn aFwdM aLatM editGain",
        "s": "aResS regSightS regFireS",
        "count": "aLeadPau covReq covMov covArr covHold covAband aObjEnd srchTot srchMaxF",
        "rounds/soldier": "covUseSh",
        "impacts/soldier": "covHitLk",
        "damage": "aDmg dDmg",
        "ratio": "simWall",
        "FPS": "fpsMean",
        "ms": "ftP95 ftP99 obsMs",
    },
    "bench_teamfight_cal": {
        "sample fraction": (
            "aSync4 aSync6 aShortMv aSustStp aLagFrac aFlwPauM aStaleM "
            "protObs supRec blindSt expIdle sightOpp locSrv"
        ),
        "soldier fraction": "aEvFire aEvCov aAlive dAlive aObjArr blind12",
        "event fraction": "covPhysM covProtL editPlan",
        "soldiers": "aConcFwd",
        "m": "aStrideM aSlowGn aFwdM aLatM editGain",
        "s": "aResS regSightS regFireS",
        "count": "aLeadPau covReq covMov covArr covHold covAband aObjEnd srchTot srchMaxF",
        "rounds/soldier": "covUseSh",
        "impacts/soldier": "covHitLk",
        "damage": "aDmg dDmg",
        "ratio": "simWall",
        "FPS": "fpsMean",
        "ms": "ftP95 ftP99 obsMs",
    },
}

# Show complementary outcomes when any of these appears in a review lead.
RELATED = {
    "bench_attack": "wCovMove wCovArr wCovLost wLostShare wAdvance",
    "bench_advance": "wAdvance wExpStill wSlotGap wReleases wResumed",
    "bench_cover_hold": "held tHold tRelease tRejoin rejoined",
    "bench_evasive_cover": "protected tProtected exposedFrac endExposed",
    "bench_hop": "arrived inArea miss",
    "bench_cover_route": "editInPhase resumed leaderGain leastGain",
    "bench_cover_launch": "started delay eastPeak finalEast physical",
    "bench_waypoint": "leaderEast memberEast leaderRemaining",
    "bench_teamfight": "aSync4 aFwdM aSlowGn aLagFrac blindSt protObs covUseSh covHitLk aAlive simWall",
    "bench_teamfight_altis": "aSync4 aFwdM aSlowGn aLagFrac blindSt protObs covUseSh covHitLk aAlive simWall",
    "bench_teamfight_cal": "aSync4 aFwdM aSlowGn blindSt protObs covUseSh aAlive simWall fpsMean ftP95 obsMs",
}

NOTES = {
    "bench_attack": (
        "Read wCovMove (requests), wCovArr (arrivals) and wCovLost (losses) per west soldier together. "
        "Arrivals do not give a success probability per request. wLostShare is the tracer’s lost / "
        "(lost + arrived) within a trial, na without those outcomes. wAdvance measures progress."
    ),
    "bench_cover_hold": (
        "tHold starts at first pass. tRelease and tRejoin use last pass as zero. Negative tRelease "
        "means release under fire. rejoined checks final leader distance, a different criterion."
    ),
    "bench_evasive_cover": (
        "Read tProtected among shielded trials with protected, exposedFrac and endExposed."
    ),
    "bench_advance": (
        "Compare wAdvance with wExpStill and wSlotGap. wResumed counts observed resumptions after "
        "wReleases, including short observation windows. Read wTenS among successes with wTen."
    ),
    "bench_waypoint": (
        "leaderEast and memberEast measure displacement of the leader and mean of the other members. "
        "leaderRemaining measures distance to the goal."
    ),
    "bench_hop": (
        "Trials vary geometry. Compare arrived with inArea on whole tasks. There miss is sampled "
        "one second after task end and duration ends at entry. These are server observations."
    ),
    "bench_cover_route": (
        "Check editInPhase before interpreting travel. resumed and replayed describe handoff "
        "commands. leaderGain and leastGain measure progress toward the edited waypoint."
    ),
    "bench_cover_launch": (
        "Use --trial to separate ordinary travel (0), whole hop (1), launch (2) and capped fallback (3). "
        "Compare logged started and conditional delay with eastPeak, finalEast and the scenario’s physical flag."
    ),
    "bench_teamfight": (
        "Read movement fluidity (aSync4, aStrideM, aFwdM, aSlowGn, aLagFrac) alongside cover participation "
        "(protObs, covUseSh, covHitLk, supRec, blindSt, expIdle), casualties (aAlive, dAlive) and sim health "
        "(simWall, fpsMean, ftP95). Each row is one fresh mission; use teamfight_analysis.py for paired mission CIs."
    ),
    "bench_teamfight_altis": (
        "Real-terrain Altis village fights. Check simWall, fpsMean and ftP95 before interpreting tactical deltas; "
        "pair _w and _e orientations via teamfight_analysis.py."
    ),
    "bench_teamfight_cal": (
        "Calibration, minimal-observer overhead control, focused controls and conditional 48v48 stress checks. "
        "Compare broken_ground_24v24_minimal_w against full-observer broken_ground_24v24_w to check observer cost."
    ),
}

# The same squads and observer on closer ground.
for _table in (UNITS, RELATED, NOTES):
    _table["bench_close_fight"] = _table["bench_teamfight"]


def unit(bench: str, metric: str) -> str:
    for label, names in UNITS.get(bench, {}).items():
        if metric in names.split():
            return label
    return ""
