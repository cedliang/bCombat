# Replaying v1.25 experiments across Arma builds

[Build index](README.md) · [Reference fingerprints](2.22.154089.md) · [Original experiments](../probes/README.md#choose-a-fixture)

Change the game installation while keeping the mission, mod, CBA, reader, machine and run conditions fixed. Use fresh, serial processes. The two checks below establish the replay path. For a conclusion about another scene, run its specific stimuli, reversals and repeats.

## Prepare two isolated installations

Use one existing, separately named Docker volume per build. Preserve the known-good installation before a release. Never reseed the shared test volume in place. The runner checks that the volume exists and mounts it read-only. There is no download during a replay.

Bohemia lists a rotating `legacy` branch for **Arma 3 Server, Steam app 233780**, including Linux. It usually offers the previous main release. The access code changes with the version. Check the [official server branch table and SteamCMD instructions](https://community.bistudio.com/wiki/Arma_3_Steam_Branches) and the relevant [SPOTREP](https://dev.arma3.com/) before preparing a volume. A branch name cannot guarantee a particular hotfix or provide a permanent archive. The playable game uses a different app ID.

For new installations, have the host operator provision each **empty, private** volume using the [testing skill's layout](../../../.agents/skills/bcombat-testing/SKILL.md). For a public build the release harness supports `python3 tools/run_tests.py seed --volume NEW_PRIVATE_VOLUME`. This fetches current Workshop content too. For a legacy server, use SteamCMD with the private volume mounted writable at `/arma3/server` during provisioning only. Substitute the published access code. Use one app update per installation.

```text
force_install_dir /arma3/server
login anonymous
app_update 233780 -beta legacy -betapassword PUBLISHED_ACCESS_CODE validate
quit
```

Use `app_update 233780 -beta public validate` for the main branch. Both server and HC run that installation's `arma3server_x64`. Include the same lowercase CBA tree at `workshop/450814997` and the `configs`, `mods` and `mpmissions` directories on both volumes. Even native launches use the harness preflight. CBA 3.20.0.261124 is pinned in loaded probes. If it cannot be matched, keep a separate compatibility record and isolate the CBA change before attributing a difference to Arma. No credentials or game files belong in this repository.

## Pin the replay checkout

Start a fresh shell in the repository root and use it for these steps. Use a new detached worktree for the comparison. This keeps the completed v1.25 research branch and master untouched. The second ref supplies the research Python changes for version selection and validation. The diff guards check both the fixture and release. Never run the release experiments directly from a later gameplay checkout.

```sh
set -e
root=$(git rev-parse --show-toplevel)
scratch=$(mktemp -d)
fixture=5f572e0adb3f73bba25a4dfc07f27173ecb3623d
readers=07437dac79f9f1390ed00df3a50c9c7c9377684c
git worktree add --detach "$scratch/v125" "$fixture"
cd "$scratch/v125"
test "$(git rev-parse HEAD)" = "$fixture"
git restore --source="$readers" --staged --worktree -- docs/research/probes
git diff HEAD --exit-code -- ':!docs/research/probes/*.py'
git diff --exit-code 527e4d969801b751566ffc311f150317ab97b534 -- addons tools ':!**/AGENTS.md'
git status --short
hemtt check
hemtt build --no-bin
python3 tools/run_tests.py self-test
python3 docs/research/probes/test_replay.py
```

Stop on any error. The staged Python files are expected only in this disposable worktree. Record both refs. The checkout field in the probe log identifies the fixture commit. The reader revision is separate. If a report identifies earlier SQF versions for a particular experiment, reproduce that revision explicitly on both installations and record the differences. A consolidated fixture may differ from its pilot.

## Identify the installation

Set `volume` and `BCOMBAT_RESEARCH_ENGINE` separately for each arm. The values below are the historical example. Use the full expected version from the chosen server build. The variable verifies the version, while `--volume` selects the installation. Check host load and other test workers first.

```sh
volume=bcombat_arma3_test
export BCOMBAT_RESEARCH_ENGINE=2.22.154089
out=$(mktemp -d "$scratch/$BCOMBAT_RESEARCH_ENGINE.XXXXXXXX")
image=ghcr.io/brettmayson/arma3server/arma3server:latest
docker volume inspect "$volume" --format '{{.Name}}'
docker image inspect "$image" --format '{{.Id}}'
docker run --rm -v --network=none --pull=never \
  --mount "type=volume,src=$volume,dst=/arma3/server,readonly" \
  --entrypoint /bin/bash "$image" -c '
    set -eo pipefail
    cd /arma3/server
    sha256sum arma3server_x64
    grep -i "\"buildid\"" steamapps/appmanifest_233780.acf
    find workshop/450814997 -type f -name "*.pbo" | wc -l
    find workshop/450814997 -type f -name "*.pbo" -print0 |
      LC_ALL=C sort -z | xargs -0 -r sha256sum | sha256sum
  '
```

Record both SHA-256 values, file count, Steam BuildID and image ID. Verify the volume exists before mounting. A Steam BuildID, a server binary hash and an RPT version identify different things. Keep the matching game data with the executable. If a new version changes the header format, inspect the raw RPT and update the comparison reader explicitly.

## Run the same cases on each build

Use a fresh output directory for each repetition. Inspect each result before continuing, particularly the HC transfer. The [native command control](../native_formation.md#is-the-command-itself-sufficient) needs no CBA loaded. The [contact comparison](../event_delivery.md#short-window-comparison) needs the server and a genuine HC.

```sh
p=docs/research/probes
python3 "$p/run.py" formation_order --volume "$volume" --mode native --case orderA \
  --window 8 --timeout 125 --log "$out/orderA.rpt" --ledger "$out/orderA.jsonl"
python3 "$p/records.py" --check-engine "$out/orderA.rpt"
python3 "$p/formation_order/measure.py" "$out/orderA.rpt"

python3 "$p/run.py" suite --volume "$volume" -k test_hc_locality --hc \
  --timeout 180 --log "$out/hc.rpt"
python3 "$p/records.py" --check-engine "$out/hc.rpt"

python3 "$p/run.py" events --volume "$volume" --mode normal --case contacts --hc \
  --window 10 --timeout 250 --log "$out/contacts.rpt" --ledger "$out/contacts.jsonl"
python3 "$p/records.py" --check-engine "$out/contacts.rpt"
python3 "$p/events/contacts.py" "$out/contacts.rpt" > "$out/contacts.csv"
```

For other cases use the [fixture index](../probes/README.md#choose-a-fixture), adding the selected `--volume` to every runner command. Keep the expected version set when reading the logs. Probe readers verify the console banner and the in-mission product version, channel, platform and addon state. A stock suite or A/A log has only the console banner for this check. Inspect all stock logs separately, including late diagnostics. Preserve the [existing rejection criteria](../event_delivery.md#host-change-after-the-command-experiments).

Compare the first-line `params`, `baseline` and `overlays` across equivalent probe launches. Record the ledger's mission hash separately. The [v1.25 packer](https://github.com/cedliang/bCombat/blob/527e4d969801b751566ffc311f150317ab97b534/tools/run_tests.py#L421-L460) embeds file and packing times, so byte-level PBO hashes can differ for identical inputs. Check the subject identities, controls, locality and observed outcomes separately. If a new engine breaks a precondition, keep that result and recalibrate on both builds. Repeat consequential differences with fresh processes, counterbalance run order and use the report's units of replication. Record the evidence using the [comparison template](_template.md) on the integration branch.

Once the evidence is saved, verify that only the expected Python overlay is staged and there are no other edits. From the disposable checkout root, restore just that overlay and remove the temporary worktree. Keep the scratch outputs outside Git.

```sh
test "$PWD" = "$scratch/v125"
test "$(git rev-parse HEAD)" = "$fixture"
git diff --exit-code
git diff --cached --exit-code "$readers" -- docs/research/probes
git restore --source=HEAD --staged --worktree -- docs/research/probes
cd "$root"
git worktree remove "$scratch/v125"
```
