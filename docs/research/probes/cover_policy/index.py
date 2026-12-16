"""Build a portable local catalogue of original, derived and excluded evidence."""
import argparse
import csv
from html import escape
import json
from pathlib import Path
import re
from urllib.parse import urlencode

from audit import HERE, check
from traces import page
import run

DESCRIPTIONS = {
    "holdover": "Prepared cover stop, actual later command, intervention, formation and travel",
    "prior_holds": "Soldiers with and without new activity during a cover STOP in ordinary contact",
    "takeovers": "Second claims during an earlier STOP, later screens, actual travel and final command",
    "carriers": "Stale plans in the six-person field and town comparisons, earlier claims and all attached members",
    "recent": "Self-follow, later assignment and partner STOP on each owner",
    "departing": "Named peers and matched native destinations at each group command",
    "separate": "Supplementary field, activity, multiple-cue and moving-objective comparisons by actual command set",
    "finalists": "Release, master, editable precedence and Recovery against the same three opponents, plus controls",
    "initial_cohort": "The original five builds with four opponents each before assembly",
    "cohort": "All six builds with five opponents each and separate controls",
    "contact_missions": "Independent missions and original cue assignments in the balanced set",
    "workloads": "Total reaction costs, clocks and observed handler counts by original mission",
    "dispatch": "Group size, observed attachment and microseconds per call",
    "encounters": "The first direct comparisons and separate unprompted confirmation by worker",
    "incidence": "Use of each mechanism and outcomes for the whole original assignment",
    "work": "Elapsed work and live group events for identical cue schedules",
    "work_actors": "Every original member of the runtime missions",
    "calls": "Individual timed functions and frame boundaries",
    "batches": "Rotated dispatch, alignment and registration probes",
    "solo_duties": "Original and proposed solo plans for the same gameplay as CEH",
    "anchor_duties": "Leader and both followers after a new personal assignment and a later route edit",
    "strides": "Orders, movement method and later duty for both original members during a running hop",
    "duties": "Both orders, formation parents and actual gains in the paired regression",
    "group_events": "Membership callback frame, original roster and departing subject",
    "journeys": "Consecutive claims of the same point across an actual self-follow",
    "lanes": "Original waypoint assertions, actors and untreated twins",
    "edit_starts": "Measured acceptance and first travel on a fresh comparison",
    "edit_points": "Fixed Move recipients and actual carrier at each post-edit check",
    "handover": "Measured group ownership changes and early checkpoints",
    "renewals": "Order veto, new comparison, work, travel and outcome by edit",
    "offers": "Every actor including missing and late incoming opportunities",
    "offer_times": "First eligible alternative to screen, with failures capped at ten seconds",
    "transfers": "Every HC recipient and mission obligation",
    "signals": "Peer relationship at actual group callbacks",
    "ledger": "Command ledger, fixture and mounted hashes",
    "qualification": "Original test results by stage and repeat",
    "hop_diagnostic": "Probe, hop answer and movement at the diagnostic boundary",
    "groups": "Group obligations and both members' protection",
    "members": "Every original soldier",
    "departures": "One row per requested departure",
    "choices": "Evidence, feasible choices and winner",
    "events": "Decision, claim and return events",
    "by_mission": "Independent worker missions",
    "by_case": "Role counts by comparison order",
    "contrasts": "Paired gains, losses and repeat ranges",
    "shelter": "The original 17 cases, by assignment",
    "shelter_totals": "Challenges by run, duty and original protection loss",
    "other": "Stock, native and other emitted measurements",
}
EXCLUDED = {
    "wave_NoWait_NoWait_repeat2": "Head encounter worker 1, lane 8. Both members' recorded gains differ by nearly one metre from the endpoints. Last historical control excluded.",
    "wave_NoWait_NoWait": "Head activity worker 6, lane 4, leader. Recorded 55.9058 m, endpoints give 56.880 m. Exclude the entire historical control.",
    "wave_NoWait_NoWait_repeat": "Base overlap worker 4, lane 8, partner. Recorded 49.3421 m, endpoints give 50.132 m. Exclude the entire fresh control.",
    "wave_A_CEH": "Historical activity worker 6, lane 1. Logged progress was 10.5147 m but logged endpoints give 10.811 m. The entire comparison is excluded.",
    "direct_return_Resume_CEH": "Both separately logged positions in base worker 5, lane 6 disagree with gain by over 0.9 m. The entire comparison is outside the estimates.",
    "work_B_Combined": "Timing wrapper failed on the route change and disturbed the hop. Exclude all scenarios, including the unaffected dispatch calibration.",
    "wait_pilot": "First single-worker dry run. Excluded from estimates.",
    "revision_pilot": "Bad callback binding in the fixture. Script errors.",
    "revision_recheck": "First corrected probe. Earlier mission.",
    "acting_DD2": "Invalid return type inside the peer predicate. Script errors.",
    "acting_retry": "Corrected predicate on earlier timing and snapshot code.",
    "starts_BE": "Two inconsistent displacement records. Earlier observer.",
    "starts_BH": "Earlier observer and timing.",
    "rivals_BG": "Early command-replacement diagnostic.",
    "town_BB": "One overlong roster entry truncated. Superseded by block logging.",
    "borrow_BW": "Endpoint and recorded displacement differ by 0.78 m on one soldier.",
    "main_DEHB": "Original observer. Worker 4, overlap lane 3 recorded 44.9521 m but endpoint gain is 45.735 m.",
    "pending_B_Bound": "Four workers stalled on a second setup. They were stopped. The entire comparison is excluded.",
}


