"""Mission-only experiments during a real hold. No change to the addon."""
from pathlib import Path
import json

HERE = Path(__file__).resolve().parent
STEPS = ("stepStops","stepBand","stepRisk","stepLocks","stepOrder")
DURATION = ("timeWall","timeDuel","timeOrder")
HEIGHT = DURATION + ("ownerWall","ownerDuel","ownerStock","ownerOrder","ownerTurn","ownerLocks","ownerBrake","ownerBase","ownerHidden")
CASES = STEPS + HEIGHT


def agenda(case):
    stamps = [(32,"gone"),(36,"order")]
    if case in STEPS:
        stamps.append((12,"adjust"))
    if case in ("stepRisk","ownerDuel","timeDuel"):
        stamps.extend([(10,"oppose"),(25,"lull")])
    if case=="stepLocks":
        stamps.append((10,"restrict"))
    if case=="stepOrder":
        stamps = [(12,"adjust"),(12.16,"order"),(16,"gone")]
    if case=="ownerOrder":
        stamps = [(10.4,"order"),(22,"gone")]
    if case in ("ownerTurn","ownerHidden"):
        stamps.extend([(6,"away"),(23,"back")])
    if case=="ownerLocks":
        stamps.append((6,"restrict"))
    if case=="ownerBrake":
        stamps.append((10,"restrict"))
    if case=="timeOrder":
        stamps = [(14,"order"),(24,"gone")]
    if case in DURATION:
        stamps.append((22,"return"))
    return sorted(stamps)


