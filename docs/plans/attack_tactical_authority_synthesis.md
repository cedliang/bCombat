# Native ATTACK during cover travel and holds

Provisional playtest branch built on [the reassessment candidate](cover_reassessment.md) at `ceb886e`. Fits [ATTACK as an objective](../decision_roadmap.md#attack-as-an-objective). No release or gameplay acceptance.

## Evidence and plan

[Codex](attack_tactical_authority_codex.md) at `1be8860` found that even a same-frame cancellation can cost pursuit. In the short withdrawal fixture, 15/16 regained sight on the parent, 1/16 with broad cancellation and 13/16 with selective cancellation. Its eligible holds in the main field comparison bought recovery alone. Gemini at `4e27efe` found that losing sight should favour leaving blind cover as fire subsides, that low barriers can support participation, and that a new order can still be hidden on the first frame. Its large survival gain came from two repeats of an earlier build. Compare both sets of scenarios on one build before inferring benefits.

Keep Codex's selective first planner leg, synchronous inspection and restoration, exact-speed snapshot, player protections and single hold callback chain. Bring across Gemini's distinction between a position and a cleanup obligation, low-cover participation, decay of shelter value, evidence on retry timing and controlled fixtures. Avoid repeated cancellations, blind restraint, mid-leg guesses at authorship, or a new controller that competes with the existing opening and fire tasks.

## Decision and ownership

- Only an AI-led fresh reactive trip can interrupt on a hit, a high-pressure or long incoming-fire leg, or reconsideration after confirmed drag. Keep quiet short legs, completed hops, later planner interruptions and player-led engagement on the existing paths. Recheck live permissions. Yield to any uncovered duty. Keep cooldown accounting tied to a real commitment.
- During a hold, compare native manoeuvre, recovery and fighting from current perceived shelter. Require actual firing clearance for a working position. Use the existing opening owner to improve the view. Restraint has to earn its time, loses on ties and cannot extend the ordinary hold.
- Retire positional benefits after departure while preserving buried STOP cleanup. Release speed on expiry, task or control change, displacement, lost opportunity, new duty, or ownership loss. Leave external speed changes alone. Keep the accepted editable waypoint policy.

## Verification plan

Exercise quiet travel, interruption, concealed orders, exposed and protected holds, release after lost contact, and restoration. Run HEMTT, harness self-test, dedicated and HC tests, repeated focused checks and paired benchmarks with same-build controls. Evaluate travel, shots and reacquisition alongside exposure, pace, order response and results with damage. Check radio, visual quality, player and Zeus control, real terrain and multiplayer in play.