def link(path, title):
    return f'<a href="{escape(str(path), quote=True)}">{escape(str(title))}</a>'


def render_row(d, r):
    area, key, label = r["area"], r["run"], r["label"]
    folder = Path(area) / key
    access = [link(folder / "report.md", "Report"), link(folder / "rows.csv", "Rows"),
              link(folder / "plan.json", "Plan"), link(folder / "manifest.json", "Manifest")]
    trace = Path("paths") / (key + ".html")
    if (d / trace).exists():
        access.insert(0, link(trace, "Paths"))
    if area == "launch":
        access.append(link("launch/comparison.md", "Review"))
    else:
        base = Path("prior") if area == "prior/runs" else Path(".")
        result = base / "review" / (key + ".md")
        if (d / result).exists():
            access.append(link(result, "Review"))
        command = Path("commands") / (label + ".log")
        if area == "prior/runs":
            command = Path("prior/console") / (label.removeprefix("prior_") + ".log")
        access.append(link(command, "Console"))
        if r["elapsed"]:
            access.append(link(f"host/{label}.jsonl", "Load"))
    extra = EXCLUDED.get(label, "")
    where = "excluded" if area in ("pilots", "calibration") else "new" if area == "runs" else "archive"
    if where == "excluded":
        check(extra, "unexplained exclusion", label)
    cases = ", ".join(x.split("/")[-1] for x in r["scenarios"].split(", "))
    timing = (str(round(float(r["elapsed"]))) + " s") if r["elapsed"] else "—"
    logs = " ".join(link(folder / name.name, name.name) for name in sorted((d / folder).glob("*-s*.log")))
    return f'''<tr class="match" data-type="{where}">
<td><b>{escape(label)}</b><br><small>{key}</small><br><small>{where}</small></td>
<td><b>{escape(r["base"])} → {escape(r["head"])}</b><br>{escape(r["panel"])}<br>
<small>{r["assignments"]} worker pairs · {timing}</small></td>
<td><span class="bad">{escape(extra)}</span><div class="links">{" ".join(access)}</div>
<details><summary>{escape(cases[:94])}{"…" if len(cases) > 94 else ""}</summary>
<p>{escape(cases)}</p><code>{escape(r["command"])}</code>
<p class="minor">Checkout {r["fixture"]}<br>Mission {r["mission"]}</p>
<div class="links">{logs}</div></details></td></tr>'''


def checks(d):
    out = ['<div class="scroll"><table><tr><th>Branch or stage</th><th>Commands and results</th><th>Worker output</th></tr>']
    for sub in sorted((d / "checks").iterdir()):
        if not sub.is_dir():
            continue
        logs, raw = [], []
        for path in sorted(sub.iterdir()):
            if path.suffix == ".log":
                text = path.read_text(errors="replace")
                tag = re.findall(r"^Verdict:\s*(\w+)", text, re.M)
                tail = " · " + tag[-1] if tag else ""
                logs.append(link(path.relative_to(d), path.stem + tail))
            elif path.is_file():
                raw.append(link(path.relative_to(d), path.name))
        out.append(f'<tr><td>{escape(sub.name)}</td><td class="links">{" ".join(logs)}</td><td class="links">{" ".join(raw)}</td></tr>')
    return "".join(out) + "</table></div>"


def qualification(d):
    """Keep full attempts and focused repetitions separate for each exact revision."""
    batches = {}
    with (d / "tables/qualification.csv").open() as f:
        for row in csv.DictReader(f):
            if row["folder"].startswith("issue_"):
                continue
            key = row["arm"], row["folder"], row["label"]
            batches.setdefault(key, []).append(row)
    shown = []
    for (arm, folder, label), rows in sorted(batches.items()):
        suite = label == "suite" or (label == "reverse" and folder in ("combined_sides","reference_sides"))
        repeated = len(rows) == 10 and any("test_hc_cover_launch" in r["passTests"] + r["fail"] for r in rows)
        if not (suite or repeated):
            continue
        tests = sum(int(r["passed"]) + int(r["failures"]) + int(r["skips"]) for r in rows)
        passed = sum(int(r["passed"]) for r in rows)
        diagnostics = sum(int(r["scriptDiagnostics"]) for r in rows)
        green = sum(int(r["healthy"]) for r in rows)
        failed = sorted({name for r in rows for name in re.findall(r"\btest_\w+", r["fail"] + " " + r["skip"])})
        colour = "more" if green == len(rows) else "bad"
        where = Path("checks") / folder
        logs = link(where / (label + ".log"), folder + "/" + label)
        rpt = link(where / (label + ".rpt"), "RPT")
        hc = str(sum(int(r["hc"]) for r in rows)) if suite else "—"
        name = escape(arm or "Earlier check")
        revision = rows[0]["build"][:9] or "unknown"
        shown.append(f'<tr><td>{name} · <code>{revision}</code><br>{logs} · {rpt}</td>'
                     f'<td>{rows[0]["shards"]}</td><td>{passed}/{tests}</td><td>{hc}</td><td>{diagnostics}</td>'
                     f'<td class="{colour}">{green}/{len(rows)}</td><td>{escape(", ".join(failed))}</td></tr>')
    return ('<p>Full suite attempts and uninstrumented sets of ten including the HC launch panel. '
            'Locality is the separate test_hc_locality result on full suites. Each focused set has its own '
            'assigned checks. Earlier failures still count. See the original logs for each assertion.</p>'
            '<div class="scroll"><table><tr><th>Build and console</th><th>Shards</th><th>Tests passed</th>'
            '<th>Locality</th><th>Script diagnostics</th><th>Clean runs</th><th>Failed or skipped</th></tr>'
            + "".join(shown) + '</table></div><h3>All test and diagnostic files</h3>')


