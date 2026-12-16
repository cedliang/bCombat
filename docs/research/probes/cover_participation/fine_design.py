"""Fixed interventions during a real stop. All ordinary initiative remains enabled."""
READ = ("readSide","readHeight","readStock","readChanged","readDuel","readAuto","readEarly","readCross","readLost")
CASES = READ + ("fineSweep", "fineWall", "fineDuel", "fineAuto", "fineDuck", "fineStand", "fineReturn")


def agenda(case):
    events = [(8,"adjust"), (22,"return"), (32,"gone"), (36,"order")]
    if case in ("readSide","readDuel","readChanged","readStock"):
        events = [(12,"adjust"),(13,"return"),(22,"return"),(32,"gone"),(36,"order")]
    if case in ("readEarly","readLost"):
        events.append((9,"return"))
    if case=="readCross":
        events[0] = (12,"adjust")
    if case in ("readChanged","readLost"):
        events.extend([(6,"away"),(23,"back")])
    if case=="readDuel":
        events.extend([(10,"oppose"),(25,"lull")])
    if case=="fineReturn":
        events.append((27,"return"))
    if case in ("fineDuel","fineReturn"):
        events.extend([(7,"oppose"), (25,"lull")])
    return sorted(events)


def layout(case, lane, concrete, barrier):
    if case=="readStock":
        # No seeded epoch or assigned destination. Two wall starts and a barrier.
        rows = []
        for label,model,start,z,arms in (
            ("wall",concrete,(2.15,-6.38),0,("stay","nudge","edge")),
            ("active",concrete,(2.83,-6.35),0,("stay","nudge","edge")),
            ("barrier",barrier,(0,-6.8),-.23,("stay","up","repeat"))):
            for arm in arms:
                rows.append(lane(label+"-"+arm,model,start,pose="AUTO",mode="free",action=arm,wall=(0,0,z)))
        return rows
    if case in ("readSide","readDuel","readChanged","readEarly","readCross","readLost"):
        return [lane(label+"-"+arm,concrete,(x,-1.38),pose="AUTO",mode="admit",start=(2.15,-6.38),action=arm)
                for label,x in (("inner",2.30),("middle",2.57),("outer",2.65))
                for arm in (("stay","up","rise") if case=="readCross" else ("stay","nudge","edge"))]
    if case=="readAuto":
        case = "fineAuto"
    base = "UP" if case=="fineStand" else "AUTO" if case=="fineAuto" else "MIDDLE"
    heights = [("low",-.29),("lip",-.23),("high",-.17)]
    if case=="fineStand":
        heights = [("low",0),("lip",.08),("high",.16)]
    arms = ("stay","up","rise")
    if case=="fineReturn":
        arms = ("stay","up","late")
    if case=="fineStand":
        arms = ("stay","up","down")
    if case=="fineAuto":
        arms = ("stay","up","repeat")
    if case=="fineDuck":
        arms = ("stay","down","lower")
        heights = [("low",-.48),("lip",-.42),("high",-.36)]
    if case=="fineSweep":
        arms = ("up",)
        heights = [(f"band{i}",(-48+5*i)/100) for i in range(9)]
    return [lane(label+"-"+arm,barrier,(0,-1.8),pose=base,wall=(0,0,z),
                 mode="admit",start=(0,-6.8),action=arm)
            for label,z in heights for arm in arms]


def validate(panel, rows, design, require):
    require([r for r in rows if r[0]=="haltEnabled"]==[["haltEnabled", True]], "Halt disabled")
    times = [r[2] for r in rows if r[0]=="tick"]
    for i,role in enumerate(design):
        lean = [r[2] for r in rows if r[:2]==["lean",i]]
        require(lean==times,"missing lean read")
        pulses = [r for r in rows if r[:2]==["fine",i]]
        if panel in READ:
            forecasts = [r for r in rows if r[:2]==["forecast",i]]
            require(len(forecasts)==1 and forecasts[0][2]<=pulses[0][2],"missing forecast")
        require([(round(r[2]),r[3]) for r in pulses]==[(t,stage=="return") for t,stage in agenda(panel)
                if stage=="adjust" or (stage=="return" and (t in (9,13))==(role[10]=="nudge")
                                      and (t==27)==(role[10]=="late"))],"posture clock")
        for r in pulses:
            require((r[5]=="control")==(role[10] in ("stay","repeat")),"control changed")
            if r[5]=="":
                require(not r[8] and r[9] and r[10],"action without permission")
                require(not r[3] or (not pulses[0][5] and r[6]==r[7]),"incompatible return")
