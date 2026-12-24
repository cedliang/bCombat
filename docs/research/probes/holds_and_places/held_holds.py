"""Holds in cover in teamfight logs already held: who was blind, for how long, how it ended and what came next.

    python3 -I held_holds.py DIR [DIR ...] [--glob 'base-s*.log'] [--json OUT] [--list N]

DIR is searched for worker logs of `tools/run_tests.py ab` teamfight runs (observer version 2). Reads only.

A hold runs from the owner log's "cover holding" to the same soldier's next "cover released" (its reason is why it
ended), "cover departed" (he left the held place under an order that is not bCombat's), a new cover request (the hold
was replaced), his death or the end of the fight. Times are the owner log's; positions and sight come from the
observer's frames, one about every 1.3 s.

Sight of his own is the observer's confirmed sighting (frame field 14): his targetKnowledge says he saw the enemy
himself within 3 s, the reported place is within 5 m of the truth and the observer's own visibility check passes.
A shot logged with that flag counts too. The soldier's own clocks are not in these logs: the exit rule reads
targetKnowledge (seen or endangered within 10 s), which can be fresher than this.

A rise to shoot is not a record of its own here: the frame's task code reads "hold" for the whole hold, so a rise
shows only as a frame at which a soldier who knelt or lay earlier in the hold is standing. Frames are about 1.3 s
apart and the last frames of a hold can show him standing because he is already leaving, so read it as an upper bound.

"A line as he is" is frame field 13, observer truth: one of the three nearest living enemies within 300 m is in view
from his eyes at that frame. What a rise, a step or a short move would have shown is not in these logs.
"""
import argparse
import collections
import json
import math
import statistics
from pathlib import Path


def records(text, tag):
    mark = f'[BTF_{tag}] '
    for line in text.splitlines():
        if mark in line:
            raw = line.split(mark, 1)[1]
            yield json.loads(raw[:raw.rfind(']') + 1].replace('""', '"'))


def dist(a, b):
    return math.hypot(a[0] - b[0], a[1] - b[1])


def load(path):
    text = path.read_text(errors='replace')
    meta = next(records(text, 'META'), None)
    if not meta or meta[3] != 'full' or len(meta) < 8 or meta[7] < 2:
        return None
    exact = {}
    for sec, t, *_ in records(text, 'LEAD'):
        exact.setdefault(sec, t)
    squad = {}
    frames = collections.defaultdict(list)          # uid -> [(t, tuple)]
    for sec, sq, tuples in records(text, 'TICK'):
        t = exact.get(sec, float(sec))
        for u in tuples:
            squad[u[0]] = sq
            frames[u[0]].append((t, u))
    events = collections.defaultdict(list)          # uid -> [(t, kind, data)]
    taken = collections.defaultdict(list)           # uid -> times he was hit
    end = 0
    for t, kind, uid, data in records(text, 'EVT'):
        end = max(end, t)
        if kind == 'hit':
            taken[data[0]].append(t)
        if uid >= 0:
            events[uid].append((t, kind, data))
    for v in events.values():
        v.sort(key=lambda e: e[0])
    return dict(scene=meta[0], window=meta[4], squad=squad, frames=frames, events=events, taken=taken)


def at(frames, t):
    """The last frame at or before t, else the first."""
    best = frames[0]
    for f in frames:
        if f[0] > t:
            break
        best = f
    return best