def results(d, selected):
    # All displayed counts come directly from the same paired rows as
    # the downloadable contrasts, including the per-worker direction.
    fields = ("bench", "baseline", "comparison", "scenario", "subset", "metric")
    wanted = {tuple(keys) for _, _, entries in selected for _, *keys in entries}
    with (d / "tables/contrasts.csv").open() as f:
        rows = {}
        for row in csv.DictReader(f):
            key = tuple(row[k] for k in fields)
            if key in wanted:
                rows[key] = row
            # Present either orientation without changing the measured
            # sides or duplicating a worker in the source table.
            reverse = (key[0], key[2], key[1], *key[3:])
            if reverse != key and reverse in wanted:
                def invert(k):
                    return str(-int(row[k])) if row[k] else ""
                rows[reverse] = dict(row, baseline=key[2], comparison=key[1],
                                     before=row["after"], after=row["before"],
                                     gains=row["losses"], losses=row["gains"],
                                     baseDelta=invert("headDelta"), headDelta=invert("baseDelta"))
    check(wanted == set(rows), "unknown result", wanted - set(rows))
    with (d / "tables/ledger.csv").open() as f:
        measured = [r for r in csv.DictReader(f) if r["area"] in ("runs", "prior/runs")]
    html = ['<section id="results"><h2>Matched comparisons</h2>',
            '<p>Each line uses the same assigned lanes on both builds. Gains and losses count changes in either direction. '
            'Missions count separate pairs of workers. Several lanes share each one. The two differences count net gains '
            'when the reference ran on the base and head sides respectively. Open a result to see its source missions.</p>']
    for title, note, entries in selected:
        html.append(f'<h3>{escape(title)}</h3><p>{escape(note)}</p><div class="scroll"><table>'
                    '<tr><th>Observed result</th><th>Reference</th><th>Comparison</th>'
                    '<th>Gains</th><th>Losses</th><th>Missions</th><th>Δ base / head</th></tr>')
        for label, *keys in entries:
            m = rows[tuple(keys)]
            n, a, b = int(m["matched"]), int(m["before"]), int(m["after"])
            check(m["statistic"] == "sum" and m["gains"] and m["losses"] and
                  int(m["gains"]) - int(m["losses"]) == b - a and 0 <= a <= n and 0 <= b <= n,
                  "expected paired binary contrast", keys)

            def bar(arm, value):
                return (f'<td><b>{escape(arm)}</b> &nbsp;{value} / {n}'
                        f'<div class="track"><span style="width:{value/n*100:.2f}%"></span></div></td>')
            detail = ' · '.join((m["bench"].removeprefix("bench_"), m["scenario"], m["subset"]))
            sources = []
            for entry in measured:
                if {entry["base"], entry["head"]} != {m["baseline"], m["comparison"]}:
                    continue
                if m["bench"] + "/" + m["scenario"] not in entry["scenarios"].split(", "):
                    continue
                page = "paths/" + entry["run"] + ".html"
                sources.append(link(page + "#" + m["scenario"] + "-1-0", entry["label"]))
            check(sources, keys, "no source mission")
            delta = " / ".join(f'{int(m[s]):+d}' if m[s] else '—' for s in ("baseDelta", "headDelta"))
            html.append(f'<tr><td><details><summary>{escape(label)}<br><small>{escape(detail)}</small></summary>'
                        f'<div class="links">{" ".join(sources)}</div></details></td>'
                        + bar(m["baseline"], a) + bar(m["comparison"], b)
                        + f'<td>{m["gains"]}</td><td>{m["losses"]}</td><td>{m["missions"]}</td><td>{delta}</td></tr>')
        html.append('</table></div>')
    html.append('<p><a href="tables/contrasts.csv">All paired results, worker ranges and run orders</a></p></section>')
    return "".join(html)


