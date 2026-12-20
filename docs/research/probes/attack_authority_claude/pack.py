#!/usr/bin/env python3
"""Pack the study's raw logs, job files, reader outputs and viewer into one portable ZIP with checksums.

Usage: pack.py TMPDIR OUT.zip

TMPDIR is the study's ignored log folder (tmp/attack_authority_claude). The archive holds every *.rpt, *.out,
*.txt, *.log, *.md and *.html file under it, the probe sources at the current commit, INDEX.md (what each folder
holds) and SHA256SUMS (one line per archived file). Nothing is uploaded.
"""
import hashlib
import subprocess
import sys
import zipfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
FOLDERS = {
    "incid_v1": "First incidence fixture (superseded: no field cover, some sites without contact). Kept as contrary evidence.",
    "incid": "Incidence v2: native and bCombat (detail), cycles 1-3, 90 s, invulnerable.",
    "incid3": "Incidence decomposition: bCombat with command-source logging, noReveal, and no fire-task doTarget.",
    "mech": "Mechanism probes on an established ATTACK, prevention and induction (native unless named).",
    "fight": "Damage-enabled encounters, 300 s: native, native_noatk, base, noatk, pulse, commit.",
    "fight_aa": "Repeat runs of the bCombat baseline encounter (same cycle numbers) for run-to-run noise.",
    "smoke": "40 s smoke run of the commit arm (old exposure row format).",
    "summaries": "Reader outputs at packing time.",
}


def sha(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def main(argv):
    tmp, out = Path(argv[0]).resolve(), Path(argv[1]).resolve()
    rev = subprocess.run(["git", "-C", str(HERE), "rev-parse", "HEAD"], capture_output=True, text=True).stdout.strip()
    files = sorted(p for p in tmp.rglob("*") if p.is_file() and p.suffix in {".rpt", ".out", ".txt", ".log", ".md", ".html", ".json"}
                   and p.resolve() != out)
    src = sorted(p for p in HERE.iterdir() if p.is_file() and p.suffix in {".sqf", ".py", ".sh", ".md"})
    entries = [(p, "logs/" + str(p.relative_to(tmp))) for p in files] + [(p, "probes/" + p.name) for p in src]
    sums = [f"{sha(p)}  {name}" for p, name in entries]
    index = ["# ATTACK authority evidence", "", f"Probe sources at commit `{rev}`. Gameplay under test `ceb886e9e97ce8be49ad704b229d7687ddd8e11e`.",
             "Engine Arma 3 2.22.154089 Stable Linux x64, CBA 3.20.0.261124. See probes/README.md to replay and read.", "",
             "| Folder | Contents | Files |", "| --- | --- | ---: |"]
    for folder, what in FOLDERS.items():
        n = sum(1 for _, name in entries if name.startswith(f"logs/{folder}/"))
        if n:
            index.append(f"| `logs/{folder}/` | {what} | {n} |")
    index += ["", "Job files (`logs/jobs_*.txt`) list each mission as CASE MODE CYCLE WINDOW OUTDIR.",
              "SHA256SUMS lists every archived file. Verify with `sha256sum -c SHA256SUMS` after unpacking."]
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for p, name in entries:
            z.write(p, name)
        z.writestr("INDEX.md", "\n".join(index) + "\n")
        z.writestr("SHA256SUMS", "\n".join(sums) + "\n")
    print(f"{out}: {len(entries)} files, {out.stat().st_size / 1e6:.1f} MB, sha256 {sha(out)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
