// [condition, burst seconds, distance to goal, route barrier, lateral aim offset]
// Each panel has nine lanes. Rotate roles across sites and mirror travel between missions.
private _nine = { _this apply { [_x, 8, 14] } };
switch (_case) do {
    case "bearing";
    case "range": {
        ["hit","lightHit","longHit","hit","lightHit","longHit","hit","lightHit","longHit"] call _nine
    };
    case "machine";
    case "machineBend": {
        ["hit","cloneHit","exitHit","excludeHit","excludeExitHit","noProvideHit","noHideHit",
            "noActionsHit","memberHit"] apply { [_x,8,14,_case == "machineBend"] }
    };
    case "shortOrder";
    case "farKnown";
    case "farOrder": {
        ["stock","clone","exit","exclude","excludeExit","noActions","noFormation","aware","inPath"]
            apply { [_x,9,[5,14] select (_case != "shortOrder")] }
    };
    case "machineCueBend";
    case "machineCue": {
        ["hit","cloneHit","noFormationHit","noDangerHit","neitherHit","exitDangerHit",
            "fsmHit","lightNoDangerHit","lightHit"] apply { [_x,8,14,_case == "machineCueBend"] }
    };
    case "injury": {
        ["naturalHit","lightHit","stretchHit","naturalHit","lightHit","stretchHit","naturalHit","lightHit","stretchHit"]
            call _nine
    };
    case "noticeBend";
    case "lateNotice";
    case "notice": {
        ["none","one","two","known","after","tick","half","second","later"]
            apply { [_x,8,14,_case == "noticeBend"] }
    };
    case "freshEarlyOn";
    case "freshEarlyOff";
    case "freshOn";
    case "freshOff": {
        [0,1,2,3,4,5,6,7,8] apply { [["natural","lightPass","lightEventHit"] select (_x mod 3),0,14,true] }
    };
    case "suddenOrigin";
    case "freshEarlyOrigin";
    case "freshEarlyRadar": {
        ["allHit","skipPassHit","skipSoundHit","skipQueueHit","passOnlyHit","soundOnlyHit",
            "queueOnlyHit","focusHit","lightInfoHit"] apply { [_x,[0,11] select _writes,14,true,0] }
    };
    case "poke";
    case "pokeAware": {
        ["hit","meterHit","eastHit","unlimitHit","engageHit","repeatHit","westHit","shiftHit","cornerHit"]
            apply { [_x,11,14,true,0] }
    };
    case "suddenMeter": {
        ["allHit","focusHit","zeroHit","zeroFocusHit","onceHit","lowHit","targetHit","clearMeterHit","fullFocusHit"]
            apply { [_x,11,14,true,0] }
    };
    case "suddenGate": {
        ["allHit","tickHit","waitHit","secondHit","orderHit","pathHit","recognisedHit","sightHit","focusHit"]
            apply { [_x,11,14,true,0] }
    };
    case "freshEarlyRisk": {
        [0,1,2,3,4,5,6,7,8] apply { [["allHit","focusHit","secondHit"] select (_x mod 3),0,14,true] }
    };
    case "freshEarlySense": {
        [0,1,2,3,4,5,6,7,8] apply { [["allHit","sightHit","secondHit"] select (_x mod 3),0,14,true] }
    };
    case "suddenFixed";
    case "suddenSignal";
    case "freshEarlySignal";
    case "freshSignal";
    case "signal";
    case "signalLive": {
        ["allHit","boostHit","focusHit","muteHit","newInfoHit","travelHit","waitHit","fixedHit","lightInfoHit"]
            apply { [_x,if (_writes) then { 11 } else { [8,0] select (_case != "signal") },14,true,[1.5,0] select _writes] }
    };
    case "answerOn";
    case "answerOff": {
        [0,1,2,3,4,5,6,7,8] apply {
            [["natural","natural","lightPass"] select (_x mod 3),0,[7,14] select (_x mod 3 != 0),_x mod 3 != 0]
        }
    };
    case "revealOn";
    case "revealOff": {
        [0,1,2,3,4,5,6,7,8] apply { ["natural",0,[14,7] select (_x >= 6),_x >= 3 && { _x < 6 }] }
    };
    case "attention";
    case "attentionLive": {
        [0,1,2,3,4,5,6,7,8] apply {
            private _live = _case == "attentionLive";
            [["knownHit","observeOnlyHit","skipRevealHit"] select (_x mod 3),[8,0] select _live,
                [14,[18,7] select _live] select (_x >= 6),_x >= 3 && { _x < 6 }]
        }
    };
    case "isolate": {
        [
            ["absent",0,14], ["absentMeter",0,14], ["ambush",0,14],
            ["quiet",0,14], ["raised",0,14], ["noSupp",8,14],
            ["reset",8,14], ["neutral",8,14], ["base",8,14]
        ]
    };
    case "boundary";
    case "boundaryBend": {
        ["base","sham","beforeOrder","sameFrame","frame","inPath","nextTick","onPath","afterOrder"]
            apply { [_x, 8, 14, _case == "boundaryBend"] }
    };
    case "hold": {
        ["base","blue","repeatBlue","groupBlue","free","freeBlue","freeGroup","noFire","freeNoFire"] call _nine
    };
    case "wallCourse";
    case "suddenGroupChoice";
    case "wallChoice": {
        [0,1,2,3,4,5,6,7,8] apply { [["natural","farBend","nextBend"] select (_x mod 3),11,14,true,0] }
    };
    case "wallTrip";
    case "duelTrip": {
        [0,1,2,3,4,5,6,7,8] apply {
            [["natural","bendHit","farBend"] select (_x mod 3),[0,11] select (_case == "wallTrip"),14,true,0]
        }
    };
    case "concreteSpread";
    case "stoneSpread": {
        [0,1,2,3,4,5,6,7,8] apply { [["natural","clearTurn","clearTurn"] select (_x mod 3),11,14,true,0] }
    };
    case "concreteDepth";
    case "stoneDepth";
    case "concreteTiming";
    case "stoneTiming": {
        [0,1,2,3,4,5,6,7,8] apply { ["clearTurn",11,14,true,0] }
    };
    case "suddenGroupTurn";
    case "concreteAngle";
    case "stoneAngle";
    case "turnCourse";
    case "wallTurn";
    case "duelTurn": {
        [0,1,2,3,4,5,6,7,8] apply {
            [["natural","endTurn","clearTurn"] select (_x mod 3),[11,0] select (_case == "duelTurn"),14,true,0]
        }
    };
    case "wallRay";
    case "duelRay": {
        [0,1,2,3,4,5,6,7,8] apply {
            [["natural","ray","step"] select (_x mod 3),[0,11] select (_case == "wallRay"),14,true,0]
        }
    };
    case "wallSpan";
    case "duelSpan": {
        [0,1,2,3,4,5,6,7,8] apply {
            [["natural","margin","span"] select (_x mod 3),[0,11] select (_case == "wallSpan"),14,true,0]
        }
    };
    case "wallMargin";
    case "duelMargin": {
        [0,1,2,3,4,5,6,7,8] apply {
            [["natural","rank","margin"] select (_x mod 3),[0,11] select (_case == "wallMargin"),14,true,0]
        }
    };
    case "wallRank";
    case "duelRank": {
        [0,1,2,3,4,5,6,7,8] apply {
            [["natural","ends","rank"] select (_x mod 3),[0,11] select (_case == "wallRank"),14,true,0]
        }
    };
    case "wallEnds";
    case "duelEnds": {
        [0,1,2,3,4,5,6,7,8] apply {
            [["natural","prefer","ends"] select (_x mod 3),[0,11] select (_case == "wallEnds"),14,true,0]
        }
    };
    case "wallQuiet": {
        ["empty","emptyAware","emptyCare","empty","emptyAware","emptyCare","empty","emptyAware","emptyDirect"]
            apply { [_x,0,14,true] }
    };
    case "walls";
    case "close": {
        [0,1,2,3,4,5,6,7,8] apply { [["natural","lightPass","lightEventHit"] select (_x mod 3),11,14,true,0] }
    };
    case "wallModes";
    case "modes": {
        ["hit","lightShamHit","lightStealthHit","lightAwareHit","lightSafeHit","lightEventHit",
            "lightHit","awareHit","coolHit"] apply { [_x,8,14,true] }
    };
    case "duelSnap": {
        [0,1,2,3,4,5,6,7,8] apply { ["natural",0,14,true,0] }
    };
    case "snapHold";
    case "suddenSnapOff";
    case "suddenHoldOff";
    case "suddenHold";
    case "snapRace";
    case "snapTask";
    case "suddenSnap";
    case "finishContact";
    case "finishTask";
    case "suddenOn";
    case "suddenOff";
    case "suddenGroupOn";
    case "suddenGroupOff";
    case "contactBreak";
    case "suddenStop";
    case "contactStop";
    case "taskBreak": {
        [0,1,2,3,4,5,6,7,8] apply { [["natural","hit"] select (_case in ["taskBreak","finishTask","snapTask","snapHold","snapRace"]),11,14,true,0] }
    };
    case "gaps": {
        [5,8,11,8,11,5,11,5,8] apply { ["hit",_x,14,true] }
    };
    case "stalled": {
        [
            ["hit",8,14,true], ["againHit",8,14,true], ["lateCareHit",8,14,true],
            ["renewHit",8,14,true], ["lateLowHit",8,14,true], ["lightHit",8,14,true],
            ["hit",8,14], ["renewHit",8,14], ["lightHit",8,14]
        ]
    };
    case "upright": {
        ["hit","zeroHit","onceHit","lowHit","targetHit","bothHit","autoHit","lightHit","careHit"]
            apply { [_x,8,14,true] }
    };
    case "lightRoles": {
        [0,1,2,3,4,5,6,7,8]
            apply { [["lightHit","hit"] select (_x mod 3 == 0),8,14,_x mod 3 != 1] }
    };
    case "trace": { [0,1,2,3,4,5,6,7,8] apply { ["hit",8,14,true] } };
    case "routeFirst";
    case "routeLive": {
        [0,1,2,3,4,5,6,7,8] apply {
            private _live = _case == "routeLive";
            [["observeHit","sameHit","adjustHit"] select (_x mod 3),[8,0] select _live,
                [14,18] select (!_live && { _x >= 6 }),_live || { _x >= 3 && { _x < 6 } }]
        }
    };
    case "race": {
        ["onPathOnlyHit","onPathNowHit","onPathListenHit",
         "beforeOnlyHit","beforeNowHit","beforeListenHit",
         "normalOnlyHit","normalNowHit","normalListenHit"] call _nine
    };
    case "routeGuard": {
        ["adjustHit","stopHit","replaceHit","pathOffHit","lockedHit","newModeHit","speedHit","damageHit","quietHit"]
            apply { [_x,[8,0] select (_x == "quietHit"),14] }
    };
    case "rescue": {
        ["natural","again","lateCare","renew","natural","again","lateCare","renew","lightPass"]
            apply { [_x,0,14,true] }
    };
    case "duel";
    case "duelDamage": {
        [0,1,2,3,4,5,6,7,8] apply {
            private _label = if (_case == "duelDamage") then { "natural" } else {
                ["natural","lightPass","stretch"] select (_x mod 3)
            };
            [_label,0,[14,7] select (_x >= 6),_x >= 3 && { _x < 6 }]
        }
    };
    case "walk";
    case "edge": {
        private _names = if (_case == "walk") then { ["hit","lightHit","lightEventHit"] } else {
            ["lightHit","lightFrameHit","lightEventHit"]
        };
        [0,1,2,3,4,5,6,7,8] apply {
            [_names select (_x mod 3),
                8, [14,18] select (_x >= 6), _x >= 3 && { _x < 6 }]
        }
    };
    case "light": {
        [
            ["hit",8,14], ["careHit",8,14], ["lightHit",8,14],
            ["hit",8,14,true], ["careHit",8,14,true], ["lightHit",8,14,true],
            ["hit",8,18], ["careHit",8,18], ["lightHit",8,18]
        ]
    };
    case "resume";
    case "events": {
        ["naturalHit","careHit","lightHit","stretchHit","launchHit","natural","carePass","lightPass","stretch"]
            call _nine
    };
    case "override": {
        ["hit","lightHit","lightLockHit","lightChangeHit","lightStopHit","lightMoveHit",
            "lightPathHit","lightGroupHit","careHit"] call _nine
    };
    case "roles";
    case "rolesBend": {
        ["hit","careHit","longHit","hit","careHit","longHit","hit","careHit","longHit"]
            apply { [_x,8,14,_case == "rolesBend"] }
    };
    case "induced": {
        ["unchanged","leaveShort","againShort","original","east","awareRetry","careRetry","careUnit","careGroup"]
            apply { [_x, 8, 10] }
    };
    case "stimulus": {
        [
            ["empty", 0, 14], ["meter", 0, 14], ["quiet", 0, 14],
            ["raised", 0, 14], ["wide", 8, 14, false, 14], ["short", 2, 14],
            ["medium", 5, 14], ["long", 8, 14], ["extended", 11, 14]
        ]
    };
    case "free": {
        ["base", "free", "aware", "noFSM", "noSupp", "noAuto", "crouch", "look", "noCap"] call _nine
    };
    case "orders": {
        ["base", "blue", "noFire", "noPlan", "noPlanFormation", "direct", "planned", "formation", "moveTo"] call _nine
    };
    case "window";
    case "delay";
    case "bend": {
        ["base", "noFSM", "fsmPath", "fsmMotion", "aware", "awarePath", "awareMotion", "awareBoth", "stealth"]
            apply { [_x, 8, 14, _case == "bend"] }
    };
    case "recover": {
        ["base", "lateFSM", "lateAware", "retry", "retryFSM", "retryAware", "lateBoth", "retryBoth", "lateCrouch"] call _nine
    };
    case "task": {
        [
            ["hit", 8, 14], ["pass", 8, 14], ["hit", 8, 7], ["pass", 8, 7],
            ["hit", 8, 14, true], ["pass", 8, 14, true],
            ["hit", 0, 14], ["pass", 0, 14], ["natural", 8, 14]
        ]
    };
    case "sequence";
    case "sequenceBend": {
        ["base", "only", "same", "first", "quarter", "one", "two", "three", "loose"]
            apply { [_x, 8, 14, _case == "sequenceBend"] }
    };
    case "route";
    case "obstructed": {
        ["hit", "pass", "longHit", "longPass", "fsmHit", "fsmPass", "awareHit", "awarePass", "natural"]
            apply { [_x, 8, 14, _case == "obstructed"] }
    };
    case "real": {
        ["natural", "naturalHit", "stretch", "stretchHit", "safeFSM", "safeFSMHit", "safeAware", "safeAwareHit", "ambush"]
            apply { [_x, 8, 14] }
    };
    case "avoid";
    case "avoidBend";
    case "avoidLate": {
        ["base", "awarePath", "safePath", "carePath", "careless", "awareNoSupp", "awareNoCover", "awareTarget", "awareSingle"]
            apply { [_x, 8, 14, _case != "avoid"] }
    };
    case "switch";
    case "switchBend": {
        ["hit", "pass", "briefHit", "briefPass", "careHit", "carePass", "coolHit", "coolPass", "natural"]
            apply { [_x, 8, 14, _case == "switchBend"] }
    };
    case "terrain": {
        [
            ["empty",0,14,true], ["quiet",0,14,true], ["long",8,14,true],
            ["aware",0,14,true], ["aware",8,14,true], ["awarePath",8,14,true],
            ["noFSM",0,14,true], ["noFSM",8,14,true], ["fsmPath",8,14,true]
        ]
    };
    case "ready";
    case "timing";
    case "pulseLate": {
        ["base", "awarePath", "carePath", "careless", "instant", "tenth", "single", "careNoLock", "careMove"]
            apply { [_x, 8, 14, _case != "ready"] }
    };
    case "posture": {
        [
            ["base",8,14], ["onceUp",8,14], ["repeatUp",8,14], ["repeatLow",8,14],
            ["freeUp",8,14], ["repeatUp",0,14], ["repeatUp",8,14,true],
            ["base",8,14,true], ["repeatLow",8,14,true]
        ]
    };
    case "releaseUp";
    case "release": {
        [
            ["short", 2, 14], ["gone", 2, 14], ["medium", 5, 14],
            ["gone", 5, 14], ["long", 8, 14], ["gone", 8, 14],
            ["extended", 11, 14], ["quiet", 0, 14], ["withdraw", 0, 14]
        ] apply { _x + [_case == "releaseUp"] }
    };
    case "navigate": {
        [
            ["emptyAware",0,14,true], ["aware",0,14,true], ["aware",8,14,true],
            ["emptyCare",0,14,true], ["careless",0,14,true], ["careless",8,14,true],
            ["emptyFSM",0,14,true], ["noFSM",0,14,true], ["noFSM",8,14,true]
        ]
    };
    case "length": {
        [
            ["naturalHit",8,14], ["launchHit",8,14], ["stretchHit",8,14],
            ["hit",8,18], ["launchHit",8,18], ["pass",8,18],
            ["hit",8,12], ["hit",8,13], ["longHit",8,13]
        ]
    };
    case "corners": {
        [
            ["hit",8,14,true], ["longHit",8,14,true], ["longHit",8,13,true],
            ["pass",8,14,true], ["hit",8,13,true], ["bendHit",8,13,true],
            ["hit",8,14], ["longHit",8,14], ["wideHit",8,14,true]
        ]
    };
    case "pressure": {
        [
            ["hit",8,14], ["zeroHit",8,14], ["onceHit",8,14],
            ["lowHit",8,14], ["targetHit",8,14], ["bothHit",8,14],
            ["hit",8,7], ["zeroHit",8,7], ["lowHit",8,7]
        ]
    };
    case "guards": {
        ["longHit", "haltHit", "newHit", "capHit", "hurtHit", "lateHurtHit", "lateBlockHit", "lockHit", "longPass"]
            call _nine
    };
    default { [] };
}