def launch_cases(d, records, panels):
    """Show the 17 original cases side by side. Each build gets its own direct B control."""
    if not panels:
        return ""
    with (d / "tables/shelter.csv").open() as f:
        rows = list(csv.DictReader(f))
    by_label = {r["label"]: r for r in records}
    samples = {}
    sources = []
    cases, mission = None, None
    for arm, left, right in panels:
        sample = {}
        links = []
        for label, before, after in [(left, "B", arm), (right, arm, "B")]:
            record = by_label[label]
            check((record["base"], record["head"]) == (before, after) and record["area"] == "runs",
                  label, "launch orientation")
            mission = mission or record["mission"]
            check(record["mission"] == mission, label, "mixed launch missions")
            links.append(link("runs/" + record["run"] + "/rows.csv", label))
            for build in (before, after):
                group = [r for r in rows if r["run"] == record["run"] and r["build"] == build]
                names = [(r["scenario"], r["case"], r["point"]) for r in group]
                cases = cases or names
                check(len(set(names)) == len(names) == 17 and set(names) == set(cases), label, build, "launch cases")
                for r in group:
                    sample.setdefault(r["case"], {}).setdefault(build, []).append(r)
        samples[arm] = sample
        sources.append(f'<b>{escape(arm)}</b> · {" / ".join(links)}')
    title = "The original 17 challenges"
    html = [f'<section id="launch"><h2>{title}</h2>',
            '<p>Each column compares the development build <b>B</b> with one alternative. '
            'Two observations per cell, one with each build first. '
            'Read counts from left to right as <b>B → alternative</b>. '
            'Each pair has its own B workers on the same stock mission. '
            'Both requires shelter and the order on the same soldier. '
            'The first two breakdowns use the eleven cases that lost screening in the original release comparison. '
            'Order gain refers to that actor alone. The fresh control can behave differently.</p>',
            '<div class="scroll"><table><tr><th>Actor and later obligation</th>']
    for arm in samples:
        html.append(f'<th>B → {escape(arm)}</th>')
    html.append('</tr>')

    def cell(arm, names):
        def total(build, key):
            return sum(int(r[key]) for name in names for r in samples[arm][name][build])
        out = []
        for name, field in (("Shelter", "shelter"), ("Order", "obeyed"), ("Both", "protectedOrder")):
            before, after = total("B", field), total(arm, field)
            value = f'{name} {before} → {after}'
            if after != before:
                cls = 'more' if after > before else 'bad'
                value = f'<b class="{cls}">{value}</b>'
            out.append(value)
        return '<td style="white-space:nowrap">' + '<br>'.join(out) + '</td>'

    names = [name for _, name, _ in cases]
    html.append('<tr><td><b>Actor totals out of 34</b></td>' +
                ''.join(cell(arm, names) for arm in samples) + '</tr>')
    for kind, title, n in (("lost only", "Lost shelter, no order gain", 5),
                            ("lost with order gain", "Lost shelter, order gained", 6),
                            ("screen on both", "Both originally screened", 5),
                            ("neither screened", "Neither originally screened", 1)):
        subset = [name for name in names if samples[panels[0][0]][name]["B"][0]["history"] == kind]
        check(len(subset) == n, kind, subset)
        html.append(f'<tr><td><b>{title}</b><br>out of {2*n}</td>' +
                    ''.join(cell(arm, subset) for arm in samples) + '</tr>')
    for _, name, point in cases:
        duty = "fixed point" if point == "1" else "turn"
        html.append(f'<tr><td>{escape(name)} · {duty}</td>' + ''.join(cell(arm, [name]) for arm in samples) + '</tr>')
    html.append('</table></div><p>The stock observer scores sustained screening and the assigned actor’s later travel. '
                'An order also requires the corresponding plan and over 10 m in the required direction. '
                'It does not score the complete group here. '
                'See <a href="tables/shelter.csv">the assigned actors</a> for choices, starts and partner fields.</p>')
    html.append('<div class="links">' + '<br>'.join(sources) + '</div></section>')
    return ''.join(html)


def playtest(d, guidance):
    # Only advertise archives rebuilt from their own commits. Some are
    # intentionally incompatible experiments and need a visible warning.
    entries = json.loads((d / "builds/play.json").read_text())
    builds = {record["label"]: record for record in entries}
    check(len(builds) == len(entries) == len(guidance) and set(builds) == set(guidance), "playtest choices")
    items = ['<section id="play"><h2>Private playtest builds</h2>',
             '<p>Extract one unsigned build and use the same CBA settings. '
             'Start with the <a href="PLAY.md">comparison guide</a> and '
             '<a href="observation/CoverObservation.VR.zip">eight scenes with a pair</a>. '
             'Use <a href="patrol/CoverPatrol.Altis.zip">the six-member patrol</a> on the two Altis approaches. '
             'No release decision has been made.</p>',
             '<div class="scroll"><table><tr><th>Load one</th><th>Use</th><th>What to watch</th></tr>']
    for label, (use, note) in guidance.items():
        m = builds[label]
        check(m["revision"] == run.PINS[label], label, "wrong playtest revision")
        items.append('<tr><td>' + link('builds/' + m["file"], label + ' · ZIP') +
                     f'<br><code>{m["revision"][:12]}</code></td><td>{escape(use)}</td><td>{escape(note)}</td></tr>')
    items.append('</table></div><p><a href="diffs/index.json">Verified source comparisons</a> · '
                 '<a href="builds/play.json">All hashes</a></p></section>')
    return "".join(items)


