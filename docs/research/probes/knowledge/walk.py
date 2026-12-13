"""Guard continuous occlusion and compare final perception with actual course after a turn."""
from math import dist
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from records import read


def analyze(path):
    meta, rows = read(path)
    assert meta["params"][1] in ["walk", "mirror"]
    assert rows[-1][0] == "walkChecks"
    for i, arm in enumerate(["clear", "wall", "deaf", "blind"]):
        seq = [x for x in rows if x[0] == "walk" and x[1] == i]
        assert len(seq) == rows[-1][1]
        move = [x for x in seq if x[2] == "move"]
        end = move[-1]
        turn = next(x for x in move if x[15])
        assert end[4][1] - move[0][4][1] >= 12, "did not complete second leg"
        visible = [x for x in move if max(x[6]) > 0.01]
        if arm == "blind":
            assert not visible and not any(x[8] or x[7][2] >= 0 for x in seq)
            print(Path(path).stem, arm, "never seen")
            continue
        if arm == "clear":
            assert len(visible) == len(move) and max(end[6]) > 0.9
        else:
            assert visible and visible[-1][3] < turn[3]
        boundary = visible[-1]
        def d(a, b):
            return round(dist(a[:2], b[:2]), 2)

        age9 = next((x for x in move if x[3] - x[7][2] >= 9), None)
        lost = [x for x in move if x[3] > boundary[3]]
        assert all(max(x[6]) <= 0.01 for x in lost)
        if arm != "clear":
            assert all(any(x[7][:2]) and x[7][2] >= 0 for x in move)
        if age9:
            print("at age", round(age9[3] - age9[7][2], 3),
                  "raw XY offset", d(age9[7][6], age9[4]), "error", age9[7][5],
                  "age per wrapper", age9[10][1] if age9[10] else "-",
                  "fresh", age9[16] if age9[10] and len(age9) > 16 else "-")
        print(Path(path).stem, arm, "turn after last open ray", round(turn[3] - boundary[3], 3),
              "last timestamp after ray", round(end[7][2] - boundary[3], 3),
              "true move after ray", d(end[4], boundary[4]), "final offsets raw / hide",
              d(end[7][6], end[4]), d(end[9], end[4]), "reported error", end[7][5],
              "perceived Y change after turn", round(end[7][6][1] - turn[7][6][1], 2),
              "end known", end[7][:2])


if __name__ == "__main__":
    for filename in sys.argv[1:]:
        analyze(filename)
