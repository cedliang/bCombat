"""What each soldier held of the enemy in the knowledge probe (knowledge.sqf), and when.

    python3 -I read_knowledge.py DIR [DIR ...] [--raw]

DIR holds the logs of run.py for knowledge.sqf. Missions with the same options are read together; a time is the
median over them with the lowest and highest in brackets, "never" when no mission showed it.

The scene: the spotter S1 gets a line to the enemy at 0 s and loses it at 40 s. The enemy is set down 20 m to the
east at 60 s, unseen. M1 (10 m off) and M2 (150 m off) are in the spotter's squad, N1 and N2 in another squad 30 m
off, F1 in a third 300 m off, V1 in a fourth 1000 m off; all of them behind walls throughout.

Columns:
  list     the enemy is in the soldier's `targets [true, 0]`, his list of enemies. (In `targets [false, 0]` every
           soldier of the scene is listed from the start, known or not.)
  group    targetKnowledge says his group knows the enemy          unit   that he does
  about    knowsAbout of the soldier is above 0                    side   knowsAbout of his side is above 0
  saw      targetKnowledge holds a time he saw the enemy himself   danger a time the enemy endangered him
  near     nearTargets holds the enemy
  off      metres from the place targetKnowledge holds to the true one: when first held, at 39 s (still watched),
           at 59 s (19 s after the line was lost) and at 89 s (29 s after the enemy was moved 20 m)
  error    the error figure of targetKnowledge at the same four times
With --raw the raw return values logged at 5 s and 50 s of the first mission are printed.
"""
import argparse
import collections
import json
import statistics
from pathlib import Path

ROLES = ('S1', 'M1', 'M2', 'N1', 'N2', 'F1', 'V1')
FIRST = (('list', 16, lambda v: v in ('2', '3')), ('group', 5, lambda v: v == '1'), ('unit', 6, lambda v: v == '1'),
         ('about', 12, lambda v: float(v) > 0), ('side', 14, lambda v: float(v) > 0), ('saw', 7, lambda v: v != '-1'),
         ('danger', 8, lambda v: v != '-1'), ('near', 19, lambda v: v != '-1'))


def span(values, digits=1):
    values = [v for v in values if v is not None]
    if not values:
        return 'never'
    if len(values) == 1 or max(values) - min(values) < 10 ** -digits:
        return f'{statistics.median(values):.{digits}f}'
    return f'{statistics.median(values):.{digits}f} [{min(values):.{digits}f} to {max(values):.{digits}f}]'


def load(path):
    lines = path.read_text(errors='replace').splitlines()
    meta = json.loads(lines[0])
    variants, rows, raw, shots, client, clock = {}, collections.defaultdict(list), [], collections.defaultdict(list), '', []
    for line in lines[1:]:
        i = line.find('[HP] ')
        if i < 0:
            continue
        tag, text = line[i + 5], line[i + 7:].rstrip('"')
        p = text.split('|')
        if tag == 'K' and len(p) >= 23:
            rows[int(p[0]), p[1], p[2]].append(p)
        elif tag == 'V' and p[0].isdigit():
            variants[int(p[0])] = (p[1].endswith('true'), p[2].endswith('true'), p[3][5:], p[4].rsplit(' ', 1)[-1])
        elif tag == 'V':
            client = text
        elif tag == 'F':
            raw.append(text)
        elif tag == 'X':
            shots[int(p[0]), p[1]].append(float(p[2]))
        elif tag == 'Y':
            clock.append(float(p[0]))
    # The client's lines carry the client's mission time: put them on the server's.
    ahead = statistics.median(clock) if clock else 0.0
    for key, lines_ in rows.items():
        if key[2] in 'Hh' and ahead:
            for p in lines_:
                p[3] = f'{float(p[3]) + ahead:.2f}'
    arm = 'quiet'
    for part in meta['set'].split(';'):
        if part.startswith('HP_arm='):
            arm = part.split('=')[1].strip('"')
    role = ''
    for part in meta['set'].split(';'):
        if part.startswith('HP_hcRole='):
            role = part.split('=')[1].strip('"')
    return dict(meta=meta, arm=arm, hc=role if meta['hc'] else '', plain=meta['plain'], variants=variants, rows=rows, raw=raw, shots=shots, client=client, ok=meta.get('ok'),
                ahead=ahead if clock else None, spread=(max(clock) - min(clock)) if clock else None)


def at(rows, t, col):
    """The value of a column at the last sample at or before t."""
    best = None
    for p in rows:
        if float(p[3]) > t:
            break
        best = p[col]
    return best


def first(rows, col, test, after=-1e9):
    for p in rows:
        if float(p[3]) >= after and test(p[col]):
            return float(p[3])
    return None