def elapsed(d, selections):
    if not selections:
        return ""
    with (d / "tables/offer_times.csv").open() as f:
        data = [x for x in csv.DictReader(f) if x["role"] == "all"]
    blocks = ['<section id="time"><h2>How long did protection take?</h2>'
              '<p>Count every original soldier. Start timing only when both builds scored a cover option under '
              'incoming fire and left at least eleven seconds to observe a full screen. Each late or missing screen '
              'costs ten seconds in the mean. The direct column requires the first offer’s own task. The duty '
              'column also requires the actor to travel on the correct mission order after pressure eased.</p>'
              '<p>Earlier shelter can change which actors still have this opportunity. '
              'These are matched observations in each row pair. Compare the full assignments above as well.</p>']
    for title, a, b in selections:
        group = [x for x in data if {x["baseline"], x["comparison"]} == {a, b}
                 and x["bench"] in ("bench_pressure", "bench_march", "bench_town")]
        check(group, a, b, "missing timings")
        blocks.append(f'<details><summary>{escape(title)}</summary><div class="scroll"><table>'
                      '<tr><th>Scene</th><th>Build</th><th>Actors</th><th>Offer</th><th>Matched</th>'
                      '<th>Admitted</th><th>Issued</th><th>By 5 s</th><th>By 10 s</th><th>Direct ≤10 s</th>'
                      '<th>≤10 s + duty</th><th>Mean</th></tr>')
        for r in group:
            arm = r["baseline" if r["arm"] == "before" else "comparison"]
            if a == b:
                arm += " " + ("base" if r["arm"] == "before" else "head")
            cells = [r["scenario"], arm, r["n"], str(int(r["n"]) - int(r["absent"])), r["matched"]]
            cells.extend(r[k] if int(r["matched"]) else "—" for k in
                         ("admitted", "call", "by5", "by10", "direct10", "duty10"))
            cells.append(r["mean10"] + " s" if r["mean10"] else "—")
            blocks.append("<tr>" + "".join(f"<td>{escape(s)}</td>" for s in cells) + "</tr>")
        blocks.append("</table></div></details>")
    return "".join(blocks) + "</section>"


def overview(d):
    with (d / "tables/finalists.csv").open() as f:
        data = [r for r in csv.DictReader(f) if r["arm"] == "direct"]
    names = sorted({row["build"] for row in data})
    missions = 4 * (len(names) - 1)
    lines = ['<section id="matrix"><h2>Four finalists on the same missions</h2>'
             '<p><a href="workers.html">Compare two builds by mission, with controls and paths →</a></p>'
             '<p>Every build faced all the others in each order. Two worker pairs per order. Each row '
             f'covers {missions} server missions, including soldiers who never chose cover. These builds share '
             'the same comparison design. Same-build controls and later experiments are separate. '
             'Select a build name for its direct comparison with B. Selecting B shows the control.</p>'
             '<p>Pair success requires an approached screen by each member and the later group order. '
             'The supplied three-cue exercise requires success on the three first choices and correct '
             'travel by everyone. Exposed and blind hold are seconds per soldier during contact. '
             'Read prolonged holds alongside later activity and the result of the turn.</p>']
    for scenario, cues, title in (
        ("encounter", "0", "Unprompted encounter"),
        ("battle", "0", "Moving pair"),
        ("column", "0", "Moving six"),
        ("streetsA", "0", "Six in town A"),
        ("streetsB", "0", "Six in town B"),
        ("overlap", "0", "Supplied overlapping opportunities"),
        ("synchronous", "3", "Three independent cues with hops enabled"),
        ("walking", "3", "Three independent cues with hops disabled"),
    ):
        rows = [r for r in data if r["scenario"]==scenario and r["cues"]==cues]
        check(len(rows)==len(names) and all(int(r["missions"])==missions for r in rows), title, "matrix")
        joint = all(r["joint"] for r in rows)
        caption = ("Three + duty" if cues == "3" else "Pair + duty") if joint else "Screen + duty"
        lines.append(f'<details{" open" if scenario == "encounter" else ""}><summary>{title}</summary>'
                     f'<div class="scroll"><table><tr><th>Build</th><th>Leader</th><th>Others</th><th>{caption}</th>'
                     '<th>Group order</th><th>Old goal</th><th>Exposed</th><th>Blind hold</th></tr>')
        for name in names:
            row, = [r for r in rows if r["build"]==name]
            ratio = lambda k,n: f'{row[k]} / {row[n]}'
            cells = [name,ratio("leadersScreen","leaders"),ratio("followersScreen","followers"),
                     ratio("joint","groups") if joint else ratio("screenOrder","actors"),
                     ratio("groupOK","groups"),ratio("old","actors"),
                     f'{float(row["exposed"]):.1f} s',f'{float(row["blindStill"]):.1f} s']
            query = urlencode(dict(left="B", right=name, scene=scenario+cues,
                                   metric="joint" if joint else "screenOrder"))
            link = f'<a href="workers.html?{escape(query)}">{escape(name)}</a>'
            lines.append('<tr><td>' + link + '</td>' + ''.join(f'<td>{escape(x)}</td>' for x in cells[1:]) + '</tr>')
        lines.append('</table></div></details>')
    lines.append('<p>In the six-member patrols screen + duty counts individual soldiers who both reached a '
                 'screen and travelled on the next order. Old goal includes followers of a leader travelling '
                 'to the old destination. Compare the <a href="tables/finalists.csv">four with controls</a>, '
                 '<a href="tables/initial_cohort.csv">original five builds</a>, '
                 '<a href="tables/cohort.csv">all six</a> '
                 'and <a href="tables/contact_missions.csv">original mission slices</a>. '
                 'Each mission contributes both cue counts in the three-cue exercise.</p></section>')
    return ''.join(lines)


