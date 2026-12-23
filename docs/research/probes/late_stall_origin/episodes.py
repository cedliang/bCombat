"""Leader stand episodes: free (task 0), still (<0.3 m/s), destination valid and >25 m away.
Keyed by (squad, uid). Records context at start and what changed at the end."""
import sys, collections, math, json, statistics
sys.path.insert(0, '.')
from tfload import *

def free_still(u):
    return u[11] and u[4] < 0.3 and u[8] == 0 and far_destination(u)

def squad_members(frame, sq):
    return [u for uid, u in frame.items() if uid < 24 and uid // 8 == sq and u[11]]

def follower_stats(frame, sq, lead_uid):
    L = frame[lead_uid]
    fs = [u for u in squad_members(frame, sq) if u[0] != lead_uid]
    if not fs:
        return None
    dists = [math.dist(L[1:3], f[1:3]) for f in fs]
    lag = [L[2] - f[2] for f in fs]   # attackers advance +y
    moving = sum(f[4] >= 0.8 for f in fs)
    still_free = sum(f[4] < 0.3 and f[8] == 0 for f in fs)
    tasks = sum(f[8] != 0 for f in fs)
    return {'n': len(fs), 'med_dist': statistics.median(dists), 'max_dist': max(dists),
            'med_lag': statistics.median(lag), 'max_lag': max(lag), 'moving': moving,
            'still_free': still_free, 'tasks': tasks}

def defenders_alive(frame):
    return sum(1 for uid, u in frame.items() if uid >= 24 and u[11])

def extract(log, min_len=10.0, since=20):
    ticks, events, sqbeh, meta = load(log)
    times = sorted(ticks)
    shots = collections.defaultdict(list)    # uid -> times fired
    sups = collections.defaultdict(list)     # uid -> times suppressed
    kills = []                               # (t, victim uid, killer uid)
    owns = collections.defaultdict(list)
    for e in events:
        t, kind, uid = e[0], e[1], e[2]
        if kind == 'shot': shots[uid].append(t)
        elif kind == 'sup': sups[uid].append(t)
        elif kind == 'kill': kills.append((t, uid, e[3][0]))
        elif kind == 'own': owns[uid].append((t, e[3]))
    eps = []
    open_ = {}  # (sq) -> dict
    last_t = times[-1]
    for i, t in enumerate(times):
        if t < since:
            continue
        lead = leaders(ticks[t])
        # close episodes whose leader changed or condition failed
        for sq in list(open_):
            ep = open_[sq]
            uid = ep['uid']
            u = ticks[t].get(uid)
            if lead.get(sq) == uid and u and free_still(u):
                ep['frames'].append(t)
                continue
            ep['end_t'] = t
            ep['end_prev_t'] = ep['frames'][-1]
            del open_[sq]
            eps.append(ep)
        for sq, uid in lead.items():
            if sq in open_:
                continue
            u = ticks[t][uid]
            if free_still(u):
                open_[sq] = {'sq': sq, 'uid': uid, 'start_t': t, 'frames': [t],
                             'prev_t': times[i - 1] if i else None}
    for sq, ep in open_.items():
        ep['end_t'] = None
        ep['end_prev_t'] = ep['frames'][-1]
        eps.append(ep)
    out = []
    for ep in eps:
        dur = (ep['end_t'] if ep['end_t'] is not None else ep['end_prev_t']) - ep['start_t']
        if dur < min_len:
            continue
        uid, sq = ep['uid'], ep['sq']
        s = ticks[ep['start_t']][uid]
        p = ticks[ep['prev_t']].get(uid) if ep['prev_t'] is not None else None
        rec = {'sq': sq, 'uid': uid, 'start': ep['start_t'], 'dur': dur, 'censored': ep['end_t'] is None,
               'start_state': s, 'prev_state': p,
               'start_fol': follower_stats(ticks[ep['start_t']], sq, uid),
               'def_alive_start': defenders_alive(ticks[ep['start_t']]),
               'end_t': ep['end_t'], 'frames': list(ep['frames'])}
        # destination reading through the stand
        dests = [tuple(ticks[t][uid][16]) for t in ep['frames']]
        rec['n_dest_values'] = len(set(dests))
        rec['dest_shift_max'] = max(math.dist(dests[0], d) for d in dests)
        rec['stances'] = collections.Counter(ticks[t][uid][5] for t in ep['frames'])
        rec['shots_in'] = sum(ep['start_t'] <= x <= ep['end_prev_t'] for x in shots[uid])
        rec['sups_in'] = sum(ep['start_t'] <= x <= ep['end_prev_t'] for x in sups[uid])
        rec['pers_frames'] = sum(ticks[t][uid][14] for t in ep['frames'])
        rec['n_frames'] = len(ep['frames'])
        if ep['end_t'] is not None:
            a, b = ep['end_prev_t'], ep['end_t']
            ua, ub = ticks[a][uid], ticks[b].get(uid)
            rec['end_state'] = ub
            rec['last_state'] = ua
            rec['end_fol'] = follower_stats(ticks[b], sq, uid) if ub and ub[11] else None
            rec['last_fol'] = follower_stats(ticks[a], sq, uid)
            rec['def_alive_end'] = defenders_alive(ticks[b])
            rec['def_alive_last'] = defenders_alive(ticks[a])
            rec['kills_window'] = [k for k in kills if a - 3 <= k[0] <= b]
            rec['own_window'] = [o for o in owns[uid] if a - 0.5 <= o[0] <= b + 0.5]
            rec['shots_window'] = sum(a - 3 <= x <= b for x in shots[uid])
            rec['sups_window'] = sum(a - 3 <= x <= b for x in sups[uid])
            # squad behaviour line if present
            if sqbeh:
                ks = [k for k in sqbeh if a <= k <= b]
                rec['sqbeh_end'] = [sqbeh[k][sq] for k in ks]
        out.append(rec)
    return out, ticks, events, sqbeh

def classify(rec):
    if rec['censored']:
        return 'censored'
    ub, ua = rec['end_state'], rec['last_state']
    if ub is None or not ub[11]:
        return 'died'
    # leader replaced? (end frame leader is checked by caller through uid continuity)
    if ub[8] != 0:
        return 'task%d' % ub[8]
    if not dest_ok(ub):
        return 'dest_invalid' if ub[16] else 'dest_empty'
    if math.dist(ub[1:3], ub[16]) <= 25:
        return 'dest_near'
    if ub[4] >= 0.3:
        return 'moved'
    return 'other'
