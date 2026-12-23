"""Shared loader for teamfight worker logs (read-only)."""
import collections, json, math, os
from pathlib import Path

def runs_root(env, rel):
    """The directory named by the variable, or else rel in the nearest checkout around this script that has it."""
    if env in os.environ: return Path(os.environ[env])
    return next((p / rel for p in Path(__file__).resolve().parents if (p / rel).is_dir()), Path(rel))

# Root holding the runs below. Override with BTF_RUNS_ROOT when the logs move.
W = runs_root('BTF_RUNS_ROOT', '.claude/worktrees/agent-a35d4d84388214fc2')
RUNS = {
    'f6a5': W / '.hemttout/test/ab/ab1-f6a503c2a9af',   # base v1.25 527e4d9, head master c95a855
    '56e4': W / '.hemttout/test/ab/ab1-56e41edb9bf2',   # master / master
    'cde2': W / 'tmp/runner/.hemttout/test/ab/ab1-cde2b6ef98fa',  # master / handback 28bd50b
    'c536': W / 'tmp/runner/.hemttout/test/ab/ab1-c5369f37c142',  # 5f6d839 / master
}
BUILDS = {
    'f6a5': {'base': 'v125', 'head': 'master'},
    '56e4': {'base': 'master', 'head': 'master'},
    'cde2': {'base': 'master', 'head': 'handback'},
    'c536': {'base': 'ctl5f6d', 'head': 'master'},
}

def _payload(line, tag):
    raw = line.split('[%s] ' % tag, 1)[1]
    return json.loads(raw[:raw.rfind(']') + 1].replace('""', '"'))

def load(log):
    ticks = collections.defaultdict(dict)
    events = []
    sqbeh = {}
    meta = {}
    for line in Path(log).read_text(errors='replace').splitlines():
        if '[BTF_TICK] ' in line:
            t, sq, tuples = _payload(line, 'BTF_TICK')
            for u in tuples:
                ticks[t][u[0]] = u
        elif '[BTF_EVT] ' in line:
            events.append(_payload(line, 'BTF_EVT'))
        elif '[BTF_SQBEH] ' in line:
            t, s = _payload(line, 'BTF_SQBEH')
            sqbeh[t] = s
        elif '[BTF_SQMETA] ' in line:
            i, m = _payload(line, 'BTF_SQMETA')
            meta[i] = m
    return ticks, events, sqbeh, meta

def missions(run):
    plan = json.loads((Path(run) / 'plan.json').read_text())
    for idx, mapping in enumerate(plan, 1):
        (key, rep), = mapping.items()
        yield idx, key.split('/', 1)[1], rep

def leaders(frame):
    lead = {}
    for uid, u in frame.items():
        if uid < 24 and u[11]:
            lead[uid // 8] = min(lead.get(uid // 8, 99), uid)
    return lead

def dest_ok(u):
    return bool(u[16]) and max(map(abs, u[16])) < 500

def far_destination(u):
    return dest_ok(u) and math.dist(u[1:3], u[16]) > 25
