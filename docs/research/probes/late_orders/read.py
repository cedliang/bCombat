#!/usr/bin/env python3
"""Read the late orders probe and the hand-back trace from saved RPT logs.

    python3 -I docs/research/probes/late_orders/read.py tmp/lo/*.rpt            # one line per lane, then totals
    python3 -I docs/research/probes/late_orders/read.py tmp/lo/p1.rpt --trace 0_3  # one lane's trace on both machines
    python3 -I docs/research/probes/late_orders/read.py tmp/lo/hl*.rpt --fixture   # test_hc_locality's own hand-backs
    python3 -I docs/research/probes/late_orders/read.py tmp/lo/hl*.rpt --why       # per lane: what held him, and where
    python3 -I docs/research/probes/late_orders/read.py tmp/lo/*.rpt --attack      # test_zz_attack_stop: per way
    python3 -I docs/research/probes/late_orders/read.py tmp/lo/a.rpt --attack --trace 1_2  # one attack lane's trace

Standard library only. Lines come from test_zz_late_order.sqf ("[zz late] ..."), test_zz_attack_stop.sqf
("[zz attackstop] ...") and expiry_fixture.sqf ("[expiry transfer] ...").
"""
import argparse
import collections
import re
import sys

LANE = re.compile(r'\[zz late\] lane (\S+) bcombat=(\w+) dwell=(\S+?(?: (?:local|stay|noenemy|noreveal))*) ready=(\w+) review=(.*?) sent=(\S*) marks=(\[.*?\]\]) '
                  r'atOrder=(\[.*?\]) setOff=(\S+) within49=(\S+) stillMax=(\S+) fixture=(\w+) end=(.*)$')
ATTACK = re.compile(r'\[zz attackstop\] round=(\d+) lane=(\d+) way=(\w+) attack=(\w+) running=(\w+) at=(\[.*?\]) reached=(\S+) '
                    r'left3=(\S+) end=(\[.*?\]) log=(.*)$')
ATTACK_PART = re.compile(r'\[zz attackstop\] trace (\S+) (\d+)/(\d+): (.*)$')
PART = re.compile(r'\[(zz late|expiry transfer)\] (server|hc|headless client|round trip)\s?(\S*) (\d+)/(\d+): (.*)$')


def parts(path):
    """Reassemble the numbered parts of each traced log: {(kind, machine, tag, occurrence): text}."""
    out = {}
    seen = collections.Counter()
    pending = {}
    with open(path, errors='replace') as fh:
        for line in fh:
            m = PART.search(line.rstrip('\n'))
            if not m:
                continue
            kind, machine, tag, i, n, text = m.groups()
            key = (kind, machine, tag)
            if int(i) == 1:
                seen[key] += 1
                pending[key] = []
            pending.setdefault(key, []).append(text)
            if int(i) == int(n):
                out[key + (seen[key],)] = ''.join(pending.pop(key))
    return out


def events(text):
    """Split 't key value; ...' into [(t, key, value)]."""
    res = []
    for item in text.split('; '):
        bits = item.split(' ', 2)
        if len(bits) == 3:
            try:
                res.append((float(bits[0]), bits[1], bits[2]))
            except ValueError:
                pass
    return res


def lanes(paths):
    rows = []
    for path in paths:
        with open(path, errors='replace') as fh:
            for line in fh:
                m = LANE.search(line.rstrip('\n'))
                if m:
                    rows.append((path,) + m.groups())
    return rows


def windows(evs, key, on_value, off_value):
    """[(start, end)] spans where key held on_value; end None if still on."""
    res, start = [], None
    for t, k, v in evs:
        if k != key:
            continue
        if v == on_value and start is None:
            start = t
        elif v == off_value and start is not None:
            res.append((start, t))
            start = None
    if start is not None:
        res.append((start, None))
    return res