def repetitions(d):
    with (d / "tables/encounters.csv").open() as f:
        data = [r for r in csv.DictReader(f) if r["phase"] in ("discovery","confirmation","recent")]
    result = ['<section id="repeat"><h2>Would the live result repeat?</h2>'
              '<p>These encounters have nine pairs per worker, a live opponent and no imposed reaction. '
              'Each line compares the same assignments. Read the original chest screen and the additional '
              'approach check separately. The latter also requires a second blocked line. '
              'Joint means both soldiers screened and taking the new turn.</p>'
              '<p>The W / T / L counts show how many independent paired workers gave the first listed build '
              'more, equal or fewer joint successes. The two differences show its joint margins when run as '
              'base and head. A build against itself keeps the two sides in their original order.</p>']
    first = [("CEH",candidate) for candidate in ("Recovery","Guarded","Combined","CEH")] + [("Recovery","Recovery")]
    extra = sorted({(r["build"],r["head"] if r["side"]=="base" else r["base"]) for r in data
                    if r["phase"]=="recent" and r["build"] not in ("CEH","Guarded")})
    for a,b in first+extra:
        result.append(f'<details><summary>{escape(a)} and {escape(b)}</summary><div class="scroll"><table>'
                      '<tr><th>Set</th><th>Screen</th><th>Pairs</th><th>Leader</th><th>Partner</th><th>Joint</th>'
                      '<th>Group order</th><th>Replays</th><th>W / T / L</th><th>Δ base / head</th></tr>')
        for phase, title in (("discovery","First"), ("confirmation","Confirmation"), ("recent","Return test")):
            for detail, criterion in (("1","Approach"), ("0","Original")):
                records = [r for r in data if r["build"]==a and {r["base"],r["head"]}=={a,b}
                           and (a!=b or r["side"]=="base") and r["detail"]==detail and r["phase"]==phase]
                if not records:
                    continue
                def score(key):
                    a1 = sum(int(r[key]) for r in records)
                    a2 = a1 - sum(int(r[key+"Delta"]) for r in records)
                    return f"{a1} / {a2}"
                diff = [int(r["jointDelta"]) for r in records]
                signs = f"{sum(x>0 for x in diff)} / {diff.count(0)} / {sum(x<0 for x in diff)}"
                delta = []
                for side in ("base","head"):
                    subset = [int(r["jointDelta"]) for r in records if r["side"]==side]
                    delta.append(f"{sum(subset):+d}" if subset else "—")
                cells = [title, criterion, str(sum(int(r["n"]) for r in records))]
                cells += [score(key) for key in ("leaders","partners","joint","obedient","changedToReplay")]
                cells.extend([signs, " / ".join(delta)])
                result.append('<tr>' + ''.join(f'<td>{escape(x)}</td>' for x in cells) + '</tr>')
        result.append('</table></div></details>')
    result.append('<p>Replays count an earlier shared claim, self-follow, and a later private replay of '
                  'the same XY by the leader. See <a href="tables/journeys.csv">each repeated route</a> '
                  'for the precise sequence and the partner’s state. The two screen definitions can give '
                  'different comparisons. Keep the controls with both.</p></section>')
    return ''.join(result)


def live(d, comparisons):
    if not comparisons:
        return ""
    with (d / "tables/incidence.csv").open() as f:
        data = [r for r in csv.DictReader(f) if r["bench"] in ("bench_pressure","bench_march","bench_town")
                and r["scenario"] in ("encounter","battle","column","streetsA","streetsB")]
    lines = ['<section id="live"><h2>What happened in ordinary contact?</h2>'
             '<p>All original actors, with no scripted cue. A screen requires approach to a real destination and '
             'one continuous second behind cover. Pair success requires both screens and the group order. The next order requires over 10 m of progress by every member '
             'and the correct formation. Use the separate near-goal checks for early finishes.</p>'
             '<p>Seconds are means per soldier. Still counts low speed while exposed. Blind hold counts '
             'low speed during an owned stop without observed sight. Later fire counts soldiers who fired '
             'after a qualifying second and before withdrawal. Lull gain is progress toward the earlier objective.</p>']
    labels = dict(encounter="Pair", battle="Field pair", column="Six in VR", streetsA="Town A", streetsB="Town B")
    for title, a, b in comparisons:
        pool = [r for r in data if {r["baseline"], r["comparison"]} == {a, b}]
        check(pool, a, b, "missing live outcome")
        lines.append(f'<details><summary>{escape(title)}</summary><div class="scroll"><table>'
                     '<tr><th>Scene</th><th>Build</th><th>Leader</th><th>Other soldiers</th><th>Group order</th><th>Pair success</th>'
                     '<th>Exposed</th><th>Still</th><th>Blind hold</th><th>Later fire</th><th>Lull gain</th></tr>')
        for r in sorted(pool, key=lambda x: (list(labels).index(x["scenario"]),x["build"]!=a,x["arm"]!="before")):
            name = r["build"]
            if a == b:
                name += " " + ("base" if r["arm"] == "before" else "head")
            ratio = lambda k, n: f'{r[k]} / {r[n]}'
            cells = [labels[r["scenario"]], name, ratio("leaderScreen","leaderN"), ratio("followersScreen","followersN"),
                     ratio("groupOK","groups"), ratio("bothOK","groups") if r["actors"] == str(2*int(r["groups"])) else "—"]
            cells += [f'{float(r[k]):.1f} s' for k in ("exposed","still","blindStill")]
            cells += [ratio("firedAfter","actors"), f'{float(r["lullGain"]):.1f} m']
            lines.append('<tr>' + ''.join(f'<td>{escape(x)}</td>' for x in cells) + '</tr>')
        lines.append("</table></div></details>")
    lines.append('<p>Each build pair pools its direct runs, including confirmations. The '
                 '<a href="tables/encounters.csv">worker table</a> separates the two phases and records the '
                 'corresponding outcomes with the lighter observer. Different comparisons use different draws.</p>')
    return ''.join(lines) + '</section>'


