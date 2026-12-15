"""Guard the offer-to-execution chain and expose every price including unmeasured fields."""
from math import dist
from checks import require


def compare(key,plan,rows):
    actor = key["id"]
    pick = lambda tag: [s for s in rows if s[:2]==[tag,actor]]
    points = pick("point")
    for s in points:
        require(s[3]==plan[1] and (len(s)==6 or len(s)==10 and s[5]=="priced"
                                  and abs(s[6]-sum(s[9]))<.002),f"point trace {s}")
    result, = pick("select")
    # A lighter stock lane calls the native decision without any replacement.
    # A refusal before a search has no hypothetical winners.
    actual = pick("actual")
    if not actual:
        require((key["light"] and plan[10]!="wide") or result[2]!="move","missing evaluation")
        return []
    dispatched, = actual
    _,_,intent,wide,idx,counts,n,kind,total,goal,frame = dispatched
    require(wide==(plan[10]=="wide"),"wrong applied treatment")
    orders = [s for s in pick("owner") if s[3][2]=="requested" and s[2]<.001]
    require(intent=={"evade":"evade","fight":"fight","halt":"hold"}[plan[4]], "intent drift")
    if not key["light"] and result[2]=="move":
        require(len(orders)==1,"admission unobserved")
    if orders:
        require(kind=="cover" and dist(orders[0][5][:2],goal[:2])<.015,"different order")
    if key["light"]:
        return []
    pool, = pick("pool")
    require(pool[2]==intent and pool[4] and pool[9]==frame and pool[10]==wide,"snapshot drift")
    require(points and [s[2] for s in points]==list(range(len(points))), "missing generated point")
    choices = {s[2]:s[3:] for s in pick("choice")}
    require(set(choices)=={"stock","priced","wide","full","path","view"} and len(pick("choice"))==6,"variants")
    agreed = "wide" if wide else "stock"
    out = []
    for variant,(winner,used,size,when) in choices.items():
        options = [s for s in pick("price") if s[2]==variant]
        require(when==frame and [s[3] for s in options]==list(range(size)), "missing option")
        require(0<=winner<size,"missing winning option")
        eligible = [s for s in options if s[4]=="cover" and s[6][5]==plan[1]]
        if eligible:
            require(len(eligible)==pool[7 if variant in ("stock","priced") else 8],"lost candidate")
        require(abs(options[winner][5]-max(s[5] for s in options))<.002,"ranking")
        if variant==agreed:
            require((winner,used,size)==(idx,counts,n) and options[idx][4]==kind and
                    abs(options[idx][5]-total)<.002 and (not goal or options[idx][6][0]==goal),
                    "replay disagreed with assigned evaluation")
        for _,_,_,index,action,score,info in options:
            pos,height,path,engage,stance,model,parts = info or [None]*7
            if info:
                require(abs(score-sum(parts))<.002,"contributions")
                require((path=="sampled" or parts[-2]==0) and
                        (engage=="clear" or parts[-1]==0),"false measured bonus")
                if action=="cover" and model==plan[1]:
                    require(any(s[5]=="priced" and dist(s[4][:2],pos[:2])<.015 for s in points),
                            "unknown candidate")
            out.append(dict(**key,mode=intent,assigned=agreed,variant=variant,winner=int(index==winner),
                            index=index,action=action,score=score,position=pos,model=model,height=height,
                            path=path,engage=engage,stance=stance,cheap=sum(parts[:-2]) if parts else None,
                            approach=parts[1] if parts else None,refund=parts[-2] if parts else None,
                            bonus=parts[-1] if parts else None,
                            pathCount=used[0],stanceCount=used[1]))
    return out
