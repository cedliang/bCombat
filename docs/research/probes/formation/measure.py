"""Check an isolated formation mission and reconstruct each actor's physical history."""
from collections import Counter, defaultdict
from math import dist, hypot, isfinite
from pathlib import Path
from statistics import mean, median
import sys
from typing import NamedTuple

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from records import read
from reliability.check import BASE, ledger


class Sample(NamedTuple):
    site: int
    actor: int
    t: float
    frame: int
    pos: list
    velocity: list
    stance: str
    behaviour: str
    command: str
    ready: bool
    mode: str
    plan: list
    slot: list
    formation_leader: int
    form_leader: int
    task: str
    state: str
    torso: int
    eye: int
    known: float
    foreign: bool
    owner: list
    waypoint: int
    epoch: int
    forced: float
    stopped: bool
    gap: float
    direction: float
    bearing: float
    leader: bool
    path: bool
    move: bool
    knowledge: list

    @property
    def speed(self):
        return hypot(*self.velocity[:2])

    @property
    def alias(self):
        return bool(self.slot) and dist(self.pos, self.slot) <= .1

    @property
    def wall(self):
        return self.torso == self.eye == 1


def one(rows, key):
    row, = [r[1:] for r in rows if r[0] == key]
    return row


def config(path, rows, mode, count):
    native = mode == "native"
    side = "[CIV]" if mode == "excluded" else "[]"
    lod = -1 if mode == "detail" else 1250
    text = path.read_text()
    version = '["Arma 3","Arma3",222,154089,"Stable",' + str(not native).lower() + ',"Linux","x64"'
    assert text.count("[BCR CONFIG] ") == 1 and "[BCR CONFIG] " + version in text
    assert (" | - | [] | " if native else r" | x\bcombat\addons\main\fsm\danger.fsm | [3,20,0,261124] | 1.25") in text
    assert rows[0][-1] == ([] if native else ["true"]*4 + [str(lod),side]), rows[0]
    assert one(rows, "settings") == [count, 0, [] if native else [True,False,1,3,lod,1250]]
    one(rows, "roster")


def sites(rows, mode, near, quiet, geometry):
    names = set()
    sites = {}
    for name in ("before", "after"):
        events = [r for r in rows if r[0] == name]
        assert [r[1] for r in events] == [0,1]
        for _,i,base,formation,controller,leader,fire,actors,walls,mask,view,enemy in events:
            assert base == [1800+3200*i,4100,0] and controller == 2 and leader and fire == "BLUE"
            assert formation == "WEDGE" and len(actors) == 4
            assert len(walls) == (2 if i == near else 0)
            for j,(kind,alive,pos) in enumerate(walls):
                assert alive and dist(pos, [(-7.5,7.5)[j],-3 if geometry=="front" else -9]) < .1
                assert kind == ("Land_Stone_8m_F" if geometry != "low" else "Land_CncBarrier_F")
            assert len(mask) == 8
            for hit,ignored,count in mask:
                assert hit in (0,1) and all(a in range(4) for a in ignored) and len(ignored)+hit <= count < 16
            hits = [x[0] for x in mask]
            if geometry != "low" or i != near:
                assert hits == ([1,1,1,0]*2 if i == near else [0]*8), mask
            else:
                assert hits[0] == hits[4] == 1 and hits[3] == hits[7] == 0, mask
            assert dist(view,[0,100]) < .5
            if quiet:
                assert not enemy
            else:
                assert enemy[1:4] == [True,True,2] and enemy[4] < .2
            for actor in actors:
                uid,local,alive,owner,west,init,scope,cache,cover,auto,pos = actor
                assert local and alive and owner == 2 and west and cover and not auto
                assert init == (mode != "native") and scope == (mode in ("normal","detail")), actor
                assert not cache or (mode == "normal" and not cache[0] and cache[2] == 1250)
            ids = [a[0] for a in actors] + enemy[:1]
            if name == "before":
                assert all(n and n not in names for n in ids) and len(set(ids)) == len(ids)
                names.update(ids)
                sites[i] = dict(ids=ids, near=i == near, formation=formation, orders={}, actors=defaultdict(list),
                                logs=defaultdict(list))
            assert sites[i]["ids"] == ids
            sites[i][name] = dict(mask=mask, actors=actors, view=view)
    return sites


