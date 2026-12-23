"""Run the replay controller checks of test_teamfight_tools.py in headless Chromium instead of node.

Usage (from the checkout root): python3 docs/research/probes/larger_fights_baseline/controller_in_chromium.py OUTDIR
Builds the same synthetic run as the unit test, writes a page that runs the same assertions,
and loads it with the Chromium of the flaresolverr image (no network). Prints NODE_CONTROLLER_OK or FAIL
and the first failed assertion. For hosts without node, where the unit test skips this check."""
import json, re, subprocess, sys, tempfile
from pathlib import Path
sys.path.insert(0, 'tools')
import test_teamfight_tools as ttt
import teamfight_replay as tfr

out = Path(sys.argv[1]).resolve()
out.mkdir(parents=True, exist_ok=True)
root = Path(tempfile.mkdtemp(dir=out))
run_dir = ttt.make_synthetic_ab_run(root, "ab1-rep000000005", repeats=2, same_build=False)
html_path = root / "replay.html"
tfr.generate_html([run_dir], html_path, title="Unit Test Replay")
payload, ctrl_js = tfr.extract_embedded_data(html_path)
src = Path('tools/test_teamfight_tools.py').read_text()
body = src.split('+ """', 1)[1].split('""",', 1)[0]
assertions = body.replace('console.log("NODE_CONTROLLER_OK");', 'document.getElementById("r").textContent = "NODE_CONTROLLER_OK";')
page = ("<!DOCTYPE html><html><body><pre id=r>NOT_RUN</pre><script>\n"
        "function assert(c, m) { if (!c) throw new Error(m || 'assert'); }\n"
        "assert.strictEqual = function (a, b, m) { if (a !== b) throw new Error((m || 'strictEqual') + ': ' + a + ' !== ' + b); };\n"
        "try {\n" + ctrl_js + "\nconst data = " + json.dumps(payload) + ";\n" + assertions +
        "\n} catch (e) { document.getElementById('r').textContent = 'FAIL ' + e.message; }\n</script></body></html>")
(root / "ctrl.html").write_text(page)
cmd = ["docker", "run", "--rm", "--network", "none", "-v", f"{root}:/w:ro", "--entrypoint", "/usr/bin/chromium",
       "ghcr.io/flaresolverr/flaresolverr:latest", "--headless", "--no-sandbox", "--disable-gpu", "--dump-dom", "file:///w/ctrl.html"]
proc = subprocess.run(cmd, capture_output=True, text=True, timeout=120)
m = re.search(r'<pre id="r">(.*?)</pre>', proc.stdout, re.S)
print(m.group(1) if m else proc.stdout[-500:] + proc.stderr[-500:])
