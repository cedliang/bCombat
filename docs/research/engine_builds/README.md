# Arma engine build index

[Research queue](../README.md) · [Replay instructions](replay.md) · [Comparison template](_template.md) · [Fixture index](../probes/README.md#choose-a-fixture)

The observations belong to the **exact engine build, platform, addon setup and scene tested**. A new bCombat commit and a new Arma binary are separate variables. Results from an earlier build remain historical evidence until checked again.

| Engine reported in the RPT | Platform and channel | Executable baseline | Coverage |
| --- | --- | --- | --- |
| [2.22.154089](2.22.154089.md) | Linux x64 Stable | Native and bCombat v1.25 at `527e4d9` | Seven original engine studies. [Two replay checks](2.22.154089.md#replay-checks) on the original build. |

## Adding a build

1. Reproduce a small discriminating experiment on the reference and candidate installations with the [same fixtures and readers](replay.md). Keep independent launches, failed controls and valid counterexamples separate.
2. Copy [the template](_template.md) to a file named for the observed engine version here. Add a platform or channel suffix when needed. Link it in this table. Use a single record per build and platform, with separate sections for distinct comparisons and later repeats.
3. Link each result to its original report section. State exactly what repeated, changed, remained inconclusive or was untested. A changed setup or schema can invalidate a measurement without disproving the original result. Record any revised fixture separately and run it on both versions.
4. Keep the original reports and denominators. Add a short link near a finding if a later comparison changes its interpretation. Commit only the record, comparison inputs and reusable analysis under `docs/research/`. Keep logs, generated tables, credentials, game installations and mod binaries outside Git.

The [utility AI review](../utility_ai_literature.md) uses published work and an offline comparison. It does not need an engine replay.