def holds_of(m):
    out = []
    for uid, evs in m['events'].items():
        fr = m['frames'].get(uid)
        if not fr:
            continue
        for i, (t0, kind, data) in enumerate(evs):
            if kind != 'own' or data[0] != 'cover' or data[1] != 'holding':
                continue
            how, why, t1 = 'open', 'fight over', m['window']
            for t, k, d in evs[i + 1:]:
                if k == 'kill':
                    how, why, t1 = 'dead', 'dead', t
                elif k == 'own' and d[0] == 'cover' and d[1] == 'released':
                    how, why, t1 = 'released', d[3], t
                elif k == 'own' and d[0] == 'cover' and d[1] == 'departed':
                    how, why, t1 = 'departed', 'left under another order', t
                elif k == 'own' and d[0] == 'cover' and d[1] in ('requested', 'moving', 'holding'):
                    how, why, t1 = 'replaced', 'new cover request', t
                else:
                    continue
                break
            inside = [f for f in fr if t0 <= f[0] <= t1 and f[1][11]]
            if not inside:
                inside = [at(fr, t0)]
            place = (inside[0][1][1], inside[0][1][2])
            shots = [(t, d) for t, k, d in evs if k == 'shot' and t0 <= t <= t1]
            saw = [f[0] for f in inside if f[1][14]] + [t for t, d in shots if d[3]]
            mates = [u for u, s in m['squad'].items() if s == m['squad'][uid] and u != uid]
            side = [u for u in m['squad'] if (u < 24) == (uid < 24) and u != uid and u not in mates]

            def sees(group, t, back):
                for u in group:
                    for ft, f in m['frames'].get(u, ()):
                        if t - back <= ft <= t + 0.01 and f[11] and f[14]:
                            return True
                return False

            blind_frames = [f for f in inside if not f[1][14]]
            h = dict(uid=uid, attacker=uid < 24, leader=uid % 8 == 0, t0=t0, t1=t1, length=t1 - t0, how=how, why=why,
                     trigger=data[2], place=place, frames=len(inside), saw=bool(saw),
                     first_saw=(min(saw) - t0) if saw else None,
                     blind_s=blind_seconds(inside, t0, t1), fired=len(shots), fired_blind=sum(1 for _, d in shots if not d[3]),
                     stance=collections.Counter(f[1][5] for f in inside).most_common(1)[0][0],
                     screened=sum(f[1][12] >= 2 for f in inside) / len(inside),
                     line=sum(bool(f[1][13]) for f in blind_frames) / len(blind_frames) if blind_frames else None,
                     point=sum(bool(f[1][15]) for f in blind_frames) / len(blind_frames) if blind_frames else None,
                     mate=sum(sees(mates, f[0], 0.7) for f in blind_frames) / len(blind_frames) if blind_frames else None,
                     side=sum(sees(side, f[0], 0.7) for f in blind_frames) / len(blind_frames) if blind_frames else None,
                     rose=rose(inside))
            if how in ('released', 'departed', 'replaced'):
                h['mate_at_end'] = sees(mates, t1, 3)
                h['mate_10'] = sees(mates, t1, 10)
                h['side_at_end'] = sees(side, t1, 3)
                h['point_at_end'] = bool(at(fr, t1)[1][15])
                after = [f for f in fr if t1 < f[0] <= t1 + 10]
                full = t1 + 10 <= m['window']
                h['followed'] = full
                h['moved'] = max((dist(place, (f[1][1], f[1][2])) for f in after if f[1][11]), default=0)
                h['hit_after'] = any(t1 < t <= t1 + 10 for t in m['taken'].get(uid, ()))
                h['dead_after'] = any(k == 'kill' and t1 < t <= t1 + 10 for t, k, d in evs)
                h['saw_after'] = any(f[1][14] for f in after if f[1][11])
                h['line_after'] = any(f[1][13] for f in after if f[1][11])
                h['fired_after'] = any(k == 'shot' and t1 < t <= t1 + 10 for t, k, d in evs)
                nxt = next(((t, k, d) for t, k, d in evs if t > t1 and k == 'own' and d[0] == 'cover' and d[1] == 'holding'), None)
                if nxt:
                    f = at(fr, nxt[0] + 0.7)
                    h['next_gap'] = nxt[0] - t1
                    h['next_dist'] = dist(place, (f[1][1], f[1][2]))
            out.append(h)
    return out


