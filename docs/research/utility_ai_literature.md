# Comparing an immediate benefit with one that might arrive late

[Research queue](README.md) · 13 December 2026 · Code read at `527e4d9` · [Arithmetic fixture](probes/utility/compare.py)

## Answer

**Keep the current comparison as a control. Test an undiscounted, fixed interval first if two alternatives differ materially in time to benefit.** Give each eligible plan credit for what happens while waiting, then for the remaining time in each possible outcome. Keep delay and success together. Two plans with identical mean delay and success rate can deserve opposite decisions. Discounting gives a second, independent preference for earlier outcomes and can reverse the choice again.

High confidence in the arithmetic under the assumptions below. No evidence here calibrates seconds, probabilities, points or player preferences for Arma. The examples compare ranking rules. They make no claim that a different rule would improve play.

## Question and prior evidence

Can a single cheap comparison rank an immediate stream of value against an uncertain, delayed stream and continuation of the current activity? Hold permissions, disposition and the observed situation fixed. A change in delay alone is decisive only if it changes the value the plan delivers over the chosen interval.

In v1.25 [utility.sqf](../../addons/main/lib/utility.sqf) builds the situation, evaluates held options, computes Press and can skip collection under a bound. `utility_best` retains the first equal score. Stay and Continue can receive a 20 point bonus. Press can receive up to 10 points times remaining drive, fading over five seconds. [cover.sqf](../../addons/main/lib/cover.sqf) charges horizontal travel, extra exposure beyond 14 m for an incoming response and other costs. Measured shelter can offset some travel. Those terms already price some delay indirectly. Equal scored terms give the same ranking even if actual start lag or completion probability changes independently of them. No conversion from the score to seconds or probabilities is established.

I searched the GDC archive, *Game AI Pro*, university copies and the journal record for utility response curves, expected utility, inertia, duration of actions, interruption and bounded evaluation. I followed these primary sources to specific claims. This is a targeted review.

