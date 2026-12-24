"""Join author timings and index replay disagreements. Does not launch Arma."""
import csv
from pathlib import Path

HERE = Path(__file__).resolve().parent
HEADER = "part|action|arm|stance|method|server fps|machine|valid|attempted|median s|min s|max s|build|replay command".split("|")


def table(path):
    with path.open() as stream:
        yield from csv.DictReader(stream, delimiter="\t")


def key(row):
    return tuple(row[k] for k in HEADER[:7])


def fresh_rows(letter):
    for row in table(HERE / "review" / letter / "comparison.tsv"):
        if row.get("source", "cells") not in ("cells", "cell"):
            continue
        row = {k.replace("_", " "): v for k, v in row.items()}
        if letter == "f":
            row["part"] = "F"
            row["action"] = row["figure"]
        if letter == "g":
            row.update({"part": "G", "stance": "standing", "machine": "server", "server fps": row["fps"]})
        if letter in ("f", "g"):
            for field in ("median", "min", "max"):
                row[f"fresh {field} s"] = row[f"fresh {field}"]
        if letter == "a":
            row["verdict"] = row["result"]
            for field in HEADER[7:12]:
                row["fresh " + field] = row["replay " + field]
        yield key(row), [row["fresh " + field] for field in HEADER[7:12]] + [row["verdict"]]


def add_order_delays(results):
    # The wounded probe also recorded request-to-command time, outside the
    # common clock. Each eligible soldier crossed both thresholds in this panel.
    details = {(r["stance"], r["method"], r["fps"]): r for r in table(HERE / "e" / "details.tsv")
               if r["arm"] == "bcombat"}
    for r in table(HERE / "e" / "cells.tsv"):
        if r["arm"] != "bcombat" or r["action"] != "Wounded 2 m":
            continue
        d = details.pop((r["stance"], r["method"], r["server fps"]))
        assert r["valid"] == d["speeds"]
        r["action"] = "Wounded cover request to issue"
        for field in ("median", "min", "max"):
            r[field + " s"] = d[field + "_request_to_issue_s"]
        results.append(list(r.values()))
    assert not details


def main():
    results, misses = [HEADER], [HEADER[:12] + ["fresh " + k for k in HEADER[7:12]] + ["verdict"]]
    for letter in "abcdefgh":
        fresh = list(fresh_rows(letter))
        replay = dict(fresh)
        assert len(replay) == len(fresh)
        for row in table(HERE / letter / "cells.tsv"):
            assert list(row) == HEADER and row["part"] == letter.upper()
            assert 0 <= int(row["valid"]) <= int(row["attempted"])
            assert row["arm"] in ("floor", "arma", "bcombat")
            assert row["server fps"] in ("30", "60") and row["machine"] in ("server", "headless client")
            if int(row["valid"]):
                assert 0 <= float(row["min s"]) <= float(row["median s"]) <= float(row["max s"])
            else:
                assert not any(row[k] for k in HEADER[9:12])
            values = list(row.values())
            results.append(values)
            comparison = replay.pop(key(row))
            if comparison[-1] not in ("reproduced", "reproduced miss"):
                misses.append(values[:12] + comparison)
        assert not replay
        if letter == "e":
            add_order_delays(results)
    for filename, data in (("results.tsv", results), ("timing_exceptions.tsv", misses)):
        with (HERE / filename).open("w") as stream:
            csv.writer(stream, delimiter="\t", lineterminator="\n").writerows(data)
        print(filename, len(data)-1)


if __name__ == "__main__":
    main()
