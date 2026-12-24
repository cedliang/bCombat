"""Holds in fights run with the dry run (holds_probe.sqf): at what kind of place each began, and what a soldier who
had no sighting of his own could have done from it when it ended.

    python3 -I read_holds.py RUN_DIR [RUN_DIR ...] [--glob '*-s*.log'] [--list N]

RUN_DIR holds the worker logs of `tools/run_tests.py ab` runs from a checkout wired by wire.py. Reads only.
The rules for kinds of place are in read_places.py. Everything is asked toward the place the soldier takes the enemy
to be (the mod's own anchor, else the engine's place for an enemy he or his group knows). The same question toward
the enemy's true place is printed beside it and is never used for a choice.

The "S" line (holds_probe.sqf), fields from 0:
  0 hold and moment (s 1.5 s after it began, m every 3 s, e at its end)   1 why it ended   2 fight time
  3 soldier   4 seconds in the hold   5 place   6 stance   7 ordered stance   8 behaviour   9 combat mode
  10 command   11 suppression level   12 seconds since incoming fire   13 since his last shot   14 shots in the hold
  15 what began the hold   16 the mod's cover class/height   17 cover object   18 metres to his leader
  19 living enemies   20 known to his group   21 known to him   22 age of his freshest own sighting   23 of whom
  24 age of the freshest danger to him   25 age of his squadmates' freshest own sighting   26 of whom
  27 the same for the other squads of his side   28 of whom   29 whether his group knows that enemy
  30 how far his own place for that enemy is from the truth   31 his task
The "T" line: 0 hold and moment   1 A the threat of the hold, B the enemy a squadmate saw last   2 enemy   3 alive
  4 range   5 known to his group   6 to him   7 age of his own sighting   8 of danger from him   9 the engine's error
  figure   10 metres from his place for the enemy to the truth   11 where the perceived place came from
  12 age of his squadmates' freshest sighting of this enemy   13 other squads'   14 view from his eye to the perceived
  place   15 to the true one   16 what the perceived place has of his hips, chest and eye   17 the true one
"""
import argparse
import collections
import statistics
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import held_holds  # noqa: E402
import read_places as rp  # noqa: E402


def pct(n, d):
    return f'{n} of {d} ({n / d:.0%})' if d else f'{n} of 0'


def med(values, digits=1):
    values = list(values)
    return f'{statistics.median(values):.{digits}f}' if values else 'none'


def load(path):
    holds = collections.defaultdict(lambda: dict(S={}, T={}, G={}, R={}, m=[]))
    objects, world, cost = {}, '', None
    for tag, text in rp.hp_lines(path):
        p = text.split('|')
        if tag == 'B':
            world = text.split('world=')[1].split()[0]
        elif tag == 'O':
            n, o = rp.obj_line(text)
            objects[n] = o
        elif tag == 'C':
            cost = dict(x.split('=') for x in p)
        elif tag == 'E':
            holds[int(p[0])]['end'] = dict(phase=p[1], reason=p[2], outcome=p[3], t=float(p[4]))
        elif tag in 'STGR':
            n, kind = int(p[0][:-1]), p[0][-1]
            h = holds[n]
            if tag == 'S':
                if kind == 'm':
                    h['m'].append(p)
                else:
                    h['S'][kind] = p
            elif tag == 'T':
                h['T'][kind, p[1]] = p
            elif tag == 'G':
                h['G'][kind, p[1], p[2]] = rp.measure(p[3:])
            else:
                h['R'][p[1], p[2]] = rp.ring(p[3])
    if not world or cost is None:
        return None
    m = held_holds.load(path)
    return dict(world=world, objects=objects, holds=dict(holds), cost=cost, fight=m, scene=m['scene'].rsplit('_', 1)[0] if m else '?')


def how_ended(h):
    e = h.get('end')
    if not e:
        return 'not closed'
    if e['phase'] == 'released':
        return e['reason']
    if e['phase'] in ('dead', 'open', 'departed'):
        return {'dead': 'dead', 'open': 'fight over', 'departed': 'departed'}[e['phase']]
    if e['phase'] in ('moving', 'requested', 'holding', 'arrived'):
        return 'new cover move'
    return 'other: ' + e['phase']


