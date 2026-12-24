"""Kinds of place from the rays of place.sqf. Used by read_holds.py; on its own it names the calibration lanes.

    python3 -I read_places.py RPT [RPT ...]        lanes.sqf: one line a built case, then the normals by kind of object

Every rule is here and nowhere else, so a different rule can be tried on logs already held.

A cell of the profile is one place for the middle of a man, 0.25 m from the next, on a line across the direction to
the threat point. Its six digits are what that point has of six heights there (0.3, 0.6, 0.9, 1.05, 1.3, 1.55 m):
0 sees it and can hit it, 1 cannot see it but nothing stops a round, 2 cannot see it and a round is stopped,
3 sees it through something that stops a round.

His own spot, kneeling as nine holds in ten are:
  open        the point sees his hips (0.6) and his eye (1.05)
  kneel over  his hips are hidden and his eye sees: a low top he already looks over
  stand over  hidden kneeling, and a standing eye (1.55) sees: a low top he would have to rise for
  tall        hidden standing too
  other       anything else (seen under a car, a window)

An edge to fight from ("station"), for a kneeling man:
  a free cell s from which a kneeling eye sees the point, where the whole kneeling body shows at s or at the next
  cell outward (the cover ends there, it does not merely get lower), and behind it, away from the threat's view,
  three cells in a row that are free and hidden at all kneeling heights: 0.5 m between the outer rays, a man's
  width. He would kneel at the middle one, 0.5 m from s. "loose" asks for two hidden cells and puts him 0.25 m
  from s. For a standing man the same with all six heights and a standing eye.
"""
import argparse
import collections
import math
import statistics
from pathlib import Path

STEP = 0.25
MID = 10
HEIGHTS = (0.3, 0.6, 0.9, 1.05, 1.3, 1.55)
DEPTHS = (0.15, 0.4, 0.8, 1.5, 3.0)
RING = (3, 6, 9)


def seen(c):
    return c in '03'


def face(text, far=False):
    if text in ('-', ''):
        return None
    p = text.split('/')
    if far:
        return dict(dist=float(p[0]), obj=int(p[1]))
    return dict(dist=float(p[0]), heading=int(p[1]), lean=int(p[2]), obj=int(p[3]))


def turn(a, b):
    """The angle between two headings, 0 to 180."""
    return abs((a - b + 180) % 360 - 180)


def measure(parts):
    """A measurement from the six fields of HP_measure, or None for a threat point nearer than 1 m."""
    if parts[0] == 'near' or len(parts) < 6:
        return None
    cells = [(c[0], c[1:]) for c in parts[2].split(',')]
    faces = parts[4].split(';')
    ends = []
    for text in parts[5].split('!'):
        if text == '-':
            ends.append(None)
            continue
        f = text.split(';')
        ends.append(dict(k=int(f[0]), near=face(f[1]) if len(f) > 1 else None, second=[face(x) for x in f[2:]]))
    walls = None
    if len(parts) > 6:
        walls = [None if w == 'x' else (None, -1) if w == '-' else (float(w.split('/')[0]), int(w.split('/')[1])) for w in parts[6].split(',')]
    return dict(range=float(parts[0]), heading=int(parts[1]), cells=cells, top=parts[3],
                faces=[face(x) for x in faces[:4]], far=face(faces[4], far=True) if len(faces) > 4 else None, ends=ends, walls=walls)


def free(cell):
    return cell[0] in '.m' and len(cell[1]) == 6


def hidden(cell, standing=False):
    return free(cell) and not any(seen(c) for c in (cell[1] if standing else cell[1][:4]))


def own(m):
    """The kind of his own spot for a kneeling man."""
    c = m['cells'][MID][1]
    hips, eye, high = seen(c[1]), seen(c[3]), seen(c[5]) or seen(c[4])
    if hips and eye:
        kind = 'open'
    elif not hips and eye:
        kind = 'kneel over'
    elif not hips and not seen(c[2]) and not eye:
        kind = 'stand over' if high else 'tall'
    else:
        kind = 'other'
    return kind


