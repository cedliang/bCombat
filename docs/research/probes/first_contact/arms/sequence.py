"""Second by second after the ambushers' first round: rounds, posture, knowledge and sight, and the chain to the first shot.

    python3 -I sequence.py DIR ARM[,ARM...]        # arms as read_arms.py names them, plus native and off

The first tables are means over living soldiers' samples. The chain gives, per soldier, the median time of the first close
pass, of knowing the shooter (knowledge 4), of the first request to lie down, of lying down and of the first shot, and
then the wait from knowing to the first shot by the posture the soldier was in when he came to know.
"""
from collections import defaultdict
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
import read_arms  # noqa: E402

SECONDS = 19


def median(values):
    values = sorted(v for v in values if v is not None)
    return values[len(values) // 2] if values else float("nan")


folder, arms = Path(sys.argv[1]), sys.argv[2].split(",")
squads, rounds, samples = defaultdict(int), defaultdict(float), defaultdict(float)
share = {name: defaultdict(float) for name in ("prone", "knowing the shooter", "with a shooter in sight")}
chain = defaultdict(list)
for path in sorted(folder.glob("*.rpt")):
    for squad in read_arms.read(path):
        launch = squad["meta"]["launch"]
        arm = squad["arm"] if launch == "mixed" else launch
        start = min((min(v) for (kind, who), v in squad["ev"].items() if kind == "shot" and who >= 10 and v), default=None)
        if arm not in arms or start is None:
            continue
        squads[arm] += 1
        soldiers = defaultdict(list)
        for row in squad["rows"]:
            soldiers[row["idx"]].append(row)
            second = int(row["t"] - start) if row["t"] >= start else -1
            if 0 <= second < SECONDS:
                samples[arm, second] += 1
                share["prone"][arm, second] += row["stance"] == "P"
                share["knowing the shooter"][arm, second] += row["know"] >= 3.9
                share["with a shooter in sight"][arm, second] += row["sees"] > 0
        for who in range(6):
            for t in squad["ev"]["shot", who]:
                if 0 <= t - start < SECONDS:
                    rounds[arm, int(t - start)] += 1
        for who, rows in soldiers.items():
            knows = next((r for r in rows if r["know"] >= 3.9), None)
            shot = min((t for t in squad["ev"]["shot", who] if t >= start), default=None)
            passed = min(squad["ev"]["pass", who], default=None)
            chain[arm].append(dict(
                passed=None if passed is None else passed - start,
                knows=knows and knows["t"] - start,
                asked=next((r["t"] - start for r in rows if r["upos"] == "Down"), None),
                down=next((r["t"] - start for r in rows if r["stance"] == "P"), None),
                shot=None if shot is None else shot - start,
                stance=knows["stance"] if knows else "-",
                aim=knows["aim"] if knows else None,
                sees=bool(knows and knows["sees"] > 0)))

print("rounds per soldier in each second")
for arm in arms:
    print(f"  {arm:14s}" + " ".join(f"{rounds[arm, k] / (6 * squads[arm]):5.2f}" for k in range(SECONDS)))
for name, table in share.items():
    print("share " + name)
    for arm in arms:
        print(f"  {arm:14s}" + " ".join(f"{table[arm, k] / max(1, samples[arm, k]):5.2f}" for k in range(SECONDS)))
print("chain to the first shot, median seconds")
for arm in arms:
    rows = chain[arm]
    early = lambda key: sum(r[key] is not None and r[key] < 6 for r in rows) / len(rows)
    print(f"  {arm:14s} n={len(rows)}  first pass {median([r['passed'] for r in rows]):.2f}  "
          f"asked to lie {median([r['asked'] for r in rows]):.2f} ({early('asked'):.0%} in 6 s)  "
          f"lies {median([r['down'] for r in rows]):.2f} ({early('down'):.0%} in 6 s)  "
          f"knows {median([r['knows'] for r in rows]):.2f}  first shot {median([r['shot'] for r in rows]):.2f}")
    for stance, word in (("S", "standing"), ("C", "crouching"), ("P", "lying")):
        some = [r for r in rows if r["stance"] == stance and r["knows"] < 8]
        if len(some) > 20:
            wait = median([99 if r["shot"] is None else r["shot"] - r["knows"] for r in some])
            print(f"      {len(some) / len(rows):4.0%} came to know while {word}: aim {median([r['aim'] for r in some]):.0f} deg off, "
                  f"{sum(r['sees'] for r in some) / len(some):.0%} with sight, {wait:.2f} s to the first shot")