def rose(inside):
    """Whether a frame shows him standing after an earlier frame of the hold showed him kneeling or lying."""
    low = False
    for _, f in inside:
        if f[5] in (1, 2):
            low = True
        elif f[5] == 0 and low:
            return True
    return False


def blind_seconds(inside, t0, t1):
    """Seconds of the hold spent after the last confirmed sighting so far, by frames."""
    total, last = 0.0, t0
    for t, f in inside:
        if not f[14]:
            total += t - last
        last = t
    if inside and not inside[-1][1][14]:
        total += t1 - last
    return max(total, 0.0)


def pct(n, d):
    return f'{n} of {d} ({n / d:.0%})' if d else f'{n} of 0'


def q(values, p):
    values = sorted(values)
    return values[min(len(values) - 1, int(p * len(values)))] if values else float('nan')


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('dirs', nargs='+', type=Path)
    ap.add_argument('--glob', default='base-s*.log')
    ap.add_argument('--json', type=Path)
    ap.add_argument('--list', type=int, default=0, help='print this many blind holds that ended as "threat lost"')
    args = ap.parse_args()
    scenes = collections.defaultdict(list)
    fights = collections.Counter()
    for d in args.dirs:
        for log in sorted(d.rglob(args.glob)):
            m = load(log)
            if m is None:
                continue
            scene = m['scene'].rsplit('_', 1)[0]
            fights[scene] += 1
            for h in holds_of(m):
                h['log'] = str(log.relative_to(d))
                scenes[scene].append(h)
    everything = [h for hs in scenes.values() for h in hs]
    print(f'{sum(fights.values())} fights: ' + ', '.join(f'{k} {v}' for k, v in sorted(fights.items())))
    for scene, hs in list(sorted(scenes.items())) + [('all scenes', everything)]:
        n = fights[scene] if scene in fights else sum(fights.values())
        blind = [h for h in hs if not h['saw']]
        seen = [h for h in hs if h['saw']]
        print(f'\n== {scene}: {len(hs)} holds in {n} fights, {len(hs) / n:.1f} a fight, by {len({(h["log"], h["uid"]) for h in hs})} soldiers of {n * 48}')
        print(f'   no sighting of his own during the hold: {pct(len(blind), len(hs))}; attackers {pct(sum(h["attacker"] for h in blind), sum(h["attacker"] for h in hs))}, defenders {pct(sum(not h["attacker"] for h in blind), sum(not h["attacker"] for h in hs))}')
        print(f'   length of a hold, s: median {statistics.median(h["length"] for h in hs):.1f}, quartiles {q([h["length"] for h in hs], .25):.1f} to {q([h["length"] for h in hs], .75):.1f}, 90th {q([h["length"] for h in hs], .9):.1f}')
        print(f'   blind holds: median {statistics.median(h["length"] for h in blind):.1f} s, 90th {q([h["length"] for h in blind], .9):.1f} s; with a sighting: median {statistics.median(h["length"] for h in seen):.1f} s, first sighting after {statistics.median(h["first_saw"] for h in seen):.1f} s, blind for {statistics.median(h["blind_s"] for h in seen):.1f} s of it')
        held = sum(h['length'] for h in hs)
        print(f'   held seconds: {held / n:.0f} a fight, {sum(h["blind_s"] for h in hs) / held:.0%} of them without a sighting of his own')
        print(f'   fired during the hold: blind {pct(sum(h["fired"] > 0 for h in blind), len(blind))}, with a sighting {pct(sum(h["fired"] > 0 for h in seen), len(seen))}')
        print(f'   stood up at some frame after kneeling or lying in the hold: blind {pct(sum(h["rose"] for h in blind), len(blind))}, with a sighting {pct(sum(h["rose"] for h in seen), len(seen))}')
        print('   stance most of the hold (blind): ' + ', '.join(f'{("standing", "kneeling", "prone", "other")[k]} {v}' for k, v in sorted(collections.Counter(h['stance'] for h in blind).items())))
        fr = [h for h in blind if h['line'] is not None]
        print(f'   blind frames with a line as he is (truth): {statistics.mean(h["line"] for h in fr):.0%}; blind holds with such a line at any frame: {pct(sum(h["line"] > 0 for h in fr), len(fr))}')
        print(f'   blind frames at which he holds a place for an enemy (his own targetKnowledge): {statistics.mean(h["point"] for h in fr):.0%}')
        print(f'   blind frames at which a squadmate has a sighting of his own: {statistics.mean(h["mate"] for h in fr):.0%}; a soldier of another squad of his side: {statistics.mean(h["side"] for h in fr):.0%}; either: see the list below')
        print('\n   how the hold ended            | blind | with a sighting')
        ends = collections.Counter((h['how'] if h['how'] != 'released' else h['why'], h['saw']) for h in hs)
        for key in sorted({k for k, _ in ends}, key=lambda k: -(ends[k, False] + ends[k, True])):
            print(f'   {key:30s}| {ends[key, False]:5d} | {ends[key, True]:5d}')
        for name, group in (('blind holds that ended as "threat lost"', [h for h in blind if h['why'] == 'threat lost']),
                            ('blind holds released for any reason', [h for h in blind if h['how'] == 'released']),
                            ('holds with a sighting, released', [h for h in seen if h['how'] == 'released'])):
            if not group:
                continue
            f10 = [h for h in group if h['followed']]
            back = [h for h in f10 if 'next_dist' in h and h['next_gap'] <= 20]
            print(f'\n   {name}: {len(group)}, {len(group) / n:.1f} a fight')
            print(f'     a squadmate had a sighting of his own in the last 3 s: {pct(sum(h["mate_at_end"] for h in group), len(group))}; in the last 10 s: {pct(sum(h["mate_10"] for h in group), len(group))}; another squad of his side in the last 3 s: {pct(sum(h["side_at_end"] for h in group), len(group))}; nobody of his side: {pct(sum(not h["mate_at_end"] and not h["side_at_end"] for h in group), len(group))}')
            print(f'     he still held a place for an enemy: {pct(sum(h["point_at_end"] for h in group), len(group))}')
            print(f'     in the next 10 s (of {len(f10)} with 10 s left): moved over 3 m {pct(sum(h["moved"] > 3 for h in f10), len(f10))}, median of those {statistics.median([h["moved"] for h in f10 if h["moved"] > 3] or [0]):.0f} m; was hit {pct(sum(h["hit_after"] for h in f10), len(f10))}; died {pct(sum(h["dead_after"] for h in f10), len(f10))}; got a sighting {pct(sum(h["saw_after"] for h in f10), len(f10))}; fired {pct(sum(h["fired_after"] for h in f10), len(f10))}')
            print(f'     held again within 20 s: {pct(len(back), len(f10))}; of those within 3 m of the old place {pct(sum(h["next_dist"] <= 3 for h in back), len(back))}, within 10 m {pct(sum(h["next_dist"] <= 10 for h in back), len(back))}, median {statistics.median([h["next_dist"] for h in back] or [0]):.1f} m')
            moved = [h for h in f10 if h['moved'] > 3]
            print(f'     of the {len(moved)} who moved over 3 m: hit {pct(sum(h["hit_after"] for h in moved), len(moved))}, held again within 20 s and 3 m of the old place {pct(sum(1 for h in moved if h in back and h["next_dist"] <= 3), len(moved))}')
    if args.list:
        print('\nlog, soldier, from, to, squadmate sighting at the end, moved, next hold at')
        for h in [h for h in everything if not h['saw'] and h['why'] == 'threat lost'][:args.list]:
            print(h['log'], h['uid'], h['t0'], h['t1'], h['mate_at_end'], round(h['moved'], 1), round(h.get('next_dist', -1), 1))
    if args.json:
        args.json.write_text(json.dumps(everything))


if __name__ == '__main__':
    main()
