"""An offline, worker-by-worker view of the balanced mission set, including controls."""
import argparse
from collections import defaultdict
import csv
from html import escape
import json
from pathlib import Path

from audit import check
from traces import page


SCENES = {
    "encounter0": "Live encounter",
    "battle0": "Moving pair",
    "column0": "Moving six",
    "streetsA0": "Town A",
    "streetsB0": "Town B",
    "overlap0": "Overlapping reactions",
    "synchronous3": "Three cues",
    "synchronous2": "Two cues",
    "walking3": "Three cues, native travel",
    "walking2": "Two cues, native travel",
}
# An empty denominator field denotes an average in seconds or metres per actor.
METRICS = {
    "joint": ("Joint protection and orders", "groups",
              "Both actors reached a sustained screen and the group took its turn. In the two- and three-cue trials require this on the first requests by every cued soldier, with all original members obeying."),
    "ownedJoint": ("Joint with arrival before release", "groups","Also require a recorded arrival or hold on each qualifying movement and the full first second before abandonment, release or the next request."),
    "ownedOrder": ("Screen on the task and duty", "actors","Also require a recorded arrival or hold and the full first second before abandonment, release or the next request."),
    "screenOrder": ("Screen and duty", "actors","An approached screen for at least one second and subsequent travel under the correct plan, scored per original soldier."),
    "leadersScreen": ("Leader protected", "leaders", "The original leader approached a chosen destination and both protection lines were blocked there for at least one second."),
    "followersScreen": ("Others protected", "followers","The same approached screen for every original subordinate, including those without a scored opportunity."),
    "groupOK": ("Whole group obeyed", "groups","Every original member gained over 10 m under the correct plan and both formation parents agreed. Early completion without an active plan can miss this check."),
    "activeOrNear": ("Obeyed or finished near goal", "groups","Also count likely early completion after observed correct travel and release. Only the longer observations have this check."),
    "uncuedMiss": ("Uncued members missing their duty", "uncued","All original group members who received no assigned opening cue and missed their later travel check."),
    "endStop": ("Still on STOP at the endpoint", "actors","Final STOP among the original members. These missions do not order anyone to remain stopped."),
    "leadersTravel": ("Leader on the new route", "leaders","Original leaders gaining over ten metres on the correct plan after the withdrawal and turn."),
    "followersTravel": ("Others on the new route", "followers","The same physical travel test for all the other original soldiers."),
    "old": ("Travelling on an obsolete plan", "actors","Includes every original soldier dependent on an obsolete plan, even when they made no detour."),
    "earlyBy5": ("Screen within five seconds", "early","Individual actors with a full opportunity window on this build. Missing protection stays in the denominator. This can include unmatched opportunities."),
    "matchedMean10": ("Time to protection, capped at 10 s", "", "From the first scored cover option. Give missing or late screens ten seconds. Each actor needs the full observation window on both builds. The count is the number of matched actors."),
    "matchedBy10": ("Screen within 10 s", "matched","Among soldiers with a scored cover option and enough time on both builds. Missing attempts remain in the denominator. Check the original opportunities before inferring a launch effect."),
    "matchedOwned10": ("Screen on the task within 10 s", "matched","Matched opportunity, onset by ten seconds, logged arrival or hold and the first full second before the request ended."),
    "offered": ("Scored cover option", "actors","A ready incoming choice included a destination at least once before withdrawal. This can differ between builds."),
    "exposed": ("Exposed time", "", "Mean seconds per soldier during contact with the chest line unblocked."),
    "still": ("Exposed and stationary", "", "Mean seconds per soldier exposed below 0.5 m/s during contact."),
    "blindStill": ("Blind and stationary in a hold", "", "Mean seconds per soldier below 0.5 m/s during an owned hold without recent observed sight. Accumulated over contact."),
    "heldFire": ("Fired from a screened hold", "actors","At least one later shot during contact in a sampled hold with the chest line blocked. Count people once regardless of the number of shots."),
    "firedAfter": ("Fired after protection", "actors", "Soldiers with a later shot during contact after reaching protection. This is activity, without a judgement of effect."),
    "inactive": ("Long blind hold without later fire", "actors","Reached a sustained screen, spent at least ten cumulative seconds stationary in a hold without recent sight and never fired after protection in contact."),
    "lullGain": ("Gain in the lull", "", "Mean metres gained towards the original objective, from withdrawal to the turn. A negative value means the soldier moved farther away."),
    "noIssue": ("Requests with no issue", "admitted","Accepted tasks without an actual native or animation call. Include work abandoned after the first claim."),
    "cutMiss": ("Interrupted another task without issuing", "admitted","Admitted requests that displaced an active task but never reached a native command or first animation call."),
    "conditionalWalk": ("Conditional native first leg", "admitted","Requests using the native first leg because the leader also had a pending departure. This counts starts and says nothing about their success."),
    "singleHop": ("Successful whole hop", "admitted","One logged leg, an actual whole hop, a recorded arrival or hold and the first approached screen on that request. A human still needs to judge smoothness."),
}


def option(value, label, selected=False):
    return f'<option value="{escape(value)}"{" selected" if selected else ""}>{escape(label)}</option>'


def selector(name, title, choices, selected):
    return f'<label>{title}<select id="{name}">' + ''.join(
        option(k,v,k==selected) for k,v in choices.items()) + '</select></label>'


