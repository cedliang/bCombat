"""State changes of one bench_lean lane: python3 analysis/poll.py <log> <scenario> <trial>"""
import re, sys
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from sqfrows import parse
log, scen, trial = sys.argv[1], sys.argv[2], int(sys.argv[3])
prev = None
for line in open(log, errors="replace"):
    for tag in ("[lean poll] ", "[lean shot] ", "[lean link] ", "[lean journal] "):
        i = line.find(tag)
        if i < 0: continue
        body = line[i + len(tag):].rstrip().rstrip('"')
        try: row = parse(body.replace('""', '"'))
        except Exception as e: continue
        if row[0] != scen or row[1] != trial: continue
        if tag == "[lean poll] ":
            _, _, role, t, p, st, body3, fresh, speed, cmd, stop, task, lvl, ini, anim, peek = row
            key = (st, cmd, stop, task, anim, peek, str(ini), body3 >= 2)
            if key != prev:
                print("%6.2f x=%.2f %s screen=%s fresh=%s v=%.2f %s stop=%s task=%s lvl=%s ini=%s anim=%s peek=%s" % (t, p[0], st, body3, fresh, speed, cmd, stop, task.replace("bcombat_fnc_",""), lvl, ini, anim, peek))
                prev = key
        else:
            print(tag.strip(), str(row)[:300])
