"""Verify the saved inputs, engine and mission before reading a trajectory."""
from hashlib import sha256
import json
from pathlib import Path

from study import BASE, digest, harness, expected_engine
from records import verify_engine


def require(condition, label):
    if not condition:
        raise ValueError(label)


def read(path, check_index=True):
    path = Path(path)
    text = path.read_text()
    lines = text.splitlines()
    meta = json.loads(lines[0])
    v = harness.parse_rpt_log(lines)
    require(not meta["timeout"] and v.suite_started and v.is_success() and v.passed==["test_probe"]
            and (v.reported_total,v.reported_passed,v.reported_failed,v.reported_skipped)==(1,1,0,0),
            f"verdict {v.failed} {v.script_errors[:2]}")
    verify_engine(text)
    case = meta["params"][1]
    require(text.count("trial isolation test_probe ")==1 and
            f"trial isolation test_probe {case} hearing=0 assignedTarget=0 suppressed=0 hit=0" in text,
            "cross-trial interference")
    header, = (s.split("[BCR CONFIG] ",1)[1] for s in lines if "[BCR CONFIG] " in s)
    product,fsm,cba,version = header.split(" | ")
    a,b,c = expected_engine().split(".")
    require(json.loads(product)[:8]==["Arma 3","Arma3",int(a+b),int(c),"Stable",True,"Linux","x64"]
            and (fsm,cba,version.strip())==(r"x\bcombat\addons\main\fsm\danger.fsm","[3,20,0,261124]","1.26"),header)
    require(meta["topic"]=="cover_participation" and meta["build"]["revision"]==meta["harness"]==BASE
            and meta["expected_engine"]==expected_engine(),"unexpected baseline")
    folder = path.parent
    plan, = (s for s in json.loads((folder/"plan.json").read_text()) if s["run"]==meta["run"])
    require(all(meta.get(k)==v for k,v in plan.items()),"plan mismatch")
    if check_index:
        key, = (s for s in json.loads((folder/"index.json").read_text()) if s[0]==path.name)
        require(key[1]==sha256(path.read_bytes()).hexdigest() and not key[2],"index mismatch")
    files = {p.name:p.read_bytes() for p in (folder/"inputs").iterdir()}
    require(digest(files)==meta["fixture"],"different input bytes")
    params = meta["params"]
    files["params.sqf"] = json.dumps(params).encode()
    require(digest(files)==meta["overlays"],"assignment mismatch")
    rows = [json.loads(s.split("[BCR] ",1)[1]) for s in lines if "[BCR] " in s]
    require(rows[0][:7]==["setup",*params[:4],2,False] and
            rows[0][8:]==[True,True,True,["true","true","true","-1","[]"]],"incorrect setup")
    require(rows[1][0]=="roster" and rows[2]==["settings","VR",True,1,[40,25],True,True,
            False,True,True,True,-1,12,8,4,4,True,3,3,1250,True,.5], f"settings {rows[2]}")
    require(rows[-1]==["end",params[1],params[3],params[5],len(rows)-4],"row count or assignment")
    from pose_design import PANELS as poses
    if params[1] in poses:
        from pose_read import stages
        list(stages(meta,rows[3:-1]))
    elif params[1]!="survey":
        validate_panel(meta, rows[3:-1])
    return meta,rows[3:-1]



