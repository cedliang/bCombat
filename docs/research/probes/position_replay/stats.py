"""Small statistics without libraries: a fit inside missions with its error from drawing missions again."""
import random


def solve(a, b):
    """x of a x = b by elimination. A column without spread gets 0."""
    n = len(b)
    m = [row[:] + [b[i]] for i, row in enumerate(a)]
    free = []
    for c in range(n):
        p = max(range(c, n), key=lambda r: abs(m[r][c]))
        if abs(m[p][c]) < 1e-9:
            free.append(c)
            m[c] = [0.0] * (n + 1)
            m[c][c] = 1.0
            continue
        m[c], m[p] = m[p], m[c]
        for r in range(n):
            if r != c and m[r][c]:
                f = m[r][c] / m[c][c]
                for k in range(c, n + 1):
                    m[r][k] -= f * m[c][k]
    return [m[i][n] / m[i][i] for i in range(n)]


def slope(by_mission, draws=400, seed=1):
    """by_mission: [(panel, [(x list, y)])]. The coefficient of the first column and its standard error over missions.

    Every column loses its mission's mean, the first column then loses what the others say about it, and what is left is
    fitted to y. Missions are drawn again inside their panel with that second step kept as it is.
    """
    data = []
    for panel, rows in by_mission:
        if len(rows) < 2:
            continue
        n, k = len(rows), len(rows[0][0])
        mx = [sum(r[0][j] for r in rows) / n for j in range(k)]
        my = sum(r[1] for r in rows) / n
        data.append((panel, [([x[j] - mx[j] for j in range(k)], y - my) for x, y in rows]))
    k = len(data[0][1][0][0])
    a, b = [[0.0] * (k - 1) for _ in range(k - 1)], [0.0] * (k - 1)
    for _, rows in data:
        for x, _ in rows:
            on = [j for j in range(1, k) if x[j]]
            for i in on:
                b[i - 1] += x[i] * x[0]
                for j in on:
                    a[i - 1][j - 1] += x[i] * x[j]
    g = solve(a, b) if k > 1 else []
    panels = {}
    for panel, rows in data:
        num = den = 0.0
        for x, y in rows:
            left = x[0] - sum(c * v for c, v in zip(g, x[1:]) if v)
            num, den = num + left * y, den + left * x[0]
        panels.setdefault(panel, []).append((num, den))
    ratio = lambda ms: sum(m[0] for m in ms) / max(1e-9, sum(m[1] for m in ms))
    rng = random.Random(seed)
    value = ratio([m for ms in panels.values() for m in ms])
    xs = [ratio([m for ms in panels.values() for m in rng.choices(ms, k=len(ms))]) for _ in range(draws)]
    mu = sum(xs) / draws
    return value, (sum((x - mu) ** 2 for x in xs) / (draws - 1)) ** 0.5


def ranks(xs):
    order = sorted(range(len(xs)), key=xs.__getitem__)
    out, i = [0.0] * len(xs), 0
    while i < len(xs):
        j = i
        while j + 1 < len(xs) and xs[order[j + 1]] == xs[order[i]]:
            j += 1
        for k in range(i, j + 1):
            out[order[k]] = (i + j) / 2
        i = j + 1
    return out


def spearman(pairs):
    if len(pairs) < 3:
        return float("nan")
    a, b = ranks([p[0] for p in pairs]), ranks([p[1] for p in pairs])
    n = len(a)
    ma, mb = sum(a) / n, sum(b) / n
    sab = sum((x - ma) * (y - mb) for x, y in zip(a, b))
    saa, sbb = sum((x - ma) ** 2 for x in a), sum((y - mb) ** 2 for y in b)
    return sab / (saa * sbb) ** 0.5 if saa and sbb else float("nan")


def median(xs):
    xs = sorted(xs)
    return float("nan") if not xs else (xs[len(xs) // 2] + xs[(len(xs) - 1) // 2]) / 2


def mean(xs):
    xs = list(xs)
    return sum(xs) / len(xs) if xs else float("nan")
