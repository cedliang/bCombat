"""Design in local metres. Roles rotate across distant VR sites, never with observations."""
CONCRETE = "Land_CncWall4_F"
BUNKER = "Land_BagBunker_Small_F"
HESCO = "Land_HBarrier_3_F"
LOW = "Land_CncBarrier_F"
PANELS = {"survey":1, "edge":15, "opening":15, "flank":18, "slope":18, "face":18}
PANELS.update(station=22,cold=22)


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
    elif panel in ("station","cold"):
        rows = pair("pin") + [lane("repeat",CONCRETE,(2.65,-1.38)),
                              lane("blue",CONCRETE,(2.65,-1.38),mode="blue"),
                              rise("middle",.8),rise("lip",0,pose="UP")]
    else:
        raise ValueError(panel)
    rows.append(lane("open","",(0,-3.7),pose="UP" if panel in ("opening","slope","face") else "MIDDLE"))
    if rotation%2==0:
        rows.reverse()
    turn = ((rotation-1)//2)%len(rows)
    return rows[turn:]+rows[:turn]