def blind(h):
    """No sighting of his own, by his own targetKnowledge, since the hold began. None when the hold has no end line.
    The engine also sets that time when he hears the enemy fire (knowledge.sqf), so this is "neither seen nor heard"."""
    s = h['S'].get('e')
    if not s:
        return None
    return float(s[22]) > float(s[4]) + 0.3


def offers(m, standing_now=False):
    """What a spot gives a kneeling man toward one point."""
    if m is None:
        return None
    st = rp.stations(m)
    kind = rp.own(m)
    hard = [f['dist'] for f in m['faces'][:3] if f]
    return dict(kind=kind, line=rp.line(m), rise=kind == 'stand over', rise_fire=kind == 'stand over' and rp.line(m, standing=True),
                edge=st[0] if st else None, edges=st, loose=bool(rp.stations(m, need=2)), top=rp.top_height(m), under=rp.under(m),
                ahead=min(hard) if hard else None, leaves=m['faces'][3]['dist'] if m['faces'][3] else None,
                far=m['far']['dist'] if m['far'] else None, ends=rp.wall_ends(m))


def place_table(out, holds, objects_of, title):
    """Part one: the place at the start of each hold, toward the threat of the hold as he perceives it."""
    out(f'\n   -- {title}: {len(holds)} holds')
    have = [(h, h['G'].get(('s', 'A', 'P'))) for h in holds]
    src = collections.Counter(h['T'][('s', 'A')][11] if ('s', 'A') in h['T'] else 'no enemy' for h in holds)
    out('   where the place for the threat came from: ' + ', '.join(f'{k} {v}' for k, v in src.most_common()))
    known = [(h, m) for h, m in have if m]
    n = len(known)
    if not n:
        return
    out(f'   with a place for the threat: {pct(n, len(holds))}; range to it, median {med(m["range"] for _, m in known)} m; it is off the truth by a median of {med((float(h["T"][("s", "A")][10]) for h, _ in known if float(h["T"][("s", "A")][10]) >= 0))} m')
    o = [(h, m, offers(m)) for h, m in known]
    kinds = collections.Counter(x['kind'] for _, _, x in o)
    out('   his own spot, for a kneeling man: ' + ', '.join(f'{k} {v} ({v / n:.0%})' for k, v in kinds.most_common()) + f'; seen under what hides him {sum(x["under"] for _, _, x in o)}')
    hid = [x for _, _, x in o if x['kind'] != 'open']
    out(f'   of the {len(hid)} not open, the first thing ahead of his spot that stops a round is: ' + ', '.join(f'{name} {sum(x["ahead"] is not None and lo <= x["ahead"] < hi for x in hid)}' for name, lo, hi in (('under 1 m', 0, 1), ('1 to 2 m', 1, 2), ('2 to 4 m', 2, 4), ('4 to 10 m', 4, 10), ('10 to 60 m', 10, 61)))
        + f', nothing within 60 m {sum(x["ahead"] is None for x in hid)} (of those, something that stops a look only: {sum(x["ahead"] is None and x["leaves"] is not None for x in hid)})')
    near = [(h, m, x) for h, m, x in o if x['kind'] != 'open' and x['ahead'] is not None and x['ahead'] < 4]
    out(f'   hidden at least in part by something within 4 m of his spot: {pct(len(near), n)}; of those with an edge to fight from: {pct(sum(bool(x["edge"]) for _, _, x in near), len(near))}')
    edge = [(h, m, x) for h, m, x in o if x['edge']]
    out(f'   an edge to fight from within 2.5 m (a man\'s width hidden, room to come out): {pct(len(edge), n)}; with half a man\'s width: {pct(sum(x["loose"] for _, _, x in o), n)}')
    sides = collections.Counter(('both' if {e['side'] for e in x['edges']} == {-1, 1} else 'left' if x['edge']['side'] < 0 else 'right') for _, _, x in edge)
    out('     he would come out to his: ' + ', '.join(f'{k} {v}' for k, v in sides.most_common()))
    d = [x['edge']['dist'] for _, _, x in edge]
    out('     from where he stopped to where he would kneel: ' + ', '.join(f'{name} {pct(sum(lo <= v <= hi for v in d), len(d))}' for name, lo, hi in (('0 m', 0, 0), ('0.25 to 0.5 m', 0.25, 0.5), ('0.75 to 1 m', 0.75, 1), ('1.25 to 1.5 m', 1.25, 1.5), ('1.75 to 2 m', 1.75, 2))) + f'; median {med(d, 2)} m')
    out('     with a clear line for a kneeling muzzle at the view cell: ' + pct(sum(x['edge']['fire'] for _, _, x in edge), len(edge)))
    cross = collections.Counter((x['kind'], bool(x['edge'])) for _, _, x in o)
    out('     by his own spot, edge / none: ' + ', '.join(f'{k} {cross[k, True]}/{cross[k, False]}' for k in kinds))
    low = [x for _, _, x in o if not x['edge'] and x['kind'] in ('kneel over', 'stand over')]
    tall = [x for _, _, x in o if not x['edge'] and x['kind'] == 'tall']
    bare = [x for _, _, x in o if not x['edge'] and x['kind'] in ('open', 'other')]
    out(f'   no such edge, behind a low top: {pct(len(low), n)} (he looks over it kneeling {sum(x["kind"] == "kneel over" for x in low)}, he would have to stand {sum(x["kind"] == "stand over" for x in low)})')
    out(f'   no such edge, hidden standing too (the middle of something tall): {pct(len(tall), n)}')
    out(f'   no such edge, in the open toward this threat or hidden in part only: {pct(len(bare), n)}')
    def kind_of(log, n):
        return rp.obj_kind(objects_of[log].get(n)) if n >= 0 else 'ground'
    walled = [x for _, _, x in o if x['ends'] is not None]
    if walled:
        # The end of what is in front of him, whether or not the threat's place shows from there.
        cover = [x for x in walled if x['kind'] in ('tall', 'stand over')]
        end = [x for x in cover if x['ends']]
        out(f'   by the walls alone ({len(walled)} holds with the wall profile): hidden kneeling {pct(len(cover), len(walled))}; of those, what is in front of him ends within reach, with a man\'s width of it to kneel behind: {pct(len(end), len(cover))}')
        d = [x['ends'][0]['dist'] for x in end]
        out('     from where he stopped to where he would kneel: ' + ', '.join(f'{name} {pct(sum(lo <= v <= hi for v in d), len(d))}' for name, lo, hi in (('0 m', 0, 0), ('0.25 to 0.5 m', 0.25, 0.5), ('0.75 to 1 m', 0.75, 1), ('1.25 to 1.5 m', 1.25, 1.5), ('1.75 to 2 m', 1.75, 2))) + f'; median {med(d, 2)} m')
        sides = collections.Counter(('both' if {e['side'] for e in x['ends']} == {-1, 1} else 'left' if x['ends'][0]['side'] < 0 else 'right') for x in end)
        out('     it ends to his: ' + ', '.join(f'{k} {v}' for k, v in sides.most_common()) + f'; the wall he would kneel behind is a median of {med(x["ends"][0]["wall"] for x in end)} m ahead')
        owner = collections.Counter(kind_of(h['log'], x['ends'][0]['obj']) for h, _, x in o if x['ends'] and x['kind'] in ('tall', 'stand over'))
        out('     what ends there: ' + ', '.join(f'{k} {v}' for k, v in owner.most_common()))
        shows = sum(1 for x in end if x['edge'])
        out(f'     of those ends, the threat\'s place shows from one (an edge to fight from, above): {pct(shows, len(end))}; hidden kneeling with neither an end nor a low top within reach: {pct(sum(1 for x in cover if not x["ends"] and x["kind"] == "tall"), len(walled))}')
        split = collections.Counter(('edge that shows the place' if x['edge'] else 'end of his cover, the place stays hidden' if x['ends'] and x['kind'] in ('tall', 'stand over') else
                                     'low top' if x['kind'] in ('kneel over', 'stand over') else 'middle of something tall' if x['kind'] == 'tall' else 'open or hidden in part') for x in walled)
        out('   one kind a hold, in that order: ' + ', '.join(f'{k} {v} ({v / len(walled):.0%})' for k, v in split.most_common()))
    # Whether the thing in front of him is all that screens the threat's place: the first thing a round from there
    # meets on its way to him is within 3 m of the first thing a round from him meets.
    for name, group in (('hidden standing too, no edge', tall), ('all holds with something within 4 m ahead', [x for _, _, x in near])):
        one = sum(1 for x in group if x['ahead'] is not None and x['far'] is not None and x['far'] - x['ahead'] <= 3)
        out(f'   {name}: what is in front of him is all that screens the threat\'s place {pct(one, len(group))}; something further off screens it too {pct(len(group) - one, len(group))}')
    tops = collections.Counter(('none to 2 m' if x['top'] is None else 'under 0.5 m' if x['top'] < 0.5 else '0.5 to 1.0 m' if x['top'] <= 1.0 else '1.1 to 1.5 m' if x['top'] <= 1.5 else '1.6 to 2.0 m') for _, _, x in o)
    out('   lowest height at his spot the threat point sees: ' + ', '.join(f'{k} {tops[k]}' for k in ('under 0.5 m', '0.5 to 1.0 m', '1.1 to 1.5 m', '1.6 to 2.0 m', 'none to 2 m')))

    # What hides him, and what the edge belongs to.
    hide = collections.Counter()
    for h, m, x in o:
        if x['kind'] == 'open':
            continue
        f = m['faces'][1] or m['faces'][2] or m['faces'][0]
        v = m['faces'][3]
        hide[kind_of(h['log'], f['obj']) if f else (kind_of(h['log'], v['obj']) + ', view only' if v else 'nothing within 60 m')] += 1
    out('   what hides him where his spot is not open: ' + ', '.join(f'{k} {v}' for k, v in hide.most_common()))
    faces = [(h, rp.edge_faces(m, x['edge'])) for h, m, x in edge]
    cast = [(h, f) for h, f in faces if f]
    out(f'   edges with the faces cast there: {len(cast)} of {len(edge)} (the others end a top that steps down first)')
    if cast:
        out('     the edge belongs to: ' + ', '.join(f'{k} {v}' for k, v in collections.Counter(kind_of(h['log'], f['obj']) for h, f in cast).most_common()))
        out('     the face he hides behind is ahead of him by: ' + ', '.join(f'{name} {sum(lo <= f["near"] < hi for _, f in cast)}' for name, lo, hi in (('under 1 m', 0, 1), ('1 to 2 m', 1, 2), ('2 to 4 m', 2, 4), ('4 m and more', 4, 1e9))) + f'; within 30 deg of square to the threat: {pct(sum(f["square"] <= 30 for _, f in cast), len(cast))}')
        two = [f for _, f in cast if 'angle' in f]
        out(f'     a second face round the edge: {pct(len(two), len(cast))}; angle between the faces: ' + ', '.join(f'{name} {sum(lo <= f["angle"] < hi for f in two)}' for name, lo, hi in (('under 70', 0, 70), ('70 to 110', 70, 110.01), ('over 110', 110.01, 181))) + f'; median {med((f["angle"] for f in two), 0)} deg')
        out('     how deep the second face goes: ' + ', '.join(f'{name} {sum(f["depth"] == d for f in two)}' for name, d in (('0.15 m', 0.15), ('0.4 m', 0.4), ('0.8 m', 0.8), ('1.5 m', 1.5), ('3 m and more', 3.0))) + f'; both faces one object: {pct(sum(f["same"] for f in two), len(two))}')

    # The same question toward the true place.
    both = [(x, offers(h['G'].get(('s', 'A', 'T')))) for h, _, x in o]
    both = [(a, b) for a, b in both if b]
    agree = collections.Counter((bool(a['edge']), bool(b['edge'])) for a, b in both)
    out(f'   against the true place ({len(both)} with the enemy alive): edge by both {agree[True, True]}, by the perceived place only {agree[True, False]}, by the true place only {agree[False, True]}, by neither {agree[False, False]}')
    same_side = sum(1 for a, b in both if a['edge'] and b['edge'] and a['edge']['side'] == b['edge']['side'])
    out(f'     of those by both, on the same side: {pct(same_side, agree[True, True])}; his own spot is the same kind by both: {pct(sum(a["kind"] == b["kind"] for a, b in both), len(both))}')
    t = [offers(h['G'].get(('s', 'A', 'T'))) for h in holds]
    t = [x for x in t if x]
    out(f'   toward the true place, all {len(t)} holds with the enemy alive: edge {pct(sum(bool(x["edge"]) for x in t), len(t))}; ' + ', '.join(f'{k} {v}' for k, v in collections.Counter(x['kind'] for x in t).most_common()))


