"""Design in local metres. Roles rotate across distant VR sites, never with observations."""
CONCRETE = "Land_CncWall4_F"
BUNKER = "Land_BagBunker_Small_F"
HESCO = "Land_HBarrier_3_F"
LOW = "Land_CncBarrier_F"
PANELS = {"survey":1, "edge":15, "opening":15, "flank":18, "slope":18, "face":18}
PANELS.update(station=22,cold=22)
PANELS.update(walk=60,arrival=60,loose=60)
PANELS.update(duel=60,precision=60,redirect=60)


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
    if panel=="survey":
        return []
    if panel=="edge":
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
    if len(rows)<9:
        rows.append(lane("open","",(0,-3.7),pose="UP" if panel in ("opening","slope","face") else "MIDDLE"))
    if rotation%2==0:
        rows.reverse()
    turn = ((rotation-1)//2)%len(rows)
    return rows[turn:]+rows[:turn]