def why(paths):
    """Per lane: when the group came back, forced stops on each machine, when the order was planned, shots."""
    def fmt(spans):
        return ','.join(f'{a:.1f}-{"" if b is None else f"{b:.1f}"}' for a, b in spans) or '-'
    print('lane  case                  back  unit  detect hc-stops        server-stops    planned  setOff  shots(hc/srv)  fixture  fps(hc/srv)')
    agg = collections.defaultdict(lambda: collections.Counter())
    cross = collections.Counter()
    for path in paths:
        tr = parts(path)
        for r in lanes([path]):
            _, tag, on, dwell, ready, review, sent, marks, at, setoff, within, still, verdict, end = r
            m = dict(re.findall(r'\["(\w+)",([\d.]+)\]', marks))
            back = float(m.get('back', 'nan'))
            srv = events(tr.get(('zz late', 'server', tag, 1), ''))
            hc = events(tr.get(('zz late', 'hc', tag, 1), ''))
            planned = next((t for t, k, v in srv if k == 'D' and 'LEADER PLANNED' in v and t >= back - 0.5), None)
            # The soldier local on the server again (the group can come back first), and the headless client's danger FSM
            # taking an "enemy detected" before the group was asked back (cause 0, its Signal_enemy state).
            unit = next((t for t, k, v in srv if k == 'L' and v == '[true,true]' and t > 0.01), None)
            ask = float(m.get('return', 'nan'))
            detect = next((t for t, k, v in hc if k == 'Z' and v == 'signal' and t <= ask + 0.1), None)
            hs = windows(hc, 'S', '0', '-1')
            ss = windows(srv, 'S', '0', '-1')
            def shots(evs):
                last, n = None, 0
                for t, k, v in evs:
                    if k == 'M':
                        try:
                            x = int(float(v))
                        except ValueError:
                            continue
                        if last is not None and x < last:
                            n += last - x
                        last = x
                return n
            def fps(evs):
                vals = []
                for t, k, v in evs:
                    bits = v.strip('[]').split(',')
                    if k == 'p' and len(bits) >= 4:
                        try:
                            vals.append(float(bits[3]))
                        except ValueError:
                            pass
                vals.sort()
                return '-' if not vals else f'{vals[len(vals) // 2]:.0f}'
            case = f'on={on[0]} {dwell}'
            print(f'{tag:5} {case:21} {back:5.1f} {"-" if unit is None else f"{unit:5.1f}":5} {"-" if detect is None else f"{detect:4.2f}":6} {fmt(hs):15} {fmt(ss):15} {"-" if planned is None else f"{planned:5.2f}":7}  {setoff:6} {shots(hc):>4}/{shots(srv):<4}      {verdict:5}    {fps(hc)}/{fps(srv)}')
            a = agg[case]
            a['n'] += 1
            a['fail'] += verdict == 'false'
            a['slow back'] += back > 1
            a['hc stop'] += bool(hs)
            a['server stop after order'] += any(b is None or b > back for a2, b in ss)
            a['set off > 5 s'] += float(setoff) > 5 or float(setoff) < 0
            if ask <= 0.5:
                cross[(detect is not None, unit is None or unit - ask > 5)] += 1
    print()
    for case, a in sorted(agg.items()):
        print(f'{case:21} ' + ', '.join(f'{k} {v}/{a["n"]}' for k, v in a.items() if k != 'n'))
    if cross:
        print()
        for d in (True, False):
            n = cross[(d, True)] + cross[(d, False)]
            print(f'group asked back at once, {"an" if d else "no"} enemy detected on the headless client by then: '
                  f'soldier back more than 5 s later {cross[(d, True)]}/{n}')
    return 0


def attack(paths, trace=None):
    """test_zz_attack_stop: one line per lane, then per way how often the moveTo ran on to the spot."""
    totals = collections.defaultdict(lambda: [0, 0, []])
    for path in paths:
        pending = {}
        with open(path, errors='replace') as fh:
            for line in fh:
                line = line.rstrip('\n')
                m = ATTACK.search(line)
                if m:
                    rnd, lane, way, att, run, at, reached, left3, end, log = m.groups()
                    if trace is None:
                        print(f'{path.split("/")[-1]:14} {rnd}_{lane} {way:10} attack={att:5} running={run:5} at={at:60} '
                              f'reached={reached:5} left3={left3:5} end={end} log={log}')
                    if run == 'true':
                        t = totals[way]
                        t[0] += 1
                        t[1] += reached == 'true'
                        t[2].append(float(left3))
                    continue
                m = ATTACK_PART.search(line)
                if m and trace is not None and m.group(1) == trace:
                    tag, i, n, text = m.groups()
                    pending.setdefault(tag, []).append(text)
                    if i == n:
                        print(f'== {path} {tag}')
                        print('  ' + ''.join(pending.pop(tag)).replace('],[', ']\n  ['))
    if trace is None:
        print()
        for way, (n, reached, left) in sorted(totals.items()):
            left.sort()
            print(f'{way:10}: ran on to the spot {reached}/{n} valid lanes; metres left after 3 s {left}')
    return 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('logs', nargs='+')
    ap.add_argument('--trace', help='lane tag (round_lane) whose trace to print')
    ap.add_argument('--fixture', action='store_true', help="print test_hc_locality's own hand-back traces")
    ap.add_argument('--attack', action='store_true', help='read test_zz_attack_stop instead')
    ap.add_argument('--why', action='store_true', help='per lane: return delay, forced stops on each machine, plan, shots')
    args = ap.parse_args()

    if args.attack:
        return attack(args.logs, args.trace)
    if args.why:
        return why(args.logs)

    if args.fixture:
        for path in args.logs:
            for key, text in parts(path).items():
                if key[0] == 'expiry transfer':
                    print(f'== {path} {key[1]} #{key[3]}')
                    for t, k, v in events(text) if key[1] != 'round trip' else []:
                        print(f'  {t:7.2f} {k} {v}')
                    if key[1] == 'round trip':
                        print('  ' + text)
        return 0

    if args.trace:
        for path in args.logs:
            for key, text in parts(path).items():
                if key[0] == 'zz late' and key[2] == args.trace:
                    print(f'== {path} {key[1]}')
                    for t, k, v in events(text):
                        print(f'  {t:7.2f} {k} {v}')
        return 0

    rows = lanes(args.logs)
    totals = collections.defaultdict(lambda: [0, 0, 0])
    for r in rows:
        path, tag, on, dwell, ready, review, sent, marks, at, setoff, within, still, verdict, end = r
        print(f'{path.split("/")[-1]:14} {tag:5} bcombat={on:5} dwell={dwell:8} ready={ready:5} at={at:52} '
              f'setOff={setoff:5} within49={within:5} stillMax={still:5} fixture={verdict:5} marks={marks}')
        t = totals[(on, dwell)]
        t[0] += 1
        t[1] += verdict == 'false'
        t[2] += float(still) >= 5
    print()
    for (on, dwell), (n, fail, still) in sorted(totals.items()):
        print(f'bcombat={on:5} dwell={dwell:8}: fixture check failed {fail}/{n}, stood 5 s or more with MOVE {still}/{n}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