CHOICES = ('from here: he has a view of it as he is', 'from here: a rise gives the view', 'a step to an edge within 2.5 m',
           'an unseen way to a view within 9 m', 'a short rush: a view within 6 m, shown on the way', 'none of these',
           'he holds no place for the enemy')


def ladder(x, ring, eye_view):
    """What would give him a view of one point, as the plan's choices: [the first that applies, all that apply]."""
    if x is None:
        return CHOICES[6], []
    has = []
    if eye_view or x['kind'] in ('open', 'kneel over') or x['line']:
        has.append(CHOICES[0])
    if x['rise']:
        has.append(CHOICES[1])
    if x['edge']:
        has.append(CHOICES[2])
    if ring:
        s = rp.ring_summary(ring)
        if any(s[r]['unseen_way'] for r in rp.RING):
            has.append(CHOICES[3])
        if s[3]['view'] or s[6]['view']:
            has.append(CHOICES[4])
    return (has[0] if has else CHOICES[5]), has


def blind_table(out, holds, title, fights):
    """Part two: holds that ended with no sighting of his own since they began."""
    ended = [h for h in holds if blind(h) is not None]
    bl = [h for h in ended if blind(h)]
    out(f'\n   -- {title}: {len(ended)} holds with an end line, {pct(len(bl), len(ended))} without a sighting of his own (his targetKnowledge, which a heard shot also sets) since the hold began')
    both = [h for h in ended if 'observer_saw' in h]
    if both:
        c = collections.Counter((blind(h), not h['observer_saw']) for h in both)
        out(f'   against the observer\'s test (seen within 3 s, his place within 5 m of the truth and a clear view at the frame, for his target or the three nearest enemies), {len(both)} holds: no sighting by both {c[True, True]}, by his own knowledge only {c[True, False]}, by the observer only {c[False, True]}, a sighting by both {c[False, False]}')
    ends = collections.Counter((how_ended(h), blind(h)) for h in ended)
    out('   how it ended (blind / with a sighting): ' + ', '.join(f'{k} {ends[k, True]}/{ends[k, False]}' for k in sorted({k for k, _ in ends}, key=lambda k: -(ends[k, True] + ends[k, False]))))
    ages = [float(h['S']['e'][22]) for h in ended]
    out('   seconds since his own last sighting when the hold ended: ' + ', '.join(f'{name} {pct(sum(lo <= a < hi for a in ages), len(ages))}' for name, lo, hi in (('under 3', 0, 3), ('3 to 10', 3, 10), ('10 to 30', 10, 30), ('30 and more', 30, 1e5), ('never saw one', 1e5, 1e9))))
    alive = [h for h in ended if how_ended(h) not in ('dead', 'fight over')]
    unseen = [h for h in alive if h.get('observer_saw') is False]
    for name, group in (('ended as "threat lost" (nothing seen or heard of the threat of the hold, or else of the nearest enemy he knows, and no danger from him, for 10 s)', [h for h in ended if how_ended(h) == 'threat lost']),
                        ('no view of an enemy during the hold by the observer\'s test, and ended as "threat lost"', [h for h in unseen if how_ended(h) == 'threat lost']),
                        ('no view of an enemy during the hold by the observer\'s test, every end but death and the end of the fight', unseen),
                        ('his own knowledge holds no sighting since the hold began, every end but death and the end of the fight', [h for h in alive if blind(h)])):
        if not group:
            continue
        n = len(group)
        S = [h['S']['e'] for h in group]
        out(f'\n   {name}: {n}, {n / fights:.1f} a fight')
        out(f'     held for a median of {med(float(s[4]) for s in S)} s; stance ' + ', '.join(f'{k.lower()} {v}' for k, v in collections.Counter(s[6] for s in S).most_common()) + f'; fired in the hold {pct(sum(int(s[14]) > 0 for s in S), n)}; under incoming fire in the last 5 s {pct(sum(float(s[12]) <= 5 for s in S), n)}')
        out(f'     his own last sighting was {med(float(s[22]) for s in S if float(s[22]) < 1e5)} s old (never: {sum(float(s[22]) >= 1e5 for s in S)}); the last danger to him {med(float(s[24]) for s in S if float(s[24]) < 1e5)} s old')
        out('     a squadmate saw an enemy himself within: ' + ', '.join(f'{a} s {pct(sum(float(s[25]) <= a for s in S), n)}' for a in (3, 10, 30)) + '; another squad of his side within: ' + ', '.join(f'{a} s {pct(sum(float(s[27]) <= a for s in S), n)}' for a in (3, 10, 30)))
        out(f'     nobody of his side within 10 s: {pct(sum(float(s[25]) > 10 and float(s[27]) > 10 for s in S), n)}')
        # What today's rules take: a rise, lean or step is weighed only for an enemy he saw himself under 30 s ago.
        own = sum(float(s[22]) < 30 for s in S)
        out(f'     his own last sighting is under 30 s old, so today\'s rule may still weigh a rise or a step: {pct(own, n)}; it is older or he never had one, and a squadmate saw an enemy within 10 s, which today\'s rule does not take: {pct(sum(float(s[22]) >= 30 and float(s[25]) <= 10 for s in S), n)}')
        # What he holds of the enemy his squadmate saw (target B is written only when a squadmate saw one within 10 s
        # and it is not the threat of the hold; when it is the threat of the hold, A stands for it).
        mate_t = []
        for h in group:
            s = h['S']['e']
            if float(s[25]) > 10:
                continue
            t = h['T'].get(('e', 'B'))
            if t is None:
                a = h['T'].get(('e', 'A'))
                t = a if a is not None and a[2] == s[26] else None
            if t is not None:
                mate_t.append(t)
        if mate_t:
            err = [float(t[10]) for t in mate_t if float(t[10]) >= 0]
            out(f'     the enemy a squadmate saw within 10 s ({len(mate_t)}): his group knows him {pct(sum(t[5] == "1" for t in mate_t), len(mate_t))}, he does {pct(sum(t[6] == "1" for t in mate_t), len(mate_t))}; the mod\'s anchor takes the place {pct(sum(t[11] == "anchor" for t in mate_t), len(mate_t))}; his place for him is off by a median of {med(err)} m, within 5 m {pct(sum(e <= 5 for e in err), len(err))}, within 15 m {pct(sum(e <= 15 for e in err), len(err))}')
        side = [s for s in S if float(s[27]) <= 10 and float(s[25]) > 10]
        if side:
            err = [float(s[30]) for s in side if float(s[30]) >= 0]
            out(f'     where only another squad saw an enemy within 10 s ({len(side)}): his group knows that enemy {pct(sum(s[29] == "1" for s in side), len(side))}; his place for him is off by a median of {med(err)} m, within 15 m {pct(sum(e <= 15 for e in err), len(err))}')
        for which, label in (('P', 'toward the place he takes the enemy to be'), ('T', 'toward the true place (for the record only)')):
            first, every = collections.Counter(), collections.Counter()
            counted = 0
            for h in group:
                tag = 'B' if ('e', 'B') in h['T'] else 'A'
                t = h['T'].get(('e', tag))
                if t is None:
                    first[CHOICES[6]] += 1
                    counted += 1
                    continue
                if which == 'T' and t[3] != '1':
                    continue
                counted += 1
                m = h['G'].get(('e', tag, which))
                view = float(t[14 if which == 'P' else 15]) > 0.5
                a, b = ladder(offers(m), h['R'].get((tag, which)), view)
                h['first', which] = a
                first[a] += 1
                for k in b:
                    every[k] += 1
            out(f'     {label}, {counted} holds. The first that applies: ' + '; '.join(f'{k} {first[k]} ({first[k] / counted:.0%})' for k in CHOICES if first[k]))
            out('       each on its own: ' + '; '.join(f'{k} {every[k]} ({every[k] / counted:.0%})' for k in CHOICES[:5] if every[k]))
        # What came next, from the observer's frames of the same fight.
        nxt = collections.Counter()
        moved = []
        for h in group:
            f = h.get('after')
            if not f:
                continue
            nxt['followed'] += 1
            for k in ('moved', 'saw', 'fired', 'hit', 'dead'):
                nxt[k] += bool(f[k])
            if f['moved']:
                moved.append(f['dist'])
        if nxt['followed']:
            d = nxt['followed']
            out(f'     in the next 10 s ({d} with 10 s left): moved over 3 m {pct(nxt["moved"], d)}, median {med(moved, 0)} m; got a sighting (observer) {pct(nxt["saw"], d)}; fired {pct(nxt["fired"], d)}; was hit {pct(nxt["hit"], d)}; died {pct(nxt["dead"], d)}')
            for name, keys in (('a view from here, an edge or an unseen way', CHOICES[:4]), ('a short rush only, or none of these', CHOICES[4:6])):
                part = [h['after'] for h in group if h.get('after') and h.get(('first', 'P')) in keys]
                if part:
                    out(f'       where the place offered {name} ({len(part)}): moved over 3 m {pct(sum(f["moved"] for f in part), len(part))}; got a sighting {pct(sum(f["saw"] for f in part), len(part))}; was hit {pct(sum(f["hit"] for f in part), len(part))}')