def layout(case,lane,wall,barrier):
    rows = []
    if case in DURATION:
        for site in ("lip","natural"):
            for arm in ("stock","fine","long","late","repeat"):
                if arm=="repeat" and site!="lip":
                    continue
                natural = site=="natural"
                rows.append(lane(site+"-"+arm,barrier,(0,-6.8 if natural else -1.8),pose="AUTO",
                                 mode="free" if natural else "admit",start=(0,-6.8),
                                 wall=(0,0,-.23),action=arm)+[""])
        return rows
    if case in HEIGHT:
        natural = case=="ownerStock"
        for site,z in (("low",-.29),("lip",-.23),("high",-.17)):
            arms = ("stock","continue","choose") if case=="ownerBase" else ("stock","fine","choose")
            for j,arm in enumerate(arms):
                lock = ("PATH","MOVE","ANIM")[(j+len(rows)//3)%3] if case in ("ownerLocks","ownerBrake") else ""
                row = lane(site+"-"+arm,barrier,(0,-6.8 if natural else -1.8),pose="AUTO",
                           mode="free" if natural else "admit",start=(0,-6.8),wall=(0,0,z),action=arm)
                rows.append(row+[lock])
        return rows
    locations = (("stock",2.15),("deep",1.48),("near",1.65))
    if case=="stepBand":
        locations = (("inside",1.36),("mid",1.42),("outer",1.52))
    for label,x in locations:
        for j,arm in enumerate(("stay","short","timed")):
            natural = label=="stock"
            lock = ("PATH","MOVE","ANIM")[j] if case=="stepLocks" else ""
            if lock:
                arm = "guard"+lock
            p = (x,-6.38 if natural else -1.38)
            row = lane(label+"-"+arm,wall,p,pose="AUTO",mode="free" if natural else "admit",
                       start=(2.15,-6.38),action=arm)
            rows.append(row+[lock])
    return rows


def install(files,case):
    from overlay import once
    scene = files["scene.sqf"].decode()
    # Warm the ordinary halt state only for explicitly nominated approach controls.
    scene = once(scene,"{ [group (_x select 0)] call bcombat_fnc_group_halt_state } forEach CP_lanes;",
                 '{ if ((_x select 4) select 4=="admit") then { [group (_x select 0)] call bcombat_fnc_group_halt_state } } forEach CP_lanes;')
    scene = once(scene,"[_t] call CP_changes;","[_t] call CP_changes; [_t] call CP_decisionTick;")
    scene = once(scene,"CP_live = false;\n    bcombat_fnc_owner_log", "call CP_decisionEnd;\n    CP_live = false;\n    bcombat_fnc_owner_log")
    files["scene.sqf"] = scene.encode()
    source = files["opportunities.sqf"].decode()
    source = once(source,'case "order": {','''case "restrict": {
                _u disableAI (_plan select 11);
                CP_rows pushBack ["guard",_forEachIndex,_t,[_u] call CP_features,[_u] call CP_stamp,animationState _u];
            };
            case "order": {
                if ((_plan select 11)!="") then { _u enableAI (_plan select 11) };''')
    files["opportunities.sqf"] = source.encode()
    files["lateral.sqf"] = (b"CP_agenda = "+json.dumps(agenda(case)).encode()+b";\n"+
                            (HERE/"held.sqf").read_bytes()+
                            ((HERE/"timed.sqf").read_bytes() if case in STEPS else insert_height(case)))
    tags = b'"fineReturn","ownerDuel","stepRisk"'
    if case in DURATION:
        tags += b',"timeDuel"'
    files["observer.sqf"] = files["observer.sqf"].replace(b'"fineReturn"',tags)


def insert_height(case):
    from hashlib import sha256
    from overlay import definition,once
    source = (HERE.parents[3]/"addons/main/lib/task.sqf").read_bytes()
    if sha256(source).hexdigest()!="6f8db275b9b01de1f75749b15469a87497532fb9bbc0057abccda8b4577135d0":
        raise ValueError("changed peek task")
    update = definition(source.decode(),"task_fire_update_peek")
    update = once(update,'_unit setVariable ["bcombat_peek_stance", _nextStance];',
                  """private _cpTaken = false;
    isNil { _cpTaken = [_unit,_enemy,_stance,_nextStance] call CP_peekTry };
    if (_cpTaken) exitWith {};
    _unit setVariable ["bcombat_peek_stance", _nextStance];""")
    # A high kneel still has stance Middle. Avoid checking the ordinary low eye
    # while the animation is entering. Keep every existing exit and task guard.
    update = once(update,'private _peekEyeZ = (bcombat_stance_heights get _curPeek) select 1;',
                  """private _peekEyeZ = (bcombat_stance_heights get _curPeek) select 1;
        if !(isNil {_unit getVariable "CP_rise"}) then { _peekEyeZ = 1.258 };""")
    if case=="ownerHidden":
        # Sensitivity only. Keep the inherited peek gate in ownerTurn for comparison.
        if update.count("aimPos _enemy")!=2:
            raise ValueError("different sight checks")
        update = update.replace("aimPos _enemy","_threatASL")
    if case in DURATION:
        update = once(update,'private _curPeek =','[_unit,_state] call CP_trialCheck; private _curPeek =')
    return ((HERE/"opening.sqf").read_bytes()+b"CP_update = "+update.encode()+
            (HERE/"peek.sqf").read_bytes()+(HERE/"duration.sqf").read_bytes())


def validate(panel,rows,design,require):
    require([r for r in rows if r[0]=="haltEnabled"]==[["haltEnabled",True]],"Halt disabled")
    for i,role in enumerate(design):
        if role[11]:
            g, = (s for s in rows if s[:2]==["guard",i])
            require(not g[3][("PATH","MOVE","ANIM").index(role[11])],"missing lock")
        if panel in STEPS:
            a, = (s for s in rows if s[:2]==["step",i])
            brakes = [s for s in rows if s[:2]==["brake",i]]
            require(round(a[2])==12 and a[3]==role[10] and len(brakes)==int(a[4]==""),"step schedule")
            if not a[4]:
                require(a[5]>=0 and a[6]=="" and all(a[7]) and role[10] in ("short","timed"),"step admission")
                b, = brakes
                require(all(b[5]),"leaked state")
                require(not b[7] or (b[3] and b[4]),"unauthorised brake")
            if role[11]:
                require(not a[7][("PATH","MOVE","ANIM").index(role[11])],"missing mission lock")
        if panel in HEIGHT:
            offers = [s for s in rows if s[:2]==["offerRise",i]]
            clears = [s for s in rows if s[:2]==["clearRise",i]]
            require(len(clears)<=len(offers)<=1,"duplicate rise")
            if offers:
                a, = offers
                require(a[3]==role[10] and a[4]>=0,"wrong arm or owner")
                if not a[5]:
                    require((not role[11] or a[2]<g[2]) and all(a[11]) and (a[3] in ("fine","long","late") or (a[3]=="choose" and a[6])),
                            "unauthorised rise")
                if clears:
                    b, = clears
                    require(not a[5] and b[2]>=a[2],"unissued rise")
                    if not b[4]:
                        require(b[5]=="aadjpknlmstpsraswrfldup" and b[6]==a[4] and all(b[7]),
                                "invalid return")
            extensions = [s for s in rows if s[:2]==["extend",i]]
            revoked = [s for s in rows if s[:2]==["revoke",i]]
            require(len(revoked)<=len(extensions)<=1,"duplicate timing change")
            if extensions:
                e, = extensions
                require(role[10]=="long" and offers and not offers[0][5] and e[2]>=offers[0][2]
                        and abs(e[4]-max(e[3],offers[0][2]+8))<.01,"unassigned extension")
            if role[10]=="late":
                late, = (s for s in rows if s[:2]==["lateReturn",i])
                if not late[3]:
                    require(clears and clears[0][4]=="deferred" and clears[0][2]<=late[2]
                            and late[4]=="aadjpknlmstpsraswrfldup" and late[5]==offers[0][4]
                            and all(late[6]) and not late[7],"invalid delayed return")
        finish, = (s for s in rows if s[:2]==["finish",i])
        require(all(finish[3][14:16]),"movement not restored")
