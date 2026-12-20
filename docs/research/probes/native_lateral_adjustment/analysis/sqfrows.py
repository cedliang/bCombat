"""Parse SQF `str` arrays logged with a tag prefix in an RPT."""
import re

_TOKEN = re.compile(r'\s*(?:(\[)|(\])|(,)|"((?:[^"]|"")*)"|(true|false|any|<null>|objNull|grpNull)|([-+0-9.eE]+(?:e[-+]?\d+)?)|([A-Za-z_][\w:#.-]*))')


def parse(text):
    pos = 0
    stack = [[]]
    while pos < len(text):
        m = _TOKEN.match(text, pos)
        if not m:
            raise ValueError(f"bad token at {pos}: {text[pos:pos+40]!r}")
        pos = m.end()
        lb, rb, comma, s, kw, num, ident = m.groups()
        if lb:
            stack.append([])
        elif rb:
            v = stack.pop()
            stack[-1].append(v)
        elif comma:
            continue
        elif s is not None:
            stack[-1].append(s.replace('""', '"'))
        elif kw:
            stack[-1].append({"true": True, "false": False}.get(kw))
        elif num:
            try:
                stack[-1].append(float(num))
            except ValueError:
                stack[-1].append(num)
        elif ident:
            stack[-1].append(ident)
        if pos >= len(text.rstrip()):
            break
    return stack[0][0]


def rows(path, tag):
    out = []
    shard = 0
    pref = f"[{tag}] "
    for line in open(path, encoding="utf-8", errors="replace"):
        if line.startswith("===== SHARD") or "SUITE_START" in line:
            shard += 1
        i = line.find(pref)
        if i < 0:
            continue
        body = line[i + len(pref):].strip()
        quoted = line[:i].rstrip().endswith('"')
        if quoted and body.endswith('"'):
            body = body[:-1]
        if not body.startswith("["):
            continue
        if quoted:
            body = body.replace('""', '"')
        try:
            r = parse(body)
        except Exception:
            continue
        out.append((shard, r))
    return out
