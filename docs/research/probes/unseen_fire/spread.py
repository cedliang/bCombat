import sys,math; sys.path.insert(0,"docs/research/probes/unseen_fire")
import read
from collections import defaultdict
g=defaultdict(list); lanes=defaultdict(set)
for p in sys.argv[1:]:
    for k,d in read.load(p).items():
        c,l=d["cmd"],d["lane"]
        if l["act"] in("appear","redirect") : continue
        cm=[(float(t),v) for t,v in d.get("cmds",[])]
        s=[t for t,v in cm if v=="Suppress" and t>=0]
        if c["cmd"]!="none" and not s: continue
        e=[t for t,v in cm if s and t>s[0] and v!="Suppress"]; end=e[0] if e else 15
        if "ivt" in l and l["act"]!="keep": end=min(end,float(l["ivt"]))
        ph=lambda t:"0-1" if t<1 else "1-2" if t<2 else "2+"
        for x in d["shots"]:
            if x[0]<0 or x[0]>min(end,15) or len(x)<5: continue
            az,el=x[3],x[4]
            ang=math.degrees(math.acos(max(-1,min(1,math.cos(math.radians(az))*math.cos(math.radians(el))))))
            key=(d["arm"],c["cmd"],c["screen"] if c["cmd"]=="none" else "hidden",c["cls"][2:],ph(x[0]))
            g[key].append((ang,abs(az))); lanes[key].add(k)
for k,v in sorted(g.items()):
    a=sorted(x[0] for x in v); n=len(a)
    print(k,"lanes",len(lanes[k]),"rounds",n,"median %.1f"%a[n//2]," ".join(f">{t}deg {sum(x>t for x in a)}" for t in(1,2,3,5,10,20)),"max %.0f"%a[-1])
