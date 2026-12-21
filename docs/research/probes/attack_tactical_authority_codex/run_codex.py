"""Use the existing study's isolated launcher, sensors and checked readers with an explicit build."""

from pathlib import Path
import subprocess
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
T = ROOT / 'tmp/attack_tactical_authority_codex'
ORIGINAL = T / 'original' if T.is_dir() else ROOT / 'original'
OLD = ORIGINAL / 'docs/research/probes/attack_authority_openai'
sys.path[:0] = [str(OLD), str(HERE.parent)]
import launch
import check


def configure(ref, pbo):
    launch.BASE = check.BASE = ref
    launch.PBO = check.PBO = pbo


def inputs():
    settings = (HERE.parent / 'server.sqf').read_bytes().replace(b'"bcombat_allow_cqb_radar", ', b'')
    desc = (launch.h.MISSION_SRC_DIR / 'description.ext').read_bytes()
    files = {p.name: p.read_bytes() for p in OLD.glob('*.sqf')}
    # No replacement copies of production command issuers. Use owner logs and claim observations.
    files.update({'initServer.sqf': settings, 'description.ext': desc.split(b'class Extended_InitPost_EventHandlers')[0],
                  'cba_settings.sqf': b'', 'observe.sqf': launch.observed()['observe.sqf'], 'issues.sqf': b'// owner events only'})
    screen = files['screen.sqf'].decode()
    screen = screen.replace('case "return":', '''case "pulse": {["none","now","frame","long","private","halt","unmask","restore"]};
    case "return":''').replace('if (_variant=="return") then', 'if (_variant in ["return","pulse"]) then')
    screen = screen.replace('if (_variant in ["buried","return"]) then {doStop', 'if (_variant in ["buried","return"] || {_name in ["private","halt","unmask"]}) then {doStop')
    screen = screen.replace('case 2: {', '''case 2: { if (_variant=="pulse") exitWith {
                    if (_name=="private") then {_f doMove (_p vectorAdd [65,-5,0])};
                    if (_name=="halt") then {doStop _f};
                };''').replace('case 3: {','case 3: { if (_variant=="pulse") exitWith {isNil {\n'+
                  (HERE / 'pulse_codex.sqf').read_text()+'\n}};')
    screen = screen.replace('[[4,12,36,46]', '[[4,12,17,54]')
    files['screen.sqf'] = screen.encode()
    files["control.sqf"] = files["control.sqf"].replace(b'    if (AA_arm!="brake")',
        (HERE / 'hold_codex.sqf').read_bytes() + b'    if (AA_arm!="brake")')
    files["trip.sqf"] = files["trip.sqf"].replace(b'_e,"request"',b'_e,"incoming fire"')
    if "screen_RED_travel" in sys.argv:
        files['screen.sqf'] = screen.replace('"pulse"', '"travel"').replace('["travel",_t', '["pulse",_t').replace(
            'private _before =', '_f disableAI "TARGET"; _f disableAI "AUTOTARGET"; _f doWatch objNull; private _before ='
        ).replace('["pulse",_t', '_f forceSpeed 20; ["pulse",_t').replace('        {\n            private _u = _x;',
            '''        if (_t>27 && {getForcedSpeed _f==20}) then {
            _f enableAI "TARGET"; _f enableAI "AUTOTARGET"; _f forceSpeed -1;
        };
        {
            private _u = _x;''').encode()
    if any(arg.endswith(("_final", "_short")) for arg in sys.argv):
        files['issues.sqf'] = (HERE/'time_codex.sqf').read_bytes()
    if any(arg.startswith("trip_led_") for arg in sys.argv):
        files["trip.sqf"] = files["trip.sqf"].replace(b'CD_blue = [];', b"""CD_blue = [];
bcombat_allow_player_group_cover = true;
if (AA_arm=="led") then { bcombat_fnc_is_player_led = { (_this select 0) in CD_blue }; };
""")
    if "trip_recover_native" in sys.argv:
        trip = files['trip.sqf'].decode().replace('(["YELLOW","RED"] select (_slot<2))', '"RED"')
        trip = trip.replace('[18,8,20,8,7,7,7,7]', '[18,8,18,8,18,8,18,8]').replace('[5,7]', '[2,3,6,7]')
        trip = trip.replace('group _u reveal [_e,4];', 'group _u reveal [_e,4]; _u doFire _e;')
        trip = trip.replace('[10,10.65,19,21,27,32,37]', '[10,20,43]')
        a, b = trip.index('case 2: {'), trip.index('                };\n            } forEach _lanes;')
        files['trip.sqf'] = (trip[:a]+(HERE/'loss_codex.sqf').read_text()+trip[b:]).encode()
    if "trip_guard_native" in sys.argv:
        trip = files['trip.sqf'].decode().replace('(["YELLOW","RED"] select (_slot<2))', '"RED"')
        trip = trip.replace('[18,8,20,8,7,7,7,7]', '[8,8,8,8,8,8,18,18]')
        trip = trip.replace('group _u reveal [_e,4];','group _u reveal [_e,4]; _u doFire _e; _u setVariable ["CD_guard",_slot];')
        trip = trip.replace('[10,10.65,19,21,27,32,37]', '[10]').replace('_e,"incoming fire"', '_e,["incoming fire","reconsider","hit"] select ([0,0,1,2,0,0,0,0] select _slot)')
        files['trip.sqf'] = trip.encode()
        files['issues.sqf'] = (HERE/'guard_codex.sqf').read_bytes()
    return files


if __name__ == '__main__':
    rev = subprocess.check_output(['git','rev-parse',sys.argv.pop(1)+'^{commit}'],text=True).strip()
    binary = sys.argv.pop(1)
    configure(rev, binary)
    launch.inputs = inputs
    sys.exit(launch.main())