def cost_summary(d, names):
    if not names:
        return ""
    with (d / "tables/workloads.csv").open() as f:
        work = [r for r in csv.DictReader(f) if set(r["pair"].split("-")) <= set(names)]
    with (d / "tables/dispatch.csv").open() as f:
        calibration = [r for r in csv.DictReader(f) if set(r["pair"].split("-")) <= set(names)]
    result = ['<section id="cost"><h2>Work and responsiveness</h2>'
              '<p>Only measurements between the listed builds, including identical-build controls. Each opening uses '
              '60 soldiers across nine groups. The light clock includes the original reaction, with no nested '
              'timers. The instrumented twin counts searches, active group callbacks and acceptance of first '
              'movement. Counts of searches and command events are means per mission. Leader delay includes scheduler time and requires a start.</p>'
              '<div class="scroll"><table><tr><th>Build</th><th>Light missions</th><th>Cue burst</th><th>Per cue</th>'
              '<th>Timed missions</th><th>Searches</th><th>Command events</th><th>Leaders accepted</th><th>Time to issue</th></tr>']
    def mean(rows, k):
        return sum(float(r[k]) for r in rows) / len(rows)
    for name in names:
        light, timed = [[r for r in work if r["build"]==name and r["scenario"]==case] for case in ("light","timed")]
        check(light and timed, name, "missing live timing")
        leaders = sum(int(r["leaderAccepted"]) for r in timed)
        total = sum(float(r["leaderSeconds"] or 0)*int(r["leaderAccepted"]) for r in timed)
        cells = [name, str(len(light)), f'{mean(light,"burstMS"):.1f} ms', f'{mean(light,"reactionUS")/1000:.2f} ms',
                 str(len(timed)), f'{mean(timed,"searchCalls"):.1f}', f'{mean(timed,"commandCalls"):.1f}',
                 f'{leaders} / {len(timed)*9}', f'{total/leaders:.3f} s' if leaders else "—"]
        result.append('<tr>' + ''.join(f'<td>{escape(x)}</td>' for x in cells) + '</tr>')
    result.append('</table></div><h3>Isolated work per call</h3><p>Microseconds, including call overhead. '
                  'After warming the records each inactive group runs four rotated blocks of 256 calls. '
                  'Attached and isolated refer to the actual native formation count at measurement.</p>'
                  '<div class="scroll"><table><tr><th>Build</th><th>Group size</th><th>Empty</th><th>Attached plan</th>'
                  '<th>Isolated plan</th><th>Idle MOVE event</th><th>Repeat registration</th></tr>')
    for n in ("2", "6", "12"):
        for name in names:
            sample = [r for r in calibration if r["build"] == name and r["size"] == n and r["aligned"] == "1"]
            alone = [r for r in sample if r["attached"] == "1"]
            together = [r for r in sample if r["attached"] == n]
            check(sample and alone and together, name, n, "dispatch conditions")
            cells = [name,n] + [f'{mean(rs,k):.1f}' for rs,k in [(sample,"emptyUS"),(together,"matchUS"),
                     (alone,"matchUS"),(sample,"commandUS"),(sample,"installUS")]]
            result.append('<tr>' + ''.join(f'<td>{escape(x)}</td>' for x in cells) + '</tr>')
    result.append('</table></div><p><a href="tables/workloads.csv">Per-mission costs</a> include the separate '
                  'edited-objective trial. <a href="tables/calls.csv">Per-call clocks</a> overlap and can round '
                  'to zero. Count delayed starts and frame crossings separately from uninterrupted work.</p></section>')
    return ''.join(result)


