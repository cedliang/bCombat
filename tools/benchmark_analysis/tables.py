"""Shared runner display rules. Analytical estimates always come from raw rows."""

from typing import Sequence


def _as_number(value: str) -> float | None:
    try:
        return float(value)
    except ValueError:
        return None


def summarize_values(values: Sequence[str]) -> dict[str, object]:
    """Summarise one metric across trials.

    Numeric metrics report the mean over trials that produced a number ("na" means the event
    never happened, e.g. never protected) plus how many did. Anything else is counted by value.
    """
    present = [v for v in values if v != "na"]
    numbers = [_as_number(v) for v in present]
    if not present:
        return {"kind": "num", "mean": None, "n": 0, "total": len(values)}
    if all(n is not None for n in numbers):
        nums = [float(n) for n in numbers if n is not None]
        return {"kind": "num", "mean": sum(nums) / len(nums), "n": len(nums), "total": len(values)}
    counts: dict[str, int] = {}
    for v in values:
        counts[v] = counts.get(v, 0) + 1
    return {"kind": "cat", "counts": counts, "total": len(values)}


def format_summary(summary: dict[str, object] | None) -> str:
    if summary is None:
        return "–"
    if summary["kind"] == "num":
        if summary["mean"] is None:
            return f"na (0/{summary['total']})"
        text = f"{float(summary['mean']):.2f}"  # type: ignore[arg-type]
        if summary["n"] != summary["total"]:
            text += f" ({summary['n']}/{summary['total']})"
        return text
    counts: dict[str, int] = summary["counts"]  # type: ignore[assignment]
    return ", ".join(f"{k}×{v}" for k, v in sorted(counts.items(), key=lambda kv: (-kv[1], kv[0])))


def comparison_cells(left: Sequence[str], right: Sequence[str]) -> tuple[str, str, str]:
    base = summarize_values(left) if left else None
    head = summarize_values(right) if right else None
    delta = ""
    if (
        base and head and base["kind"] == "num" and head["kind"] == "num"
        and base["mean"] is not None and head["mean"] is not None
    ):
        delta = f"{float(head['mean']) - float(base['mean']):+.2f}"  # type: ignore[arg-type]
    return format_summary(base), format_summary(head), delta
