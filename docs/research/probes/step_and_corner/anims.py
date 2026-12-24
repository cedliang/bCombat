"""The movement states a rifleman has, read from the game's own animation config.

    python3 -I docs/research/probes/step_and_corner/anims.py CONFIG.cpp [--tsv anims.tsv] [--state NAME ...]

CONFIG.cpp is `config\\sdr\\config.bin` of the seeded server's `addons/anims_f.pbo`, taken out with
`hemtt utils pbo extract` and turned into text with `hemtt utils config derapify`, in a scratch directory. The reader
resolves inheritance inside CfgMovesMaleSdr >> States and prints, for every step a soldier can take on foot, what the
config says about it. What the body really does is measured by step.sqf: the config is where the names come from.
"""
import argparse
import re
import sys

TOKEN = re.compile(r'"(?:[^"]|"")*"|[{};=:,\[\]]|[^\s{};=:,\[\]"]+')


def parse(text):
    """A derapified config as nested dicts: {"classes": {name: node}, "parent": name, "values": {key: value}}."""
    tokens = TOKEN.findall(text)
    pos = 0

    def value():
        nonlocal pos
        tok = tokens[pos]
        if tok == "{":
            pos += 1
            items = []
            while tokens[pos] != "}":
                items.append(value())
                if tokens[pos] == ",":
                    pos += 1
            pos += 1
            return items
        pos += 1
        if tok.startswith('"'):
            return tok[1:-1].replace('""', '"')
        try:
            return float(tok) if any(c in tok for c in ".eE") else int(tok)
        except ValueError:
            return tok

    def body():
        nonlocal pos
        node = {"classes": {}, "values": {}, "parent": None}
        while pos < len(tokens) and tokens[pos] != "}":
            tok = tokens[pos]
            if tok == "class":
                name = tokens[pos + 1]
                pos += 2
                parent = None
                if tokens[pos] == ":":
                    parent = tokens[pos + 1]
                    pos += 2
                if tokens[pos] == ";":
                    pos += 1
                    continue
                assert tokens[pos] == "{", (name, tokens[pos])
                pos += 1
                child = body()
                child["parent"] = parent
                assert tokens[pos] == "}"
                pos += 1
                if tokens[pos] == ";":
                    pos += 1
                node["classes"][name.lower()] = child
                child["name"] = name
            elif tok in ("delete", "import"):
                pos += 3
            else:
                key = tok
                pos += 1
                if tokens[pos] == "[":
                    pos += 2
                assert tokens[pos] == "=", (key, tokens[pos])
                pos += 1
                node["values"][key.lower()] = value()
                if tokens[pos] == ";":
                    pos += 1
        return node

    return body()


class Moves:
    def __init__(self, root):
        self.basic = root["classes"]["cfgmovesbasic"]
        self.sdr = root["classes"]["cfgmovesmalesdr"]
        self.states = self.sdr["classes"]["states"]["classes"]
        self.actions = dict(self.basic["classes"]["actions"]["classes"])
        self.actions.update(self.sdr["classes"].get("actions", {"classes": {}})["classes"])
        self.default = self.basic["classes"].get("default") or self.basic["classes"].get("standbase")

    def get(self, state, key, seen=0):
        node = self.states.get(state.lower())
        key = key.lower()
        while node is not None and seen < 60:
            if key in node["values"]:
                return node["values"][key]
            parent = node["parent"]
            if parent is None:
                break
            node = self.states.get(parent.lower()) or self.basic["classes"].get(parent.lower())
            seen += 1
        return None

    def action(self, table, key):
        node = self.actions.get((table or "").lower())
        key = key.lower()
        hops = 0
        while node is not None and hops < 40:
            if key in node["values"]:
                return node["values"][key]
            node = self.actions.get((node["parent"] or "").lower())
            hops += 1
        return None


STANCES = [("Perc", "stand"), ("Pknl", "kneel"), ("Ppne", "prone")]
GAITS = [("Mwlk", "walk"), ("Mtac", "tactical"), ("Mrun", "run"), ("Meva", "sprint"), ("Mspr", "fast crawl")]
DIRS = ["f", "fl", "l", "bl", "b", "br", "r", "fr"]
FIELDS = ["speed", "duty", "disableWeapons", "disableWeaponsLong", "canPullTrigger", "enableOptics", "aiming", "aimingBody",
          "leaning", "weaponLowered", "interpolationSpeed", "relSpeedMin", "relSpeedMax", "looped", "actions"]


def seconds(speed):
    """A cycle in seconds: `speed` is cycles a second, or minus the seconds when negative."""
    if not isinstance(speed, (int, float)) or speed == 0:
        return None
    return -speed if speed < 0 else 1 / speed


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("config")
    parser.add_argument("--tsv")
    parser.add_argument("--state", action="append", default=[])
    parser.add_argument("--weapon", default="rfl", choices=["rfl", "pst", "lnr", "non"])
    args = parser.parse_args()
    with open(args.config, encoding="utf-8", errors="replace") as handle:
        moves = Moves(parse(handle.read()))
    if args.state:
        for name in args.state:
            print(name, "exists" if name.lower() in moves.states else "MISSING")
            for field in FIELDS + ["ConnectTo", "InterpolateTo", "file"]:
                print(f"  {field} = {moves.get(name, field)}")
        return 0
    rows = []
    for code, stance in STANCES:
        for mcode, gait in GAITS:
            for hold in ("Sras", "Slow"):
                for d in DIRS:
                    name = f"Amov{code}{mcode}{hold}W{args.weapon}D{d}"
                    if name.lower() not in moves.states:
                        continue
                    stop = f"Amov{code}MstpSrasW{args.weapon}Dnon"
                    to = moves.get(name, "InterpolateTo") or []
                    frm = moves.get(stop, "InterpolateTo") or []
                    con = moves.get(stop, "ConnectTo") or []
                    low = [str(x).lower() for x in to[0::2]]
                    row = dict(state=name, stance=stance, gait=gait, rifle="up" if hold == "Sras" else "down", dir=d,
                               cycle_s=seconds(moves.get(name, "speed")),
                               from_stop="interpolate" if name.lower() in [str(x).lower() for x in frm[0::2]] else
                               "connect" if name.lower() in [str(x).lower() for x in con[0::2]] else "no",
                               to_stop="interpolate" if stop.lower() in low else "no")
                    for field in FIELDS[1:]:
                        row[field] = moves.get(name, field)
                    rows.append(row)
    cols = list(rows[0].keys())
    out = open(args.tsv, "w", encoding="utf-8") if args.tsv else sys.stdout
    print("\t".join(cols), file=out)
    for row in rows:
        print("\t".join("" if row[c] is None else f"{row[c]:.3f}" if isinstance(row[c], float) else str(row[c]) for c in cols), file=out)
    if args.tsv:
        out.close()
        print(f"{len(rows)} states written to {args.tsv}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