def under(m):
    """Whether the point sees a lying body at his own spot while his hips are hidden: under a car, through a gap."""
    c = m['cells'][MID][1]
    return seen(c[0]) and not seen(c[1])


def line(m, standing=False):
    """Whether a muzzle and an eye at his own spot have a clear line to the point: kneeling, or standing."""
    c = m['cells'][MID][1]
    return (c[4] == '0' and c[5] == '0') if standing else (c[2] == '0' and c[3] == '0')


def top_height(m):
    """The lowest height at his own spot, 0.2 to 2.0 m, that the point sees, or None."""
    for i, c in enumerate(m['top']):
        if seen(c):
            return round(0.2 + 0.1 * i, 1)
    return None


def stations(m, standing=False, need=3):
    """Edges to fight from in the profile: [side, metres from his spot to where he would be, cell of the view,
    whether a muzzle has a clear line there too], nearest first. side is -1 for coming out to his left."""
    cells = m['cells']
    eye, body = (5, (1, 2, 3, 4)) if standing else (3, (1, 2))
    out = []
    for s in range(len(cells)):
        if not free(cells[s]) or not seen(cells[s][1][eye]):
            continue
        for d in (-1, 1):                     # he comes out toward d, so the hidden cells are at s - d, s - 2d, ...
            back = [s - d * i for i in range(1, need + 1)]
            if min(back) < 0 or max(back) >= len(cells) or not all(hidden(cells[i], standing) for i in back):
                continue
            column = [s] + ([s + d] if 0 <= s + d < len(cells) and free(cells[s + d]) else [])
            if not any(all(seen(cells[i][1][h]) for h in body) for i in column):
                continue
            at = s - d * (2 if need >= 3 else 1)
            fire = cells[s][1][eye] == '0' and cells[s][1][eye - 1] == '0'
            out.append(dict(side=d, dist=abs(at - MID) * STEP, at=at, view=s, fire=fire))
    out.sort(key=lambda e: (e['dist'], e['side']))
    return out


def wall_ends(m, need=3, reach=4.0, gap=2.0):
    """Where what is in front of him ends, by the walls alone and whatever the threat's place shows: a free cell with
    nothing that stops a round within 12 m, or nothing nearer than `gap` metres behind the wall beside it, and beside
    that `need` cells in a row with a wall within `reach` metres. Same form as stations(). None without the field."""
    walls = m.get('walls')
    if walls is None:
        return None
    covered = [w is not None and w[0] is not None and w[0] <= reach for w in walls]
    out = []
    for s, w in enumerate(walls):
        if w is None:
            continue
        for d in (-1, 1):
            back = [s - d * i for i in range(1, need + 1)]
            if min(back) < 0 or max(back) >= len(walls) or not all(covered[i] for i in back):
                continue
            beside = walls[s - d][0]
            if w[0] is not None and w[0] < beside + gap:
                continue
            at = s - d * (2 if need >= 3 else 1)
            out.append(dict(side=d, dist=abs(at - MID) * STEP, at=at, view=s, wall=beside, obj=walls[s - d][1]))
    out.sort(key=lambda e: (e['dist'], e['side']))
    return out


