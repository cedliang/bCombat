"""Design in local metres. Roles rotate across distant VR sites, never with observations."""
import pose_design
import offset_design
import fine_design
import decision_design

CONCRETE = "Land_CncWall4_F"
BUNKER = "Land_BagBunker_Small_F"
HESCO = "Land_HBarrier_3_F"
LOW = "Land_CncBarrier_F"
PANELS = {"survey":1, "edge":15, "opening":15, "flank":18, "slope":18, "face":18}
PANELS.update(station=22,cold=22)
PANELS.update(walk=60,arrival=60,loose=60)
PANELS.update(duel=60,precision=60,redirect=60)
PROBES = ("pricing","profile","select","posture","negative","angle","sand","natural","cost")
PANELS.update(pricing=8,profile=8,select=22,posture=22,negative=22,angle=8,sand=8)
PANELS.update(natural=22,cost=22)
PANELS.update(pose_design.PANELS)
PANELS.update(dict.fromkeys(decision_design.CASES,56))
PANELS.update(dict.fromkeys(offset_design.CASES, 72))
PANELS.update(dict.fromkeys(fine_design.CASES,56))
PANELS["offsetOrder"] = 56
PANELS.update(pressure=68, pressureOff=68, step=32, still=32)
PANELS.update(formation=66,depart=66,settle=60,stay=60,existing=88,retained=88,alignment=22)
PANELS.update(lateral=48,interrupt=38,vertical=60,quiet=60)


def lane(name, model, point, *, pose="MIDDLE", mode="pin", wall=(0,0,0), direction=0,
         tilt=0, enemy=(0,75,0), start=None, action=""):
    return [name,model,[*point,0],pose,mode,list(wall),direction,tilt,list(enemy),
            [*(start or point),0],action]


def archived(name, x, **kw):
    return lane(name,CONCRETE,(x,-9.25),wall=(5.196,-6,0),direction=120,enemy=(0,105,0),**kw)


def rise(name, x, **kw):
    return lane(name,HESCO,(x,-1.80),tilt=12,wall=(0,0,0.06),**kw)


def pair(mode):
    return [lane("deep",CONCRETE,(1.65,-1.38),mode=mode),
            lane("edge",CONCRETE,(2.65,-1.38),mode=mode),
            rise("high",-.4,pose="UP",mode=mode), rise("low",.8,pose="UP",mode=mode)]