def mission(path, *, audit=False):
    path = Path(path)
    worker, = ledger(path.with_suffix(".jsonl"))
    meta, rows = read(path)
    assert meta["topic"] == ("formation_audit" if audit else "formation")
    assert meta["baseline"] == BASE and meta["checkout"] == worker["ref"]
    assert worker["tests"] == worker["passed"] == ["test_probe"] and not worker["failed"]
    mode,case,window,cycles,hc = meta["params"]
    assert mode in ("native","excluded","normal","detail") and cycles == 1 and not hc
    arm,geometry,order = case.split("_")
    visits = []
    if audit:
        assert mode == "normal" and arm in ("trace","bypass") and geometry == "wall"
        visits = [r for r in rows if r[0] in ("visit","audit")]
        rows = [r for r in rows if r[0] not in ("visit","audit")]
        assert visits and visits[0][0] == "audit"
    assert arm in ("combat","aware","quiet","stationary","trace","bypass") and order in ("A","B") and geometry in ("wall","low","front")
    assert (arm in ("trace","bypass")) == audit
    quiet = arm == "quiet"
    n = 8 if quiet else 10
    config(path, rows, mode, n)
    cohorts = sites(rows, mode, int(order == "A"), quiet, geometry)
    start, end, count, longest, bad, shots, units, peak = one(rows, "summary")
    assert not bad and not shots and units == n and window-.001 <= end-start < window+.6
    assert longest < .55 and 0 <= peak < 25 and count > 2*window
    assert set(r[0] for r in rows) <= set("setup roster settings before after summary order sample owner".split())
    keys = [(i,j) for i in range(2) for j in range(4)]
    samples = [Sample(*r[1:]) for r in rows if r[0] == "sample"]
    assert len(samples) == 8*count
    times = [s.t for s in samples[::8]]
    frames = [s.frame for s in samples[::8]]
    assert start-.001 <= times[0] < start+.55 and 0 <= end-times[-1] < .55
    intervals = [b-a for a,b in zip(times,times[1:])]
    assert min(intervals) >= .19 and abs(max(intervals)-longest) < .003
    assert all(f < g for f,g in zip(frames,frames[1:]))
    for k, s in enumerate(samples):
        assert keys[k%8] == (s.site,s.actor) and (s.t,s.frame) == (times[k//8],frames[k//8])
        assert s.leader == (s.actor == 0) and s.path and s.move and not s.foreign, s
        assert s.torso in (0,1,2) and s.eye in (0,1,2) and len(s.pos) == 2 and len(s.velocity) == 3
        assert len(s.plan) in (0,2) and len(s.slot) in (0,2) and all(isfinite(v) for v in s.pos+s.velocity+s.slot+s.plan)
        assert s.formation_leader in range(-1,4) and s.form_leader in range(-1,4)
        assert len(s.owner) == (0 if mode == "native" else 6) and (s.known == -1) == quiet
        assert len(s.knowledge) == (0 if quiet else 4)
        if not cohorts[s.site]["near"]:
            assert 1 not in (s.torso,s.eye)
        lead = samples[k-s.actor]
        assert lead.waypoint == s.waypoint and abs(dist(s.pos,lead.pos)-s.gap) < .05
        cohorts[s.site]["actors"][s.actor].append(s)
    for r in rows:
        if r[0] == "order":
            _,site,label,t,frame,wp,active,pos,kind,radius = r
            issues = cohorts[site]["orders"]
            assert label in ("approach","resume") and label not in issues
            assert wp == active and dist(pos, [0,0 if label == "approach" else 35]) < .1
            assert kind == "MOVE" and radius == 2
            issues[label] = (t,frame,wp)
        if r[0] == "owner":
            _,site,actor,entry = r
            assert mode in ("normal","detail") and actor in range(4) and len(entry) == 6
            cohorts[site]["logs"][actor].append(entry)
    for site in cohorts.values():
        orders = site["orders"]
        assert list(orders) == (["resume"] if arm == "stationary" else ["approach","resume"])
        if "approach" in orders:
            assert orders["approach"][0] == start and orders["approach"][1] <= frames[0]
        resume,frame,index = orders["resume"]
        assert min(60,window-30)-.001 <= resume-start < min(60,window-30)+.55 and (resume,frame) in zip(times,frames)
        for series in site["actors"].values():
            assert all(s.behaviour == ("AWARE" if arm == "aware" else "COMBAT") for s in series)
            assert quiet or series[0].known >= 3.9
    assert cohorts[0]["orders"] == cohorts[1]["orders"]
    return dict(name=path.stem, visits=visits, run=worker["run"], mode=mode, case=case, arm=arm, meta=meta, worker=worker,
                start=start, end=end, resume=resume, count=count, longest=longest, peak=peak, sites=cohorts)


def first(rows, predicate):
    return next((r for r in rows if predicate(r)), None)


def episodes(rows, predicate, duration=2):
    """Consecutive samples of at least duration seconds. Do not extend to the next sample."""
    begin = None
    for i,s in enumerate(rows + [None]):
        if s is not None and predicate(s):
            if begin is None:
                begin = i
        elif begin is not None:
            if rows[i-1].t - rows[begin].t >= duration:
                yield rows[begin:i]
            begin = None


def leg(rows, start, ref):
    """Return seconds to each threshold, with missing observations censored."""
    def delay(pred):
        s = first(rows, pred)
        return s.t-start if s else None
    return dict(any3=delay(lambda s: dist(ref,s.pos) >= 3),
                north3=delay(lambda s: s.pos[1]-ref[1] >= 3),
                north20=delay(lambda s: s.pos[1]-ref[1] >= 20),
                last=rows[-1].pos[1]-ref[1], gap=rows[-1].gap)


def actor(r, site, j):
    full = site["actors"][j]
    start, resume = r["start"], r["resume"]
    approach = [s for s in full if s.t < resume]
    late = [s for s in approach if s.t >= resume-10]
    restart = [s for s in full if s.t >= resume]
    initial = approach[0].pos
    ref = approach[-1].pos
    pauses = []
    for wait in episodes(approach, lambda s: s.speed < .3):
        a,b = wait[0],wait[-1]
        if a.pos[1]-initial[1] < 3:
            continue
        later = first(approach, lambda s: s.t > b.t and s.pos[1]-b.pos[1] >= 3)
        pauses.append(dict(begin=a.t-start, duration=b.t-a.t, first=a, last=b, series=wait, later=later))
    return dict(actor=j, site=full[0].site, near=site["near"], samples=full, late=late, approach=approach,
                restart=restart, pauses=pauses, release=ref, log=site["logs"][j],
                entry=leg(approach,start,initial), exit=leg(restart,resume,ref),
                still=mean(s.speed < .3 for s in late), ready=mean(s.ready for s in late),
                torso=mean(s.torso == 1 for s in late), eye=mean(s.eye == 1 for s in late),
                wall=mean(s.wall for s in late), self_slot=mean(s.alias for s in late),
                task=Counter(s.task for s in full), state=Counter(s.state for s in full),
                claim=any(s.owner and s.owner[0] for s in full), claimed=bool(approach[-1].owner and approach[-1].owner[0]),
                searched=any(s.owner and s.owner[-1] >= 0 for s in full),
                gap=median(s.gap for s in late), end_gap=median(s.gap for s in restart if s.t >= r["end"]-5))


def persons(r):
    return [actor(r,site,j) for site in r["sites"].values() for j in range(4)]


def brief(r):
    print(r["name"], r["run"], r["mode"], r["case"], "samples", r["count"],
          "max seconds between", r["longest"], "peak ms", r["peak"])
    for a in persons(r):
        phase = "wall" if a["near"] else "open"
        pauses = [round(p["duration"],1) for p in a["pauses"] if p["later"]]
        def fmt(v):
            return "-" if v is None else f"{v:.1f}"
        print(phase, a["actor"], "late xy", *map(fmt,a["release"]), "still", fmt(a["still"]),
              "both", fmt(a["wall"]), "claim", int(a["claim"]), "pauses", pauses,
              "3 north", fmt(a["exit"]["north3"]), "gain", fmt(a["exit"]["last"]),
              "task", ",".join(a["task"]), "state", ",".join(a["state"]))


if __name__ == "__main__":
    if not __debug__ or len(sys.argv) < 2:
        sys.exit("Use python3 measure.py LOG.rpt ... with assertions enabled.")
    for name in sys.argv[1:]:
        brief(mission(name))