def lost(rows, col, test):
    """The first time a column stops passing after it has passed, and whether it passed again later."""
    seen, gone = False, None
    for p in rows:
        ok = test(p[col])
        if ok and gone is None:
            seen = True
        elif seen and not ok and gone is None:
            gone = float(p[3])
    return gone


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('dirs', nargs='+', type=Path)
    ap.add_argument('--raw', action='store_true')
    args = ap.parse_args()
    groups = collections.defaultdict(list)
    for d in args.dirs:
        for path in sorted(d.rglob('knowledge-*.rpt')):
            run = load(path)
            groups[run['arm'], run['plain'], run['hc']].append(run)
    for (arm, plain, hc), runs in sorted(groups.items()):
        ok = sum(bool(r['ok']) for r in runs)
        print(f'\n== {arm}, {"plain Arma" if plain else "with the mod"}, {("squad of " + {"near": "N1 and N2", "spot": "the spotter"}[hc] + " on a Headless Client") if hc else "server only"}: {len(runs)} missions, {ok} passed, engine build {runs[0]["meta"].get("build", "?")[:8] if not plain else "no mod"}')
        if hc:
            print("   the server's mission time less the client's, a mission (its spread within the mission): " + ', '.join('not measured' if r['ahead'] is None else f'{r["ahead"]:.2f} s ({r["spread"]:.2f})' for r in runs) + "; the client's times below are put on the server's clock")
        variants = runs[0]['variants']
        for v, (leads, radio, fire, leader) in sorted(variants.items()):
            print(f'\n   the spotter {"leads his squad" if leads else "is a subordinate (M1 leads)"}, {"radios" if radio else "no radios"}' + (f', the {fire} fires' if fire else ''))
            if fire:
                shots = [min(r['shots'].get((v, 'S1' if fire == 'spotter' else 'E'), [None]) or [None]) for r in runs]
                count = [len(r['shots'].get((v, 'S1' if fire == 'spotter' else 'E'), [])) for r in runs]
                print(f'     first shot at {span(shots)} s, {span(count, 0)} shots a mission')
            machines = sorted({k[2] for r in runs for k in r['rows'] if k[0] == v})
            for machine in machines:
                if len(machines) > 1:
                    print('     read ' + {'S': 'on the server, which owns the soldier', 'H': 'on the client, which owns the soldier', 's': 'on the server, the soldier is the client\'s', 'h': 'on the client, the soldier is the server\'s'}[machine])
                print(f'     {"":4s}' + ''.join(f'{name:>22s}' for name, _, _ in FIRST) + f'{"off: first, 39, 59, 89 s":>36s}{"error: first, 39, 59, 89 s":>40s}')
                for role in ROLES:
                    sets = [r['rows'].get((v, role, machine)) for r in runs]
                    sets = [s for s in sets if s]
                    if not sets:
                        continue
                    cells = ''.join(f'{span([first(s, col, test) for s in sets]):>22s}' for name, col, test in FIRST)
                    held = [first(s, 5, lambda x: x == '1') for s in sets]
                    off, err = [], []
                    for t in ('first', 39, 59.5, 89):
                        vals, errs = [], []
                        for s, h in zip(sets, held):
                            if h is None:
                                continue
                            when = h if t == 'first' else t
                            a, e, g, u = at(s, when, 11), at(s, when, 10), at(s, when, 5), at(s, when, 6)
                            if a not in (None, '-1') and (g == '1' or u == '1'):
                                vals.append(float(a))
                                errs.append(float(e))
                        off.append(span(vals) if vals else '-')
                        err.append(span(errs, 2) if errs else '-')
                    print(f'     {role:4s}{cells}{", ".join(off):>36s}{", ".join(err):>40s}')
            # How long after the screen came back at 40 s the spotter's own sight time was still renewed, and what
            # knowsAbout reads.
            own = [r['rows'].get((v, 'S1', 'H' if r['hc'] == 'spot' else 'S')) for r in runs]
            renewed = []
            for rows_ in own:
                for p in rows_ or ():
                    if float(p[3]) > 52 and p[7] != '-1':
                        renewed.append(float(p[3]) - float(p[7]) - 40)
                        break
            about = []
            for role in ('S1', 'M1', 'N1'):
                vals = [at(r['rows'].get((v, role, m)) or [], t, 12) for r in runs for m in 'SH' for t in (39, 89) if r['rows'].get((v, role, m))]
                vals = sorted({float(x) for x in vals if x is not None})
                about.append(f'{role} {" to ".join(f"{x:g}" for x in ([vals[0], vals[-1]] if len(vals) > 1 else vals))}')
            print(f'     the spotter\'s own sight time was last renewed {span(renewed, 2)} s after his screen came back; knowsAbout at 39 and 89 s: ' + ', '.join(about))
            if arm == 'expiry':
                print('     when it was given up (seconds; "kept" if still held at the end of 420 s):')
                for role in ROLES:
                    sets = [r['rows'].get((v, role, machines[0] if len(machines) == 1 else 'S')) for r in runs]
                    sets = [s for s in sets if s]
                    if not sets or all(first(s, 5, lambda x: x == '1') is None for s in sets):
                        continue
                    bits = []
                    for name, col, test in FIRST[:5] + (FIRST[7],):
                        gone = [lost(s, col, test) for s in sets]
                        bits.append(f'{name} {span(gone) if any(g is not None for g in gone) else "kept"}')
                    about = [at(s, t, 12) for s in sets for t in (100, 200, 300, 419)]
                    print(f'     {role:4s}' + ', '.join(bits) + '; knowsAbout at 100, 200, 300, 419 s: ' + ', '.join(about[:4]) + '; error figure at 419 s: ' + str(at(sets[0], 419, 10)) + ', place off ' + str(at(sets[0], 419, 11)) + ' m')
        if args.raw and runs[0]['raw']:
            print('\n   raw return values, first mission:')
            for text in runs[0]['raw']:
                if text.startswith('0|'):
                    print('     ' + text[:900])


if __name__ == '__main__':
    main()
