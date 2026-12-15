"""Standalone SVG maps and timelines from the checked logs and exported tables."""
import argparse
import csv
from pathlib import Path
from xml.sax.saxutils import escape

from read_study import active_window, first, read

INK, MUTED, GRID = "#172e44", "#465c6e", "#dce4ec"
GREEN, ORANGE, PURPLE = "#00766a", "#be511c", "#715395"


class Plot:
    def __init__(self, title, subtitle, height):
        self.rows = [f'<svg xmlns="http://www.w3.org/2000/svg" width="1280" height="{height}">',
                     f'<title>{escape(title)}</title>', '<rect width="100%" height="100%" fill="white"/>']
        self.label(38, 56, title, 32, bold=True)
        self.label(38, 92, subtitle, 18, MUTED)

    def label(self, x, y, label, size=16, color=INK, bold=False, anchor="start"):
        weight = "bold" if bold else "normal"
        self.rows.append(f'<text x="{x}" y="{y}" font-family="Helvetica,Arial,sans-serif" font-weight="{weight}" '
                         f'font-size="{size}" text-anchor="{anchor}" fill="{color}">{escape(label)}</text>')

    def line(self, points, color, width=1, dash="none"):
        xy = " ".join(f"{x:.2f},{y:.2f}" for x,y in points)
        self.rows.append(f'<polyline fill="none" stroke="{color}" stroke-width="{width}" stroke-dasharray="{dash}" '
                         f'stroke-linejoin="round" points="{xy}"/>')

    def dot(self, x, y, fill, stroke=INK, r=5):
        self.rows.append(f'<circle cx="{x}" cy="{y}" r="{r}" stroke="{stroke}" stroke-width="2" fill="{fill}"/>')

    def save(self, path):
        path.write_text("\n".join(self.rows + ["</svg>"])+"\n")


def orders(root):
    chart = Plot("Which way did the soldier go?",
                 "Six matched pairs. Bold lines show rotation 4, arm 7. North is up. Each grid square is 1 m.", 732)
    def point(p):
        return 640+60*p[0], 348-60*p[1]

    for x in range(-10,11):
        chart.line([point([x,3]),point([x,-4])],GRID)
    for y in range(-4,4):
        chart.line([point([-10,y]),point([10,y])],GRID)
    cases = []
    expected = [(rotation, arm) for rotation in (2,4) for arm in (6,7,8)]
    for mode in ("westward","eastward"):
        members = []
        for path in sorted((root/mode/"base").glob("*.rpt")):
            for lane,log,_,_,box in read(path):
                if lane["role"]!="member":
                    continue
                members.append((lane["rotation"],lane["arm"]))
                goal = first(log,"enter").extra
                window,_ = active_window(log,goal)
                if not window:
                    raise ValueError("no uncontested movement window")
                pts = [point(r.pos) for r in window]
                west = mode=="westward"
                chart.line(pts,"#eab396" if west else "#89cdc3",2)
                if lane["rotation"]==4 and lane["arm"]==7:
                    cases.append((log,pts,goal,box,ORANGE if west else GREEN))
        if sorted(members) != expected:
            raise ValueError(f"{mode} plot requires exactly six members across rotations 2 and 4")
    log,_,_,box,_ = cases[0]
    wall = first(log,"placed").extra[2]
    left,top = point([wall[0]+box[0][1],wall[1]-box[0][0]])
    right,bottom = point([wall[0]+box[1][1],wall[1]-box[1][0]])
    chart.rows.append(f'<rect x="{left}" y="{top}" width="{right-left}" height="{bottom-top}" fill="#bcc9d4"/>')
    chart.label((left+right)/2, top-11, "Wall", 15, MUTED, anchor="middle")
    for log,pts,goal,box,color in cases:
        path = first(log[log.index(first(log,"return"))+1:],"path")
        chart.line(pts,color,5)
        chart.line(map(point,path.extra),INK,2,"7 5")
        for p in path.extra:
            chart.dot(*point(p),"white")
        chart.dot(*pts[-1],color,"white",7)
        chart.dot(*point(goal),INK,INK)
    x,y = point(first(log,"beforeFree").slot)
    chart.line([(x-8,y-8),(x+8,y+8)],PURPLE,4)
    chart.line([(x-8,y+8),(x+8,y-8)],PURPLE,4)
    chart.label(x+16,y+36,"Slot before issue",17,PURPLE,True)
    chart.dot(*point([0,0]), INK)
    chart.label(640,382,"Start",16,anchor="middle")
    chart.label(180,386,"West goal",17,ORANGE,True,"middle")
    chart.label(1092,386,"East goal",17,GREEN,True,"middle")
    chart.label(40,137,"WEST   /   Original order",17,ORANGE,True)
    chart.label(1240,137,"EAST   /   Mirrored order",17,GREEN,True,"end")
    chart.line([(40,630),(95,630)],INK,2,"7 5")
    chart.dot(63,630,"white")
    chart.label(110,636,"First callback after issue",17)
    chart.label(40,676,"Colored lines follow the feet only while the issued MOVE and its destination remain confirmed.",17,MUTED)
    chart.label(40,704,"The start and slot are shown for the highlighted pair. The stationary leader is 8 m south, outside the map.",17,MUTED)
    chart.save(root/"orders.svg")


