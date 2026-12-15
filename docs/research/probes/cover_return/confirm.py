"""Separate one cue from re-entry and smoke with the same observer and builds."""
import run

original = run.wire


def wire(mission):
    original(mission)
    bench = mission / "bench/bench_return.sqf"
    text = bench.read_text()
    start = text.index('private _scenarios = [')
    end = text.index('];', start)
    text = text[:start] + '''private _scenarios = [
	["single", 68, 9, ["first","first","first","first","first","first","spare","soloQuiet","soloQuiet"]],
	["smoky", 68, 9, ["first","first","first","first","rapid","rapid","spare","soloQuiet","soloQuiet"]]
''' + text[end:]
    # The last two lanes leave the two solo obligations unprompted.
    replacements = {
        '_live || _name == "activity"': '_live || _name in ["single","smoky"]',
        '_name == "alternatives" || _live': '_name == "smoky"',
        'case "solo":': 'case "soloQuiet"; case "solo":',
        '_name == "private" || { _name == "activity" && { _id >= 6 } } || { _windowTest && { _id in [2,5] } }':
            '_id in [1,3,5,8]',
        '["attached","solo","untouched"': '["attached","solo","soloQuiet","untouched"',
    }
    for old, new in replacements.items():
        if text.count(old) != 1:
            raise ValueError(old)
        text = text.replace(old, new)
    if text.count('["once","untouched","partner"]') != 2:
        raise ValueError("unexpected subsequent passes")
    text = text.replace('["once","untouched","partner"]', '["once","untouched","partner","soloQuiet"]')
    bench.write_text(text)


if __name__ == "__main__":
    run.wire = wire
    raise SystemExit(run.main())
