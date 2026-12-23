import sys; sys.path.insert(0,"docs/research/probes/unseen_fire")
import read, statistics as st
from collections import defaultdict
for p in sys.argv[1:]:
    g=defaultdict(list)
    for k,d in read.load(p).items():
        c,l=d["cmd"],d["lane"]
        g[(c["pre"] or "-",c["prior"],l["act"]+"+"+l.get("then","-"),l["ivt"],l["back"])].append(d)
    print(p)
    for key,ds in sorted(g.items()):
        iv=float(key[3])
        out=[]
        for d in ds:
            s=[x[0] for x in d["shots"] if x[0]>=0]
            aft=[t for t in s if t>=iv]
            last=max(s,default=-1)
            cm=[(float(t),v) for t,v in d.get("cmds",[])]
            leave=[t for t,v in cm if t>=0 and v!="Suppress"]
            atk=any(v.startswith("ATTACK") and t>=0 for t,v in cm)
            fin=cm[-1][1] if cm else "?"
            first_leave=min([t for t in leave if any(v=="Suppress" for tt,v in cm if tt<=t)],default=-1)
            out.append((len(s)-len(aft),len(aft),round(last,1),round(first_leave,1),fin,"A" if atk else "",float(d["lane"]["endDisp"]),d["lane"]["off"],d["lane"]["mode"],float(d["lane"]["first2"])))
        print(key,"| before",[o[0] for o in out],"after",[o[1] for o in out],"last shot",[o[2] for o in out],"leftSuppress",[o[3] for o in out],"final",[o[4] for o in out],"atk",sum(o[5]=="A" for o in out),"disp",[o[6] for o in out],"first2",[o[9] for o in out],"off",set(o[7] for o in out),"mode",set(o[8] for o in out))