def schedule(panel, rotation):
    if panel in pose_design.PANELS:
        return pose_design.actors(panel,rotation)
    if panel=="survey":
        return []
    if panel in decision_design.CASES:
        rows = decision_design.layout(panel, lane, CONCRETE, HESCO)
    elif panel in fine_design.CASES:
        rows = fine_design.layout(panel, lane, CONCRETE, HESCO)
    elif panel in offset_design.CASES:
        rows = offset_design.layout(panel, lane, CONCRETE, HESCO)
    elif panel=="edge":
        rows = [archived(f"x{i}",i/100) for i in (335,345,355,365,375,385,405,455)]
    elif panel=="opening":
        rows = [lane(f"slot{i}",BUNKER,(i/100,-3.7),pose="UP") for i in (-120,-50,0,50,120)]
        rows += [lane(f"lip{i}",HESCO,(i/100,-1.73),pose="UP") for i in (-120,0,120)]
    elif panel=="flank":
        rows = [lane(f"right{i}",CONCRETE,(i/100,-1.38)) for i in (165,250,255,260,265,270,275,280)]
    elif panel=="slope":
        rows = [lane(f"rise{i}",HESCO,(i/100,-1.8),pose="UP",tilt=12,wall=(0,0,0.06))
                for i in (-120,-80,-40,0,40,80,120,150)]
    elif panel=="face":
        rows = [lane(f"face{i}",HESCO,(i/100,-1.8),pose="UP",wall=(0,0,0.14))
                for i in (-155,-120,-60,0,50,80,120,155)]
    elif panel in ("station","cold","duel"):
        rows = pair("pin") + [lane("repeat",CONCRETE,(2.65,-1.38)),
                              lane("blue",CONCRETE,(2.65,-1.38),mode="blue"),
                              rise("middle",.8),rise("lip",0,pose="UP")]
    elif panel in ("step","still"):
        rows = [lane("free",CONCRETE,(1.65,-1.38),mode="free"),
                lane("auto",CONCRETE,(1.65,-1.38),pose="AUTO",mode="free"),
                lane("near",CONCRETE,(1.75,-2.44),mode="free"),
                lane("held",CONCRETE,(1.65,-1.38),mode="admit",start=(2.15,-6.38)),
                lane("stop",CONCRETE,(1.65,-1.38),mode="stop"),
                lane("locked",CONCRETE,(1.65,-1.38))]
        rows += [lane(f"walk{cm}",CONCRETE,(1.65+cm/100,-1.38),mode="walk",start=(1.65,-1.38))
                 for cm in (50,100,150)]
    elif panel in ("pressure","pressureOff"):
        rows = [lane("active",CONCRETE,(2.83,-6.35),mode="free"),
                lane("other",CONCRETE,(-2.83,-6.35),mode="free"),
                lane("fixed",CONCRETE,(2.83,-6.35)),
                lane("auto",CONCRETE,(2.83,-6.35),pose="AUTO",mode="free"),
                lane("free",CONCRETE,(2.83,-6.35),pose="AUTO",mode="free",action="autocombat"),
                lane("open","Land_Stone_8m_F",(6,-2.65),mode="free"),
                lane("blue","Land_Stone_8m_F",(6,-2.65),mode="waitFire"),
                lane("clear","",(0,-6.35),mode="free"),
                lane("lip",HESCO,(.8,-6.35),pose="UP",mode="free",tilt=12,wall=(0,0,.06))]
    elif panel in ("formation","depart"):
        rows = pair("admit") + [lane("noDetour",CONCRETE,(2.15,-6.38),mode="wait"),
                                lane("open","",(2.15,-6.38),mode="wait")]
        for row in rows[:4]:
            row[9] = [2.15,-6.38,0] if row[1]==CONCRETE else [.2,-6.8,0]
    elif panel=="alignment":
        rows = [lane(f"start{i}",CONCRETE,(2.65,-1.38),start=(i/100,-6.38),mode="admit")
                for i in (165,215,235,255,265,275,295,315)]
    elif panel in ("settle","stay","existing","retained"):
        stone = "Land_Stone_8m_F"
        rows = []
        for x, side in ((1,"east"),(-1,"west")):
            for name,point in (("near",(x*1.8,-6.35)),("far",(x*1.8,-8)),("open",(x*6,-2.65))):
                rows.append(lane(name+side,stone,point,mode="waitFire"))
        rows += [lane("active",CONCRETE,(2.83,-6.35),mode="free"),
                 lane("lip",HESCO,(.8,-6.35),pose="UP",mode="free",tilt=12,wall=(0,0,.06)),
                 lane("fixed",CONCRETE,(2.83,-6.35),mode="pin")]
    elif panel in ("lateral","interrupt"):
        rows = []
        for name,x,mode in (("blind",2.30,"admit"),("right",2.30,"admit"),("edge",2.65,"admit"),
                            ("deep",1.65,"admit"),("left",-2.43,"admit"),("stop",2.30,"stop"),
                            ("locked",2.30,"pin"),("free",2.30,"free"),("freeSame",2.30,"free")):
            start = ((-2.15 if x<0 else 2.15),-6.38) if mode=="admit" else None
            token = "" if name in ("freeSame","blind") else "AdjustL" if x<0 else "AdjustR"
            rows.append(lane(name,CONCRETE,(x,-1.38),mode=mode,start=start,action=token))
    elif panel in ("vertical","quiet"):
        rows = []
        for pose in ("AUTO","MIDDLE","UP"):
            for model,label,z in ((HESCO,"barrier",-.20),(LOW,"short",.40)):
                rows.append(lane(label+pose,model,(0,-1.8),wall=(0,0,z),mode="admit",
                                 pose=pose,start=(0,-6.8)))
        rows += [lane("full",CONCRETE,(1.65,-1.38),pose="AUTO",mode="admit",start=(2.15,-6.38)),
                 lane("free",HESCO,(0,-1.8),pose="AUTO",mode="free",wall=(0,0,-.20))]
    elif panel in PROBES:
        rows = []
        if panel in ("pricing","profile"):
            for i in range(8):
                pose = "UP" if panel=="pricing" else "AUTO"
                height = [-.08,0,.06,.14][i//2]
                rows.append(lane(f"crest{i}",HESCO,(0,-1.73),wall=(0,0,height),
                                 tilt=12,pose=pose,mode=("halt","fight")[i%2],start=(0,-6.7)))
        elif panel in ("angle","sand"):
            for i,x in enumerate((0,6,12,18,24,30,36,42)):
                model = HESCO if panel=="angle" else "Land_BagFence_Long_F"
                rows.append(lane(f"off{i}",model,(0,-1.7),pose="UP" if panel=="angle" else "MIDDLE",
                                 mode="fight",start=(0,-6.7),enemy=(x,75,0)))
        elif panel in ("natural","cost"):
            for mode in ("halt","fight"):
                for action in ("stock","wide"):
                    for model,pose,x in ((HESCO,"UP",24),("Land_BagFence_Long_F","MIDDLE",30)):
                        high = model==HESCO
                        label = mode+action+("Raised" if high else "Low")
                        if panel=="cost":
                            x = 30 if high else 36
                        rows.append(lane(label,model,(0,-1.7),pose=pose,mode=mode,
                                         start=(0,-6.7),enemy=(x,75,0),action=action))
        else:
            for mode in ("halt","fight"):
                for action in ("stock","wide"):
                    for which in (0,1):
                        label = mode+action+str(which)
                        posture = "UP"
                        if panel=="posture":
                            posture = ("AUTO","MIDDLE")[which]
                        if panel=="negative":
                            mode_arg = "evade" if mode=="fight" else mode
                            label = mode_arg+action+str(which)
                            height = .14 if which else .06
                        else:
                            mode_arg,height = mode,.06
                        rows.append(lane(label,HESCO,(0,-1.73),wall=(0,0,height),tilt=12,pose=posture,
                                         mode=mode_arg,start=(0,-6.7),action=action))
        rows.append(lane("wall",CONCRETE,(2.65,-1.38),pose="MIDDLE",mode="halt",start=(2.15,-6.38)))
    elif panel in ("walk","arrival","loose","precision","redirect"):
        method = "walk" if panel=="walk" else "admit"
        rows = pair(method) + [lane("repeat",CONCRETE,(2.65,-1.38),mode=method),
                               lane("stop",CONCRETE,(2.65,-1.38),mode="stop"),
                               lane("locked",CONCRETE,(2.65,-1.38)),
                               rise("lip",0,pose="UP",mode=method)]
        if panel=="precision":
            rows = pair(method)
            for original in pair(method):
                original[0] += "Near"
                original[10] = "near"
                rows.append(original)
        for row in rows:
            row[9] = [2.15,-6.38,0] if row[1]==CONCRETE else [.2,-6.8,0]
            if panel=="loose":
                row[3]="AUTO"
        rows.append(lane("open","",(2.65,-1.38),start=(2.15,-6.38),mode="walk"))
    else:
        raise ValueError(panel)
    if len(rows)<9 and panel not in ("formation","depart"):
        rows.append(lane("open","",(0,-3.7),pose="UP" if panel in ("opening","slope","face") else "MIDDLE"))
    if rotation%2==0:
        rows.reverse()
    turn = ((rotation-1)//2)%len(rows)
    return rows[turn:]+rows[:turn]
