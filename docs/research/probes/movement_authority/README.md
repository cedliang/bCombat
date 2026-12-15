# Movement authority probes

[Report](../../movement_authority.md) · [Harness prerequisites](../../../../.agents/skills/bcombat-testing/SKILL.md)

Use a clean checkout of the research branch at the repository root with both commits in Git. Keep the stock test volume. These commands make fresh missions with one worker, read-only data and no external network. They never update the historical runner. The launch script refuses to overwrite a log.

```sh
P=docs/research/probes/movement_authority
D=.hemttout/test/authority-replay
python3 "$P/launch.py" "$D" inventory
python3 "$P/launch.py" "$D" orders twins --arms native base --repeat 2
python3 "$P/launch.py" "$D" boundary --arms base guard --repeat 4
python3 "$P/summarize.py" "$D"/{orders,twins,boundary}-*.rpt
python3 "$P/summarize.py" --csv "$D"/twins-*.rpt
python3 docs/research/probes/records.py "$D"/*.rpt
```

Run in Bash or Zsh. The shared diagnostics command is for message review only. Use the local reader for loaded build verification. See [the short human playtest](manual.md) for the separate client and Zeus diagnostic. The other automated panels include `restore`, `lend`, `calibrate`, `prior`, `hidden`, `unwind`, `masked`, `peers` and `remote`. The audit reader recomputes the overlay digest for every mission. Use `python3 "$P/audit.py" --challenge "$D"/*.rpt` on the same checkout.
