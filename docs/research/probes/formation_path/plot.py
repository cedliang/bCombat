"""Render three matched lanes to a standalone SVG with the standard library."""
import argparse
from pathlib import Path
from xml.sax.saxutils import escape

from experiment import PANEL
from analyze import first, read, summary

INK, MUTED, GRID = "#172e44", "#465c6e", "#dae3e9"
FEET, BEFORE, AFTER, REST, SLOT = "#007569", "#7956a7", "#cd6814", "#b22c43", "#354c77"
UNIT = 29


def draw(root):
    svg = ['<svg xmlns="http://www.w3.org/2000/svg" width="1480" height="856" viewBox="0 0 1480 856">',
           '<title>Three leader positions in VR, rotation 4, subordinate 8</title>',
           '<rect width="1480" height="856" fill="#f6f8fa"/>']
    add = svg.append

    def text(x, y, label, size=16, color=INK, weight="normal", anchor="start"):
        add(f'<text x="{x}" y="{y}" font-family="Helvetica,Arial,sans-serif" font-size="{size}" '
            f'font-weight="{weight}" text-anchor="{anchor}" fill="{color}">{escape(label)}</text>')

    def line(points, color, width=1, dash="none"):
        coords = " ".join(f"{x:.2f},{y:.2f}" for x,y in points)
        add(f'<polyline fill="none" stroke="{color}" stroke-width="{width}" stroke-linejoin="round" '
            f'stroke-dasharray="{dash}" points="{coords}"/>')

    def dot(x, y, radius, color, fill="white", width=2):
        add(f'<circle cx="{x}" cy="{y}" r="{radius}" stroke="{color}" stroke-width="{width}" fill="{fill}"/>')

    text(36, 35, "ARMA 3  /  VR     +     ROTATION 4     +     SUBORDINATE 8", 15, MUTED, "bold")
    text(36, 81, "First paths with three leader positions", 36, INK, "bold")
    text(36, 112, "Each leader started 8 m from the subject. Only the bearing changed. North is up. Each grid square is 2 m.", 19, MUTED)
    for x, name, color, width, dash in [
        (36, "Last setup path", BEFORE, 3, "3 5"),
        (262, "First path after order", AFTER, 3, "9 4"),
        (533, "Later path to goal", SLOT, 3, "6 4"),
        (790, "Actual trajectory", FEET, 4, "none")]:
        line([(x,152),(x+47,152)],color,width,dash)
        text(x+59,158,name,17)
    dot(1043,152,6,REST,REST)
    text(1059,158,"Physical stop",17)
    line([(1230,145),(1244,159)],SLOT,3)
    line([(1230,159),(1244,145)],SLOT,3)
    text(1255,158,"Slot at contact",17)

    for i,(mode,title) in enumerate([("base","Original placement"),("west","Leader 3 m west"),("east","Leader 3 m east")]):
        path = root / mode / f"detail-{PANEL}-04.rpt"
        lane, log, samples, group, box = next(item for item in read(path) if item[0]["arm"] == 8)
        d = summary(lane,log,samples,group)
        x = 36 + i*476
        add(f'<rect x="{x}" y="185" width="456" height="596" rx="10" fill="white" stroke="{GRID}"/>')
        text(x+23,221,title,22,INK,"bold")
        text(x+23,249,f'First endpoint after order   ({d["endpoint"][0]:.2f}, {d["endpoint"][1]:.2f}) m',17,MUTED)

        def project(p):
            return x+315+p[0]*UNIT, 434-p[1]*UNIT

        for k in range(-10,5,2):
            line([project([k,-9]),project([k,5.5])],GRID)
        for k in range(-8,6,2):
            line([project([-10,k]),project([4,k])],GRID)
        # Geometry bounding box of the near panel, rotated 90 degrees in the fixture.
        centre = first(log,"placed").extra[2]
        x0,y0 = project([centre[0]+box[0][1],centre[1]-box[0][0]])
        x1,y1 = project([centre[0]+box[1][1],centre[1]-box[1][0]])
        add(f'<rect x="{x0}" y="{y0}" width="{x1-x0}" height="{y1-y0}" fill="#b9c5cf"/>')
        text((x0+x1)/2, y0-10, "Wall",14,MUTED,"bold","middle")
        setup = [r for r in log[:log.index(first(log,"beforeFree"))] if r.tag=="path"]
        end = next(r for r in log if r.tag=="owner" and r.extra[0] in ("holding","arrived","abandoned"))
        segment = log[log.index(first(log,"return")):log.index(end)+1]
        paths = [r for r in segment if r.tag=="path"]
        feet = [project(r.pos) for r in segment if r.tag=="frame"] + [project(end.pos)]
        if setup:
            line(map(project,setup[-1].extra),BEFORE,3,"3 5")
        else:
            text(x+23,282,"No setup callback observed",14,BEFORE)
        line(feet,FEET,4)
        for j,r in enumerate(paths):
            color = SLOT if j else AFTER
            line(map(project,r.extra),color,3,"6 4" if j else "9 4")
            for p in r.extra:
                dot(*project(p),3,color)
        dot(*project(paths[0].extra[-1]),6,AFTER,"white",3)
        sx,sy = project(d["slot"])
        line([(sx-7,sy-7),(sx+7,sy+7)],SLOT,3)
        line([(sx-7,sy+7),(sx+7,sy-7)],SLOT,3)
        for p, label, dx in [(d["peer"],"Leader",-12),([0,0],"Start",12),(d["goal"],"Goal",-12)]:
            px,py = project(p)
            dot(px,py,5,INK,INK)
            text(px+dx,py+5,label,15,INK,"bold","end" if dx<0 else "start")
        if d["physical"]:
            dot(*project(d["slowXY"]),7,"white",REST,2)
            limit = "" if d["resume"] else "at least "
            result = f'Stopped for {limit}{d["slowSeconds"]:.2f} s'
            color = REST
        else:
            result, color = "No long stop", FEET
        text(x+23,728,result,20,color,"bold")
        outcome = "Began holding" if d["outcome"] == "holding" else d["outcome"].capitalize()
        if d["timedOut"]:
            outcome = "Timed out"
        text(x+23,756,f'{outcome} at {d["at"]:.2f} s',17,MUTED)
    text(36,813,"Paths join reported points. The trajectory ends at the first task outcome. The gray rectangle approximates the near wall.",16,MUTED)
    text(36,837,"Coordinates are east and north of the start. The source is 15 m north. The far wall lies outside this view.",16,MUTED)
    add("</svg>")
    (root/"paths.svg").write_text("\n".join(svg)+"\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory",type=Path)
    draw(parser.parse_args().directory)
