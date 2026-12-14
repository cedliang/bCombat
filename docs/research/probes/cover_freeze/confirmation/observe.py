"""Diagnostic only. Copy the candidate helper with logging at the existing write. Record knowledge on entry to travel."""
import sys, shutil, tempfile, subprocess
from pathlib import Path
from unittest.mock import patch
import replay
from replay import launch, commit, out, folder
def revised(text, target, replacement):
    assert text.count(target)==1,target
    return text.replace(target,replacement)
def observe(panel, rotations):
    assert panel in ('suddenOn','freshEarlyOn','suddenGroupOn','freshOn')
    with tempfile.TemporaryDirectory() as temp:
        d=Path(temp)/'cover_freeze'
        d.mkdir()
        for script in folder.glob('*.sqf'):
            shutil.copyfile(script, d/script.name)
        src = subprocess.check_output(['git','show',f'{commit}:addons/main/lib/geometry.sqf'],text=True)
        code = 'bcombat_fnc_reveal = {'+src.split('bcombat_fnc_reveal = {',1)[1].split('\n};',1)[0]+'\n};'
        intro = '_raw params ["_group", "_known"'
        code = revised(code,intro,'''[_unit,_enemy,"check"] call BCR_recordWrite;
    '''+intro)
        last='_unit reveal [_enemy, 4];'
        code = revised(code,last,'''[_unit,_enemy,"write"] call BCR_recordWrite;
        '''+last+'''
        [_unit,_enemy,"after"] call BCR_recordWrite;''')
        entry = d/'probe.sqf'
        f=entry.read_text()
        first='private _actors = _all select { _x isKindOf "CAManBase" };'
        f = revised(f,first,first+'''
BCR_ledger = [];
{
    _x params ["_u","_s","","","","","_arm"];
    _u setVariable ["BCR_index",_arm];
    _u setVariable ["BCR_sourceActor",_s];
    private _pair = _u getVariable ["BCR_partner",objNull];
    if (!isNull _pair) then { _pair setVariable ["BCR_index",_arm + 10] };
} forEach _lanes;
BCR_recordWrite = {
    params ["_who","_target","_action"];
    private _data = _who targetKnowledge _target;
    BCR_ledger pushBack ["reg",_who getVariable ["BCR_index",-1],_action,time,diag_frameNo,_who knowsAbout _target,
        _data select 0,_data select 1,_data select 2,str (_data select 4),_data select 5];
};
BCR_savedRegistration = bcombat_fnc_reveal;
'''+code+'\n')
        stop='["clock", _t0, time - _t0, _tick, _gap, _sign] call BCR_log;'
        f=revised(f,stop,stop+'''
bcombat_fnc_reveal = BCR_savedRegistration;
_rows append BCR_ledger;
_rows pushBack ["regCount",count BCR_ledger];''')
        entry.write_text(f)
        p=d/'variants.sqf'
        before='private _result = _this call BCR_originalTravel;'
        p.write_text(revised(p.read_text(),before,'''[_u,_u getVariable "BCR_sourceActor","travel"] call BCR_recordWrite;
    '''+before))
        with patch.object(launch,'HERE',d):
            replay.replay('VR',panel,rotations,'observed'+panel)
if __name__=='__main__':
    panel,n=sys.argv[1:]
    observe(panel,range(1,int(n)+1))