def edge_faces(m, st):
    """The faces at a station, when the probe cast them there: the face he hides behind and the second face round
    the edge. None when the rays were cast at another cell (a top that steps down before the cover ends).

    The face he hides behind is the one in front of his own spot when that is the same object, and else the one in
    front of the last hidden cell. The last hidden cell can lie in the plane of the side wall, and its ray then
    grazes that wall instead of meeting the front."""
    end = m['ends'][0 if st['side'] < 0 else 1]
    if not end or MID + st['side'] * end['k'] != st['view'] or not end['near']:
        return None
    near = end['near']
    mine = m['faces'][1] or m['faces'][2]
    if mine and mine['obj'] == near['obj'] and hidden(m['cells'][MID]):
        near = mine
    back = (m['heading'] + 180) % 360
    out = dict(near=near['dist'], obj=near['obj'], square=turn(near['heading'], back), lean=near['lean'])
    hits = [(d, f) for d, f in zip(DEPTHS, end['second']) if f and 0 < f['dist'] <= 0.9 and abs(f['lean']) < 60]
    if hits:
        out['angle'] = 180 - statistics.median(turn(f['heading'], near['heading']) for _, f in hits)
        out['depth'] = max(d for d, _ in hits)
        out['same'] = all(f['obj'] == near['obj'] for _, f in hits)
    return out