def follow(run):
    """What each hold's soldier did in the 10 s after it ended, from the observer's records in the same log."""
    m = run['fight']
    if not m:
        return
    for h in run['holds'].values():
        e, s = h.get('end'), h['S'].get('e') or h['S'].get('s')
        if not e or not s:
            continue
        uid, t1 = int(s[3]), e['t']
        fr = m['frames'].get(uid)
        if not fr:
            continue
        t0 = t1 - float(s[4])
        h['observer_saw'] = any(f[14] for t, f in fr if t0 <= t <= t1 and f[11])
        if t1 + 10 > m['window']:
            continue
        at = held_holds.at(fr, t1)[1]
        after = [f for t, f in fr if t1 < t <= t1 + 10 and f[11]]
        far = max((held_holds.dist((at[1], at[2]), (f[1], f[2])) for f in after), default=0)
        evs = m['events'].get(uid, ())
        h['after'] = dict(moved=far > 3, dist=far, saw=any(f[14] for f in after),
                          fired=any(k == 'shot' and t1 < t <= t1 + 10 for t, k, d in evs),
                          hit=any(t1 < t <= t1 + 10 for t in m['taken'].get(uid, ())),
                          dead=any(k == 'kill' and t1 < t <= t1 + 10 for t, k, d in evs))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('dirs', nargs='+', type=Path)
    ap.add_argument('--glob', default='*-s*.log')
    ap.add_argument('--list', type=int, default=0, help='print this many holds with their place in words')
    args = ap.parse_args()
    scenes = collections.defaultdict(list)
    for d in args.dirs:
        for log in sorted(d.rglob(args.glob)):
            run = load(log)
            if run is None:
                continue
            run['log'] = str(log.relative_to(d.parent))
            follow(run)
            for n, h in run['holds'].items():
                h['log'], h['n'] = run['log'], n
            scenes[f'{run["world"]} {run["scene"]}'].append(run)
    out = print
    for scene, runs in sorted(scenes.items()):
        holds = [h for r in runs for h in r['holds'].values() if 's' in h['S']]
        objects_of = {r['log']: r['objects'] for r in runs}
        cost = [float(r['cost']['ms']) / 1000 for r in runs]
        out(f'\n== {scene}: {len(runs)} fights, {len(holds)} holds, {len(holds) / len(runs):.1f} a fight; the dry run took {statistics.mean(cost):.1f} s of a fight on average, longest single measurement {max(float(r["cost"]["longest"]) for r in runs):.0f} ms')
        place_table(out, holds, objects_of, 'the place at the start of a hold, toward the threat of the hold as he perceives it')
        blind_table(out, holds, 'the end of a hold', len(runs))
        if args.list:
            out('\n   log, hold, soldier, time, how it ended, place toward the perceived threat')
            for h in holds[:args.list]:
                m = h['G'].get(('s', 'A', 'P'))
                out(f'   {h["log"]} {h["n"]} {h["S"]["s"][3]} {h["S"]["s"][2]} {how_ended(h)}: {rp.describe(m) if m else "no place"}')


if __name__ == '__main__':
    main()