def validate_panel(meta, rows):
    _,panel,window,_,_,light,design = meta["params"]
    starts = [r for r in rows if r[0]=="start"]
    require([s[2] for s in starts]==design and len(design)<=9, "lane assignments")
    clock, = (r for r in rows if r[0]=="clock")
    close, = (r for r in rows if r[0]=="close")
    require(rows[-1]==close and window<=close[1]<window+1,"window")
    changes = [r for r in rows if r[0]=="change"]
    import offset_design, fine_design, decision_design
    decision = panel in decision_design.CASES
    fine = panel in fine_design.CASES
    drift = panel in offset_design.CASES
    pressure = panel in ("pressure","pressureOff")
    if pressure:
        require([s for s in rows if s[0]=="automatic"]==
                [["automatic",i,role[10]=="autocombat"] for i,role in enumerate(design)],"automatic combat")
    if pressure or panel in ("settle","stay","existing","retained","formation","depart"):
        require([s for s in rows if s[0]=="haltEnabled"]==[["haltEnabled",panel not in ("stay","retained","pressureOff")]],
                "Halt setting")
    if pressure or drift or fine or decision or panel in ("formation","depart","settle","stay","existing","retained","walk","arrival",
                             "loose","redirect","precision","duel","lateral","interrupt","vertical","quiet"):
        agenda = {"duel":[("lull",14),("away",22),("back",29),("gone",38)],
                  "redirect":[("away",22),("back",29),("order",34),("gone",38)]}
        agenda.update(lateral=[("adjust",12),("return",18),("gone",26),("order",32)],
                      interrupt=[("adjust",12),("order",13.5),("gone",18)])
        for name in ("vertical","quiet"):
            agenda[name] = [("closed",22),("reopen",29),("gone",38),("order",43)]
        agenda.update(formation=[("gone",22),("depart",26)],depart=[("depart",18),("gone",22)],
                      existing=[("gone",62),("order",68)],retained=[("gone",62),("order",68)])
        if pressure:
            agenda[panel] = [("oppose",12),("lull",34),("gone",44),("order",49)]
        if decision:
            agenda[panel] = [(stage,t) for t,stage in decision_design.agenda(panel)]
            decision_design.validate(panel, rows, design, require)
        if fine:
            agenda[panel] = [(stage, t) for t, stage in fine_design.agenda(panel)]
            fine_design.validate(panel, rows, design, require)
        if drift:
            agenda[panel] = [(stage, t) for t, stage in offset_design.agenda(panel)]
            require([r for r in rows if r[0]=="haltEnabled"] == [["haltEnabled", True]], "Halt disabled")
            for i, role in enumerate(design):
                pulses = [s for s in rows if s[:2]==["pulse", i]]
                times = [(t, stage=="return") for t, stage in offset_design.agenda(panel)
                         if stage in ("adjust","return")]
                require([(round(s[2]),s[4]) for s in pulses]==times,"pulse clock")
                for rec in pulses:
                    expected_slot = next((k for k,pair in enumerate(role[11])
                                          if pair[int(rec[4])]==round(rec[2])), -1)
                    require(rec[3]==expected_slot and (rec[6]=="unassigned")==(expected_slot<0),
                            "pulse assignment")
                    if rec[6]=="":
                        require(rec[8]=="" and rec[9] and rec[10]>=0 and rec[11] and rec[12] and rec[13]=="STOP",
                                "pulse without permission")
        expected = agenda.get(panel,[("away",22),("back",29),("gone",38),("order",43)])
        require([(s[1],s[3]) for s in changes]==expected and all(0<=s[2]-s[3]<.4 for s in changes),
                "wrong changes")
        ended = next(r[2] for r in changes if r[1]=="gone")
        # deleteVehicle can leave the object readable in its issuing frame.
        require(all(bool(s[4])==(s[2]<ended) for s in rows if s[0]=="poll" and s[2]!=ended),
                "contact lifetime")
    else:
        require(not changes,"unexpected mission event")
    active = [r for r in rows if r[0]=="active"]
    if active or panel in ("quiet","vertical","step","still"):
        require(active==[["active",panel not in ("quiet","still")]],"initiative setting")
    shots = [r for r in rows if r[0]=="shot"]
    require([s[4] for s in shots]==list(range(1,close[3]+1)),"missing shot")
    for s in rows:
        if s[0]=="impact" and s[4]>0:
            shot = shots[s[4]-1]
            require(s[1]==shot[1] and s[3]!=shot[3] and s[2]>=shot[2], "invalid impact link")
    ticks = [r for r in rows if r[0]=="tick"]
    ts = [r[2] for r in ticks]
    require(len(ts)==close[2] and ts[0]==0 and
            [s[1] for s in ticks]==list(range(len(ts))) and
            all(a<b for a,b in zip(ts,ts[1:])),"poll times")
    for i, config in enumerate(design):
        start = starts[i]
        require(start[1]==i and start[4][-2:]==[True,True],"assignment or ownership")
        track = [s for s in rows if s[:2]==["poll",i]]
        finish, = (s for s in rows if s[:2]==["finish",i])
        require([s[2] for s in track]==ts,"broken sampling")
        require(all(len(s[3])==28 and s[3][-2:]==[True,True] and len(s[4]) in (0,19)
                for s in track+[finish]),"bad state or locality")
        objects = [s for s in rows if s[:2]==["obstacle",i]]
        require([s[2] for s in objects]==([config[1]] if config[1] else []),"obstacle")
    return clock, close
