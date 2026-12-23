"""Shared ground in a shard plan: for each test, the earlier tests of its mission whose soldiers stood within
one 250 m cell of its own (the suite study's definition, run_conditions.mark_shared_ground).

usage: python3 -I ground.py TIMINGS.json PLAN.json, from the main checkout, or with HISTORY set to a history.jsonl."""
import json, os, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[4] / 'tools'))
import run_tests as rt
H = os.environ.get('HISTORY', '.claude/worktrees/agent-a4cff2e9ebb371e0b/.hemttout/test/history.jsonl')
cells = {}
for line in open(H):
    r = json.loads(line)
    if r.get('ground'):
        cells.setdefault(r['test'], set()).update(tuple(map(int, c.split(':'))) for c in r['ground'])
SENSITIVE = ('test_attack_codex', 'test_attack_cover', 'test_hc_locality')

def near(a, b):
    return any(abs(x - u) <= 1 and abs(y - v) <= 1 for x, y in cells.get(a, ()) for u, v in cells.get(b, ()))

def shared(shards):
    out = {}
    for tests in shards:
        for i, t in enumerate(tests):
            prev = [p for p in tests[:i] if near(t, p)]
            if prev:
                out[t] = prev
    return out

if __name__ == '__main__':
    w = json.load(open(sys.argv[1]))
    reg = rt.parse_registered_tests()
    plans = {f'default -j {j}': [s.tests for s in rt.partition_tests(reg, j, enable_hc=True, weights=w)] for j in (4, 7)}
    plans['fixed'] = [s['tests'] for s in json.load(open(sys.argv[2]))['shards']]
    print('tests with ground recorded', len(cells))
    for name, shards in plans.items():
        sh = shared(shards)
        print(f'{name}: {len(sh)} tests follow a test on their ground; sensitive:',
              {t: sh.get(t, []) for t in SENSITIVE})
