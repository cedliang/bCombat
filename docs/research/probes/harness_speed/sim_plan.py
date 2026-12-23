"""Simulate shard plans: makespan under list scheduling at a given concurrency.

usage: python3 -I sim_plan.py, from the main checkout, or with HISTORY set to a history.jsonl."""
import json, os, sys, statistics as st, heapq
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[4] / 'tools'))
import run_tests as rt
H = os.environ.get('HISTORY', '.claude/worktrees/agent-a4cff2e9ebb371e0b/.hemttout/test/history.jsonl')
recs = [json.loads(l) for l in open(H)]
by = {}
for r in recs:
    if r.get('verdict') == 'pass' and r.get('seconds') is not None and not r.get('filter'):
        by.setdefault(r['test'], []).append(r['seconds'])
W = {t: st.median(v) for t, v in by.items()}
reg = rt.parse_registered_tests()
BOOT, HCB = 9.0, 4.0

def plan(S, Hn):
    hc = [t for t in rt.HC_TESTS if t in reg]
    shards = [[[], 0.0, i < Hn] for i in range(S)]
    for t in sorted(hc, key=lambda t: -W.get(t, 5)):
        b = min(range(Hn), key=lambda i: shards[i][1])
        shards[b][0].append(t); shards[b][1] += W.get(t, 5)
    for i in range(Hn): shards[i][1] += HCB
    for t in sorted([t for t in reg if t not in hc], key=lambda t: (-W.get(t, 5), reg.index(t))):
        b = min(range(S), key=lambda i: shards[i][1])
        shards[b][0].append(t); shards[b][1] += W.get(t, 5)
    return shards

def makespan(loads, J):
    # launch in descending load, J at a time
    free = [0.0] * J
    for l in sorted(loads, reverse=True):
        s = heapq.heappop(free); heapq.heappush(free, s + BOOT + l)
    return max(free)

if __name__ == '__main__':
    tot = sum(W.get(t, 5) for t in reg)
    print('total', round(tot))
    # default: partition_tests at J shards, 1 HC shard
    for J in (4, 7, 18):
        sh = rt.partition_tests(reg, J, enable_hc=True, weights=W)
        print(f'default -j {J}: shards {len(sh)} max load {max(s.est_weight for s in sh):.0f} makespan {makespan([s.est_weight for s in sh], J):.0f}')
    for S, Hn in ((4, 2), (4, 3), (6, 2), (6, 3), (8, 2), (8, 3), (10, 3), (12, 3)):
        p = plan(S, Hn)
        loads = [x[1] for x in p]
        print(f'S={S} H={Hn}: max {max(loads):.0f} min {min(loads):.0f}', ' '.join(f'-j{J}={makespan(loads, J):.0f}' for J in (4, 7, 18)),
              'HC:', [[t.replace('test_', '') for t in x[0] if t in rt.HC_TESTS] for x in p[:Hn]])
