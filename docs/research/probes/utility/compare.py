"""Six equal intervals. Pure arithmetic examples, no fitted engine parameters."""
from fractions import Fraction as F
from itertools import product

HORIZON = 6


def evaluate(delay, probability, discount, switch=1):
    """Subtract switching once at time zero. Divide by the common weight of all six steps."""
    weights = [discount**i for i in range(HORIZON)]
    benefit = 1 + 7 * probability
    return (benefit * sum(weights[delay:]) - switch) / sum(weights)


def compare():
    for delay, p in [(1, F("0.9")), (2, F("0.9")), (2, F("0.75")), (2, F("0.5")), (3, F(1))]:
        scores = [evaluate(delay, p, g) for g in (F(1), F("0.8"))]
        print(delay, float(p), *(f"{float(x):.4f}" for x in scores))
    assert evaluate(2, F("0.75"), F(1)) == 4
    assert evaluate(2, F("0.9"), F(1)) > 4 > evaluate(2, F("0.9"), F("0.8"))
    # If delay and success probability covary, replacing them with their means can flip the winner.
    a = [(0, F(1)), (2, F(0))]
    b = [(0, F(0)), (2, F(1))]
    paired = [sum(evaluate(d, p, F(1)) for d, p in arm) / 2 for arm in (a, b)]
    print("joint outcomes", *map(float, paired), "mean inputs", float(evaluate(1, F("0.5"), F(1))))
    assert paired[0] > 4 > paired[1]


def check_bounds():
    # Test upper bounds on this family only. Continuation wins exact ties.
    total = skipped = 0
    for discount, lo, hi, cap in product((F(1), F("0.8")), range(7), range(7), range(11)):
        if lo > hi:
            continue
        bound = evaluate(lo, F(cap, 10), discount)
        for delay, tenth in product(range(lo, hi + 1), range(cap + 1)):
            score = evaluate(delay, F(tenth, 10), discount)
            total += 1
            assert score <= bound
            if bound <= 4:
                skipped += 1
                assert score <= 4
    print("cases", total, "safe skips", skipped)


if __name__ == "__main__":
    compare()
    check_bounds()
