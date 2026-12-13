# Utility AI literature review

[Research queue](README.md) · External research · Supports the [decision model](../decision_roadmap.md#1-decision-model)

**Untested brief.** How can one comparison fairly rank actions with different durations, uncertain benefits and switching costs while keeping evaluation bounded?

Start with the [existing comparison](../../addons/main/lib/utility.sqf). Choose one concrete design question. For example, how should an immediate benefit compare with a delayed benefit that may never materialise? Keep the example abstract and express both outcomes over a common interval.

1. Search primary sources such as original practitioner talks, published game AI chapters and peer-reviewed research. Dave Mark and Kevin Dill are starting points. Record author, title, year, accessible URL and relevant section or timestamp. Distinguish proposals from measured results.
2. Compare two plausible methods against the current approach on the same small examples. Consider scale, correlated inputs, unknown values, stable ties, commitment and the cost of evaluating a new alternative. Include a case where each approach fails.
3. Identify the smallest controlled experiment that would distinguish them in bCombat. Explain compatibility with the current ownership model and hot-path limits.

**Stop** with a short comparison, source-backed reasoning and at most two experiments worth considering. A well-supported recommendation to keep the current model is useful. No server runs, production implementation or framework replacement are needed.
