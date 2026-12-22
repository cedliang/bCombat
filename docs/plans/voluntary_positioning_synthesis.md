# Unified voluntary positioning playtest

## Design before integration

Evaluate the combined movement and cover build at `3266f6e` against a single default-on choice for free and held AI. Preserve its emergency and player paths and existing task owners. Keep [Kestrel's comparison](voluntary_positioning_kestrel.md) at `89bf391`. Adapt the stationary-anchor correction and outdoor route check from Claude `89bc2a7`, and the already-visible danger observation and wall samples from Gemini `a67bf7b`. The three candidates share the same parent. Do not stack their movement or fire controllers.

A soldier can keep a working angle, recover, look, volunteer fire or suppression, continue travel, seek a firing position, pursue an observed loss or resume duty. A projected firing lane cannot authorise a shot. Distinguish observed and predicted protection. Prefer useful protected openings at either end of a wall, account for a short landing and charge travel and exposure independently of the configured radius. Carry the original duty and deadline across voluntary trips. Do not let a change in assignment alone rearm the last trip. Yield to a new order, player, locality change or lock even at a failed hop or landing. Keep native engagement available.

Run the existing movement, long wall, short fence, duty and fire controls. Check new cases for exposure, a returned focus and interrupted travel. Compare against the exact parent with matching control fixtures. Run HEMTT, self-test, full dedicated and HC suite, plus separate teamfight comparisons on fixed harness `bcfa7f0`. Preserve counterexamples including lost sight after seemingly successful travel, excessive exposed fire and route errors. No human acceptance, master integration or release.
