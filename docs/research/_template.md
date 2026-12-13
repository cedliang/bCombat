# Investigation title

[Research queue](README.md) · Last updated YYYY-MM-DD · Tested ref `<hash>` · Fixture ref `<hash or patch>`

## Answer

State what is known, the conditions where it holds and the most important limitation. Until measured, say **Untested**.

For an engine investigation, give the exact RPT build, platform and channel. Link its [build record](engine_builds/README.md). Record a repeat on another binary in a separate [comparison](engine_builds/_template.md).

## Question and scope

Which decision could this change? What are the competing explanations? What would distinguish them? State what is out of scope and when to stop.

## Prior evidence

Link current functions, tests, earlier experiments or primary sources. Distinguish code inspection, external claims and direct observations.

## Reproduction

Include the engine and dependency versions, settings, machine roles, scene, input controls, sample timing, instrumentation and exact commands. Link any fixture or patch. For a literature study give the search scope, selection criteria and source locations instead.

## Results

| Comparison | Valid / attempted | Observation and units | Exceptions or uncertainty |
| --- | --- | --- | --- |
| Control | | | |
| Variant | | | |

Record decisive numbers or short trace excerpts here. Explain rejected trials, contradictory evidence and possible confounders. Keep raw output outside Git.

## Implications

Separate findings from interpretations. Identify the affected decision, remaining uncertainty and what would change the conclusion. Link the relevant roadmap item if useful.

## Resume

Keep one note with the last completed check, any temporary changes and the next action. Remove it when the report is complete.
