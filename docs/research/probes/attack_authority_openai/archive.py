"""Package the offline journal, its inputs and readers without the game or local build caches."""

from hashlib import sha256
from pathlib import Path
import subprocess
import sys
from zipfile import ZipFile, ZIP_DEFLATED
from replay import GROUPS, HERE

root = HERE.parents[3]
source = Path(sys.argv[1]).resolve()
dest = source / "attack_authority_openai.zip"
files = {}


def add(path, name):
    if path.is_file() and path.suffix.lower() not in (".pbo", ".pyc"):
        files[str(name)] = path


for folder in [source / d for names in GROUPS.values() for d in names] + [
    source / "bench",
    source / "tables",
]:
    for f in folder.rglob("*"):
        add(f, f.relative_to(source))
for f in (
    "report.md",
    "ledger.json",
    "index.html",
    "noise.md",
    "noise.json",
    "static.log",
    "hc.log",
    "hc.rpt",
    "quiet.log",
    "quiet.rpt",
    "aa.log",
    "viewer.png",
    "phone.png",
    "browser.log",
    "replay.log",
    "revision.txt",
):
    add(source / f, f)
for f in subprocess.check_output(["git", "ls-files", "tools"], cwd=root, text=True).splitlines():
    if f.endswith(".py"):
        add(root / f, f)
for f in HERE.iterdir():
    if f.suffix in (".html", ".py", ".sqf", ".md"):
        add(f, f.relative_to(root))
for name in ("run.py", "server.sqf", "records.py", "cover_departures/observe.sqf"):
    f = HERE.parent / name
    add(f, f.relative_to(root))
checks = []
with ZipFile(dest, "w", compression=ZIP_DEFLATED, compresslevel=6) as z:
    for name, f in sorted(files.items()):
        blob = f.read_bytes()
        z.writestr(name, blob)
        checks.append(sha256(blob).hexdigest() + "  " + name + "\n")
    manifest = "".join(checks)
    z.writestr("SHA256SUMS", manifest)
    (source / "SHA256SUMS").write_text(manifest)
with ZipFile(dest) as z:
    for item in checks:
        expected, name = item.rstrip().split("  ", 1)
        if sha256(z.read(name)).hexdigest() != expected:
            raise ValueError(name)
hashline = sha256(dest.read_bytes()).hexdigest() + "  " + dest.name + "\n"
dest.with_suffix(".zip.sha256").write_text(hashline)
print(len(checks), "files verified", dest.stat().st_size, "bytes", hashline)