def create(d, output):
    with (d / "tables/ledger.csv").open() as f:
        records = list(csv.DictReader(f))
    new = [r for r in records if r["area"] == "runs"]
    count = sum(int(r["assignments"]) for r in new)
    excluded = sum(r["area"] in ("calibration","pilots") for r in records)
    review = sorted((d / "comparisons/final").glob("*.md"))
    items = json.loads((d / "guide.json").read_text())
    out = [page("Cover during an editable MOVE"),
           '''<style>.links a{display:inline-block;margin:1px 14px 4px 0}
.track{height:6px;background:#d9e4de;border-radius:3px;margin:5px 4px 3px 0;min-width:110px}
.track span{display:block;height:100%;background:#59716b;border-radius:3px}
#results td:nth-child(3) .track span{background:#007365}
#results th:first-child{width:40%}#results th:nth-child(2),#results th:nth-child(3){width:17%}
.more{color:#00603f}header{margin-top:12px}.lead{font-size:18px}.big{font-size:28px;display:block}
.tag{letter-spacing:1.6px;text-transform:uppercase;color:#3c685b;font-size:12px}
.scores{display:flex;gap:32px;flex-wrap:wrap;margin:20px 0 0}
td:first-child,td:nth-child(2){min-width:152px}.match td{padding:12px 9px}
.match details{border:0;padding:2px 0;background:none}.match summary{font-weight:400}
.match .minor{overflow-wrap:anywhere}.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(260px,1fr));gap:10px}
.match:nth-child(odd){background:#edf1ed}summary{overflow-wrap:anywhere}</style>
<div class="tag">bCombat · Dedicated server · Arma 3 2.22</div>
<nav><a href="#play">Playtest</a><a href="#matrix">Builds</a><a href="workers.html">Compare missions</a><a href="#repeat">Live repeats</a><a href="#live">Live contact</a><a href="#results">Matched results</a><a href="#time">Delay</a><a href="#cost">Runtime</a><a href="#launch">17 challenges</a><a href="orders.html">Missed orders</a><a href="#examples">Trace guide</a><a href="#tables">Data</a><a href="#reviews">Analyzer</a>
<a href="#checks">Checks</a><a href="#runs">Run finder</a></nav>
<header><h1>Cover during an editable MOVE</h1>''',
           f'<p class="lead">{escape(items["summary"])}</p>',
           '<div class="links">' + " ".join(link(path, text) for path, text in items["links"]) + '</div>',
           f'<div class="scores"><div><b class="big">{len(new)}</b>new comparisons</div>'
           f'<div><b class="big">{count}</b>new worker pairs</div>'
           f'<div><b class="big">{len(review)}</b>analyzer comparisons</div>'
           f'<div><b class="big">{excluded}</b>excluded runs</div></div></header>']
    out.append(playtest(d, items["play"]))
    out.append(overview(d))
    out.append(repetitions(d))
    out.append(live(d, items.get("timing", [])))
    out.append(results(d, items["results"]))
    out.append(elapsed(d, items.get("timing", [])))
    out.append(cost_summary(d, items.get("runtime", [])))
    out.append(launch_cases(d, records, items["launch"]))
    out.append('<section id="examples"><h2>Inspect individual paths through the turn</h2><div class="grid">')
    for title, note, label, scene, rep, trial in items["examples"]:
        record, = [r for r in records if r["label"] == label]
        file = f'paths/{record["run"]}.html'
        target = f"{scene}-{rep}-{trial}"
        check(f'id="{target}"' in (d / file).read_text(), title, target)
        out.append(f'<article><small>{escape(scene)} · {rep} · lane {trial}</small>'
                   f'<h3>{link(file + "#" + target, title)}</h3><p>{escape(note)}</p>'
                   f'<small>{escape(label)} · {record["run"]}</small></article>')
    out.append('</div></section><section id="tables"><h2>Tables and build keys</h2><div class="grid">')
    for path in sorted((d / "tables").glob("*.csv")):
        desc = DESCRIPTIONS.get(path.stem, path.stem.replace("_", " ").capitalize())
        out.append(f'<div>{link(path.relative_to(d), desc)} <small>· {path.stat().st_size / 1e6:.2f} MB</small></div>')
    out.append('</div><h3>Portable selections</h3><div class="grid">')
    for group in items["selections"]:
        name = group["name"]
        out.append('<div>' + link(Path("collections") / name / "index.json", name)
                   + ' · ' + escape(group["purpose"]) + '</div>')
    out.append('</div><details><summary>Game revisions and addon PBO digests</summary><div class="scroll"><table>')
    pins = json.loads((HERE / "pins.json").read_text())
    for label, rev in run.PINS.items():
        out.append(f'<tr><td>{escape(label)}</td><td><code>{rev}</code></td><td><code>{pins["builds"][label][1]}</code></td></tr>')
    out.append('</table></div></details></section><section id="reviews"><h2>Analyzer comparisons</h2>'
               '<p>The reference comes first in each name. Compare like fixtures. Historical, calibration and new runs are identified below.</p><div class="grid">')
    for path in review:
        out.append('<div>' + link(path.relative_to(d), path.stem) + ' · ' + link(path.with_suffix(".json").relative_to(d), "JSON") + '</div>')
    out.append('</div></section><section id="checks"><h2>Builds, regressions and locality</h2>'
               '<p>Initial failing checks are preserved alongside later revisions. Use the report for the reason, exact build and final verification.</p>')
    out.append(qualification(d))
    out.append(checks(d))
    out.append('''</section><section id="runs"><h2>Run finder</h2>
<p>Arrows below show actual base and head order. Use the disclosure for the exact command and worker logs.
Original launch bundles have four files. Six earlier return comparisons include their original worker logs.</p>
<label>Filter <input id="filter" type="search" placeholder="Run, case or build"></label>
<select aria-label="Source" id="source"><option value="">All sources</option>
<option value="new">New comparisons</option><option value="archive">Prior evidence</option>
<option value="excluded">Excluded runs</option></select> <output id="total"></output>
<div class="scroll"><table><tr><th>Run</th><th>Builds</th><th>Evidence</th></tr>''')
    for r in sorted(records, key=lambda r: (r["area"] != "runs", r["label"])):
        out.append(render_row(d, r))
    out.append('''</table></div></section><a href="#">Back to top</a>
<script>
const field=document.querySelector('#filter'),source=document.querySelector('#source');
function search(){
 let shown=0;
 for (const row of document.querySelectorAll('tr.match')){
   row.hidden=Boolean((source.value&&row.dataset.type!==source.value)||!row.textContent.toLowerCase().includes(field.value.toLowerCase()));
   if (!row.hidden) shown++;
 }
 document.querySelector('#total').textContent=shown+' runs';
}
field.addEventListener('input',search);source.addEventListener('change',search);search();
</script></body></html>''')
    output.write_text("\n".join(out) + "\n")


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("archive", type=Path)
    p.add_argument("output", type=Path)
    args = p.parse_args()
    create(args.archive, args.output)