def timeline(root):
    def rows(name):
        with (root/(name+".csv")).open() as f:
            return list(csv.DictReader(f))

    chart = Plot("When did the four attempts run out?",
                 "Ordinary travel only. Seconds from contact. The thin dark line marks the longest slow interval before hop or task exit.", 880)
    samples, attempts = rows("samples"), rows("attempts")
    def x(t):
        return 205+66*float(t)

    def match(r):
        return r["study"]=="observe" and all(r[k]==lane[k] for k in ("placement","rotation","arm"))

    for xx, label, color in [(38,"Exposed","#f3c8b4"),(210,"Screened","#9dd9cc")]:
        chart.line([(xx,135),(xx+40,135)],color,16)
        chart.label(xx+52,141,label)
    for xx,label,color in [(395,"Failed probe","white"),(580,"Snap accepted",GREEN)]:
        chart.dot(xx,135,color)
        chart.label(xx+15,141,label)
    chart.label(814,141,"H = Hold began",16,INK,True)
    chart.label(996,141,"T = Timed out",16,INK,True)
    chart.label(37,191,"Leader / rot / arm",15,MUTED,True)
    chart.label(1198,191,"At end",15,MUTED,True,"middle")
    for sec in range(0,15,2):
        chart.line([(x(sec),204),(x(sec),775)],GRID)
        chart.label(x(sec),191,str(sec),16,MUTED,anchor="middle")
    lanes = [r for r in rows("observe") if r["role"]=="member"]
    expected = [(mode,rot,arm) for mode in ("base","west") for rot in (2,4) for arm in (6,7,8)]
    if sorted((r["placement"],int(r["rotation"]),int(r["arm"])) for r in lanes) != expected:
        raise ValueError("attempt timeline requires both placements in rotations 2 and 4")
    for i,lane in enumerate(lanes):
        y = 229+i*46+(10 if i>=6 else 0)
        name = "Original" if lane["placement"]=="base" else "West"
        chart.label(38,y+5,f'{name}   /   {lane["rotation"]}   /   {lane["arm"]}',16,INK,True)
        points = [r for r in samples if match(r) and float(r['t'])>=float(lane['enter'])]
        for a,b in zip(points,points[1:]):
            chart.line([(x(a["t"]),y),(x(b["t"]),y)],"#f3c8b4" if a["exposed"]=="True" else "#9dd9cc",19)
        if lane["slowAt"]:
            start = float(lane["slowAt"])
            chart.line([(x(start),y+13),(x(start+float(lane["slowSeconds"])),y+13)],INK,4)
        for r in filter(match,attempts):
            chart.dot(x(r["time"]),y,GREEN if r["result"]=="accepted" else "white")
        if lane["at"]:
            outcome = "H" if lane["outcome"]=="holding" else lane["outcome"]
            if lane["timedOut"]=="1":
                outcome = "T"
            chart.label(x(lane["at"]),y+6,outcome,16,INK,True,"middle")
        chart.label(1198,y+6,"Yes" if lane["chosenEnd"]=="1" else "No",16,INK,anchor="middle")
    chart.label(38,813,"Bars show the torso screening sample from the first observation after issue through the end, including after release.",16,MUTED)
    chart.label(38,843,"The final column requires both screening and distance within 2.2 m of the chosen point at the last sample.",16,MUTED)
    chart.save(root/"attempts.svg")


if __name__=="__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory",type=Path)
    root = parser.parse_args().directory
    orders(root)
    timeline(root)