| Source and location | What transfers and where the analogy ends |
| --- | --- |
| Dave Mark and Kevin Dill, [Improving AI Decision Modeling Through Utility Theory](https://media.gdcvault.com/gdc10/slides/MarkDill_ImprovingAIUtilityTheory.pdf), GDC 2010, slides *Converting Data to Concepts* and *Curve Comparison* | Practitioner examples of mapping raw inputs through response curves. Scaling two inputs to the same range leaves their trade-off unspecified. A desirability curve alone supplies no empirical probability. |
| David Graham, [An Introduction to Utility Theory](https://www.gameaipro.com/GameAIPro/GameAIPro_Chapter09_An_Introduction_to_Utility_Theory.pdf), [Game AI Pro vol. 1, 2013](https://www.gameaipro.com/), §§9.2.1, 9.3 eq. 9.1, 9.6–9.7 | Comparable units, probability-weighted outcomes, selection and ways to resist oscillation. Design choices and examples. A switching penalty needs a separate justification if continuity is already credited. |
| Richard Sutton, Doina Precup and Satinder Singh, [Between MDPs and semi-MDPs](https://www.sciencedirect.com/science/article/pii/S0004370299000521), *Artificial Intelligence* 112, 1999, [§3 eqs. 6–7 and §4 theorem 2](https://people.cs.umass.edu/~barto/courses/cs687/Sutton-Precup-Singh-AIJ99.pdf#page=9) | The model accumulates value during an action and weights its possible termination states by duration. Their interruption result compares continuing to choosing again under a specified policy and value function. Partial observations and heuristic bCombat scores give no such guarantee. Neither example below learns a policy or estimates terminal value. |
| Nicholas Hay, Stuart Russell, David Tolpin and Solomon Eyal Shimony, [Selecting Computations: Theory and Applications](https://people.eecs.berkeley.edu/~russell/papers/uai12-meta.pdf), 2012, definition 6 and theorem 7 | A computation has a cost. Considering only one more measurement can stop too early when two are needed to change a choice. Their selection model and experiments supply no millisecond budget for SQF. |

## Reproducible comparison

Run `python3 docs/research/probes/utility/compare.py`. Standard library only. Six one-second intervals, no terminal value, scores expressed as average points per interval. Continue gives 4 each second. A challenger pays one point once, gives 0 during a delay of `d` intervals, then 8 per interval on success and 1 on failure. Both outcomes persist to the horizon. Each row supplies its own hypothetical probability `p`. An immediate alternative uses the same equation with zero delay. The challenger is eligible throughout.

Let `w(t) = γ^t` for `t = 0…5`. The challenger scores `((1 + 7p) × sum(w[d:]) − 1) / sum(w)`. Continue scores 4 with either set of weights. A uses equal weights (γ = 1). B discounts by 0.8 per second. Both are illustrative adaptations of expected utility. The released comparison is a third control. Holding *all its scored inputs* fixed makes it indifferent to the changes between rows. It has no standalone arguments for these synthetic rates. Giving it a fabricated numerical score would obscure that limitation.

| Delay (s) | Success | A | B | Winner A / B |
| ---: | ---: | ---: | ---: | --- |
| 1 | 90% | 5.917 | 5.050 | Switch / Switch |
| 2 | 90% | 4.700 | 3.467 | Switch / Continue |
| 2 | 75% | 4.000 | 2.930 | Continue on tie / Continue |
| 2 | 50% | 2.833 | 2.033 | Continue / Continue |
| 3 | 100% | 3.833 | 2.438 | Continue / Continue |

**Failure cases.** At 90% and two seconds, A overvalues waiting if the later intervals carry little value. B rejects 0.7 extra average points under an equal-value six-second objective. Both ignore a benefit that starts just beyond the horizon. In the last row, extending A to seven seconds changes the answer to Switch (`31/7`). A persistent benefit therefore needs a defensible horizon. A second discount for uncertainty already included in success or interruption rates can count the same loss twice. A fixed distance penalty can miss different delays at equal distance but may be more robust than a badly estimated probability.

**Dependence matters.** Give two possible outcomes equal probability. In one case success is immediate and failure takes two seconds. In the other, failure is immediate and success takes two seconds. A scores the cases 4.167 and 3.000. Both have mean delay one second and 50% success. Plugging those means into the equation gives 3.583 for both and misses the first switch. Estimate joint outcomes or use bounds. Avoid multiplying correlated factors such as exposure, completion and protection as if they were independent.

## Implications and two discriminating experiments

1. **Replay one pair of eligible plans.** Hold the snapshot, distance and permission constant. Change only observed delay, then vary failure at fixed delay. Include an immediate outcome, a late outcome and a hard veto. Record actual value delivered by interval including the transition and failure, time to first benefit, interruption, selection and action actually begun. Score the same samples offline under the released rule, A and B. Compare on held-out missions. Reject extra terms if rankings fail to predict the agreed outcome better than the simple control. Replace overlapping time costs in the comparison. Keep resource loss distinct from a brief preference for continuing. Reassess from remaining costs after a change, excluding sunk costs. Revalidate and commit only through the existing owner.
2. **Replay the budget against exhaustive evaluation.** For this nonnegative example the shortest admissible delay and highest plausible success give an upper bound. At two seconds A needs `p > 0.75` to replace Continue. With unknown `p` in [0,1], A spans 0.5 to 5.167. Preserve the uncertainty if no measurement fits the budget. A bound failing to beat 4 can skip work if Continue wins ties. Check the reverse tie order separately. The fixture exhausts 11,088 interval, cap and actual-value combinations with zero bound violations and 6,039 safe skips. These are constructed cases only. Test the full bound, all bonuses, signed costs, information needed after selection and stable ties against an exhaustive replay before any pruning. Count raycasts and decision time including rejected candidates. A fixed number of outcomes and a precomputed weight sum take constant arithmetic per candidate. Geometry and estimation can dominate that cost.

The [decision model](../decision_roadmap.md#1-decision-model) already separates interruption rights, hard guards, scoring and dispatch. An urgent loss of permission invalidates even a high-scoring continuation. Keep a deterministic tie rule and one commitment mechanism for each cost. Neither method requires changing that ownership model.