def ring(text):
    """HP_ring as [radius, bearing clockwise from the threat, state], state one of blocked, no room, drop, or a dict."""
    if text == 'near':
        return []
    out = []
    for i, c in enumerate(text.split(',')):
        r, k = RING[i // 12], (i % 12) * 30
        if c in ('b', 'r', 'd'):
            out.append((r, k, {'b': 'blocked', 'r': 'no room', 'd': 'drop'}[c]))
        else:
            out.append((r, k, dict(view=seen(c[1]) or seen(c[2]), kneel_view=seen(c[1]), hips_hidden=not seen(c[0]),
                                   fire=c[1] == '0' or c[2] == '0', shown=int(c[3]))))
    return out


def ring_summary(spots):
    """For each radius: is there a spot with a view of the point, one reached unseen, one that also hides his hips."""
    out = {}
    for r in RING:
        here = [s for rr, _, s in spots if rr == r and isinstance(s, dict)]
        out[r] = dict(reachable=len(here), view=any(s['view'] for s in here),
                      unseen_way=any(s['view'] and s['shown'] == 0 for s in here),
                      covered=any(s['view'] and s['hips_hidden'] for s in here),
                      covered_unseen=any(s['view'] and s['hips_hidden'] and s['shown'] == 0 for s in here))
    return out


def obj_line(text):
    """An "O" line: number, class, model, size, heading, house, can be entered, the map's kinds, place."""
    p = text.split('|')
    size = [float(x) for x in p[3].split('/')] if p[3] else [0, 0, 0]
    return int(p[0]), dict(cls=p[1], model=p[2], size=size, house=p[5] == '1', enter=p[6] == '1', kinds=p[7].split('+') if p[7] else [])


def obj_kind(o):
    """A plain kind for the object a face belongs to. o is None for the ground."""
    if o is None:
        return 'ground'
    kinds, name = set(o['kinds']), (o['cls'] or o['model']).lower()
    built = {'HOUSE', 'BUILDING', 'CHURCH', 'CHAPEL', 'FUELSTATION', 'HOSPITAL', 'BUNKER', 'FORTRESS', 'VIEW-TOWER', 'LIGHTHOUSE', 'RUIN'}
    if (o['house'] or kinds & built) and not ({'WALL', 'FENCE'} & kinds):
        if o['enter']:
            return 'house'
        if max(o['size'][0], o['size'][1]) >= 5 and not any(k in name for k in ('wall', 'barrier', 'fence', 'stone_', 'cargo')):
            return 'building, not entered'
    if 'cargo' in name or 'container' in name:
        return 'container'
    if kinds & {'WALL', 'FENCE'} or any(k in name for k in ('wall', 'fence', 'barrier', 'bagfence', 'sandbag', 'stone_8m', 'stone_4m', 'pillar', 'gate')):
        return 'wall or fence'
    if kinds & {'ROCK', 'ROCKS'} or any(k in name for k in ('rock', 'bluntstone', 'sharpstone')):
        return 'rock'
    if kinds & {'TREE', 'SMALL TREE'}:
        return 'tree'
    if 'BUSH' in kinds:
        return 'bush'
    if any(k in name for k in ('wreck', 'car_', 'cart', 'truck', 'offroad', 'van_', 'hatchback', 'suv', 'tractor', 'mrap', 'quadbike')):
        return 'vehicle or wreck'
    return 'other object'


def describe(m, standing=False):
    """One measurement in words, for the lanes and for lists."""
    bits = [own(m) + (', seen under' if under(m) else '')]
    top = top_height(m)
    bits.append('top %s' % ('none to 2 m' if top is None else f'{top:.1f} m'))
    for st in stations(m, standing)[:2]:
        f = edge_faces(m, st)
        text = f'edge {"left" if st["side"] < 0 else "right"}, he would be {st["dist"]:.2f} m from his spot'
        if f:
            text += f', face {f["near"]:.1f} m ahead and {f["square"]:.0f} deg off square'
            if 'angle' in f:
                text += f', corner of {f["angle"]:.0f} deg, {"over" if f["depth"] >= 3 else "up to"} {f["depth"]} m deep'
        bits.append(text)
    if not stations(m, standing):
        loose = stations(m, standing, need=2)
        bits.append('no edge with a man\'s width hidden' + (f' (with half of it: {"left" if loose[0]["side"] < 0 else "right"})' if loose else ''))
    ends = wall_ends(m)
    if ends is not None:
        bits.append('by the walls alone: ' + (', '.join(f'ends {"left" if e["side"] < 0 else "right"} {e["dist"]:.2f} m' for e in ends[:2]) or 'no end within reach'))
    return '; '.join(bits)


def hp_lines(path):
    for raw in Path(path).read_text(errors='replace').splitlines():
        i = raw.find('[HP] ')
        if i >= 0:
            text = raw[i + 5:].rstrip('"')
            yield text[0], text[2:]


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('rpts', nargs='+', type=Path)
    args = ap.parse_args()
    for rpt in args.rpts:
        print(f'== {rpt.name}')
        objects, normals = {}, collections.defaultdict(list)
        for tag, text in hp_lines(rpt):
            p = text.split('|')
            if tag == 'O':
                n, o = obj_line(text)
                objects[n] = o
            elif tag == 'L' and len(p) == 3:
                print(f'   {p[0]:48s} not built: {p[2]}')
            elif tag == 'G':
                m = measure(p[1:])
                print(f'   {p[0]:48s} {describe(m)}')
                st = stations(m, standing=True)
                if st and own(m) == 'tall':
                    print(f'   {"":48s} standing: {describe(m, standing=True).split("; ", 2)[2]}')
            elif tag == 'R':
                s = ring_summary(ring(p[1]))
                print(f'   {"":48s} near him: ' + ', '.join(
                    f'{r} m {"view reached unseen" if s[r]["unseen_way"] else "view, shown on the way" if s[r]["view"] else "no view"}' for r in RING))
            elif tag == 'N':
                # object, case or the map's kind, bearing, height, range, normal, length, its dot with the ray,
                # error against the face through a hit 0.15 m aside, 0.5 m aside, turn of the normal over 0.15 m
                if p[8] != '-1':
                    key = p[1] if p[1].isupper() else obj_kind(objects.get(int(p[0])))
                    normals[key].append((float(p[8]), float(p[9]) if p[9] != '-1' else None, float(p[7])))
        if normals:
            print('   normals against the face between two more hits beside each: rays, mean error at 0.15 m, at 0.5 m, over 10 deg, not facing the ray')
            for key, v in sorted(normals.items()):
                wide = [b for _, b, _ in v if b is not None]
                print(f'   {key:24s} {len(v):4d}  {statistics.mean(a for a, _, _ in v):5.1f}  {statistics.mean(wide) if wide else float("nan"):5.1f}  {sum(a > 10 for a, _, _ in v):4d}  {sum(d > 0 for _, _, d in v):3d}')


if __name__ == '__main__':
    main()