def measure(row):
    def number(name):
        return float(row[name]) if row.get(name) else None
    return {k:[number(k), number("matched" if k=="matchedMean10" else den or "actors")]
            for k,(_,den,_) in METRICS.items() if row.get(k)}


def worker_page(source, focus):
    grouped = defaultdict(dict)
    builds = {}
    with source.open() as f:
        for row in csv.DictReader(f):
            arm = row["build"]
            builds[arm] = arm
            sc = row["scenario"] + row["cues"]
            key = (sc, row["run"], row["worker"], row["rep"])
            check(sc in SCENES and row["side"] not in grouped[key], key)
            grouped[key][row["side"]] = row
    if not focus:
        focus = "Recovery" if "Recovery" in builds else "Guarded"
    check(focus in builds and "B" in builds and focus != "B", "choose a measured build")
    options = {name:builds[name] for name in sorted(builds)}
    ui = [page("Compare paired missions"), """<style>
    .inputs{display:flex;gap:14px;flex-wrap:wrap;align-items:end;margin:22px 0}
    label{font-size:13px;font-weight:650;color:var(--muted);max-width:100%}
    select{margin:5px 0 0;display:block;width:100%;max-width:100%;font-weight:500;color:var(--ink);border-radius:5px}
    .scores{display:grid;grid-template-columns:repeat(auto-fit,minmax(172px,1fr));gap:14px}
    .scores b{display:block;font-size:25px;margin-top:5px}
    #rows td:nth-child(3),#rows td:nth-child(4){white-space:nowrap;min-width:98px}
    tr.control{background:#e7ece7}.control td{color:var(--muted)}
    .rail{display:block;width:100%;background:#d5ddd9;border-radius:4px;height:5px;margin-top:3px}
    .rail span{display:block;border-radius:4px;background:#267067;height:100%}
    a:focus,select:focus{outline:3px solid #ad5912}
    </style><nav><a href="index.html#matrix">← Evidence index</a>
    <a href="tables/contact_missions.csv">Worker data</a>
    <a href="tables/cohort.csv">All assignments</a>
    <a href="workers.html" id="bookmark">Link to this comparison</a></nav><header><h1>Compare paired missions</h1>
    <p>Read the same assignments on both servers, then check the variation when both servers ran the same build.
    A worker contains several lanes. Each mission link opens the two paths, first travel and later orders.</p>
    <noscript>To change the comparison, allow local JavaScript. The worker and table links also work offline without it.</noscript>
    <div class="inputs">""",
          selector("left","First build", options,"CEH" if focus=="Recovery" else "B"), selector("right","Second build",options,focus),
          selector("scene","Mission", SCENES,"overlap0"),
          selector("metric","Outcome",{k:m[0] for k,m in METRICS.items()},"joint"),
          """</div><p id="explain"></p><div class="scores" aria-live="polite" id="scores"></div></header>
          <section><h2>Worker pairs</h2><p id="notes"></p><div class="scroll"><table>
          <thead><tr><th>Mission and repeat</th><th>Run order</th><th id="lh">Base</th><th id="rh">Head</th>
          <th>Difference</th><th>Paired paths</th></tr></thead><tbody id="rows">"""]
    values = []
    for (scene, run, worker, rep), sides in sorted(grouped.items(), key=lambda x: (
            x[1]["base"]["control"],x[1]["base"]["build"],x[1]["head"]["build"],x[0])):
        a,b = sides["base"],sides["head"]
        check(a["opponent"]==b["build"] and b["opponent"]==a["build"] and a["groups"]==b["groups"],run)
        count = int(a["groups"])
        trials = [2,5,8] if a["cues"]=="2" else [0,1,3,4,6,7] if a["cues"]=="3" else range(count)
        check(len(trials)==count, run)
        links = ' · '.join(f'<a href="paths/{run}.html#{a["scenario"]}-{rep}-{n}">{n}</a>' for n in trials)
        ui.append(f'<tr class="{"control" if a["control"]=="1" else "direct"}">'
                  f'<td>{escape(SCENES[scene])} · {rep}<br><small>{run} · s{worker}</small></td>'
                  f'<td>{escape(a["build"])} → {escape(b["build"])}</td><td></td><td></td><td></td><td>{links}</td></tr>')
        values.append([scene,a["build"],b["build"],measure(a),measure(b)])
    ui.append("""</tbody></table></div>
    <p>Difference runs from the first displayed value to the second. An increase can be costly for exposure,
    blind holds or missed objectives. Where the number of opportunities differs, read both denominators.
    A dash indicates no observations. Times and distances are per actor within the indicated sample. Counts include the original roster.</p>
    <p class="minor">Controls have a shaded background. Both cue counts share the same mission.
    These paired observations describe the tested assignments only.</p></section>""")
    payload = json.dumps([METRICS,values],ensure_ascii=False,separators=(",",":")).replace("<","\\u003c")
    ui.append('<script id="observations" type="application/json">'+payload+'</script><script>')
    ui.append(Path(__file__).with_name("workers.js").read_text())
    return ''.join(ui) + '</script></body></html>\n'


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("input",type=Path)
    p.add_argument("output",type=Path)
    p.add_argument("--focus")
    args = p.parse_args()
    with args.output.open("x") as out:
        out.write(worker_page(args.input,args.focus))
