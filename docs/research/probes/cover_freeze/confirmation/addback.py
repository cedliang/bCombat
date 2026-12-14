"""Restore a single strength four write in the old location. Compare both timings independently, same P2 release."""
from observe import *
def body(module, name):
    s = subprocess.check_output(['git','show',f'{commit}:addons/main/lib/{module}.sqf'],text=True)
    marker=name+' = {'
    assert s.count(marker)==1
    return marker+s.split(marker,1)[1].split('\n};',1)[0]+'\n};\n'
def build():
    h=body("hearing","bcombat_fnc_hearing_leader").replace('bcombat_fnc_hearing_leader = {','BCB_originalHearing = {')
    anchor='if (!(isPlayer (leader _listener)) && { _prec >= 2 })'
    h=revised(h,anchor,'[_listener,_unit,1,"heard"] call BCR_compare;\n    '+anchor)
    b=body("suppression","bcombat_fnc_bullet_incoming")
    anchor='[_unit, _shooter, _proximity, _dist, _ang, _suppressed, _visible, _speed, _isSilenced, _evidence] call bcombat_fnc_bullet_react;'
    b=revised(b,anchor,'if (!_isSilenced) then { [_unit,_shooter,2,"incoming"] call BCR_compare };\n        '+anchor)
    return '''
BCR_savedHear = BCB_originalHearing;
BCR_savedPass = bcombat_fnc_bullet_incoming;
BCR_compare = {
    params ["_ai","_actor","_which","_kind"];
    if ((_ai getVariable ["BCR_sourceActor",objNull]) != _actor) exitWith {};
    if (_ai getVariable ["BCR_timing_" + _kind,false]) exitWith {};
    _ai setVariable ["BCR_timing_" + _kind,true];
    [_ai,_actor,_kind] call BCR_recordWrite;
    if ((_ai getVariable "BCR_index") mod 3 == _which) then {
        [_ai,_actor,"restore"] call BCR_recordWrite;
        _ai reveal [_actor,4];
        [_ai,_actor,"restored"] call BCR_recordWrite;
    };
};
''' + h + b
def alt(panel, rotations):
    assert panel=='suddenOn'
    orig=launch.compare_candidate
    def adapt(*args):
        entry=launch.HERE/'probe.sqf'
        if not (entry.parent/'restore.sqf').exists():
            (entry.parent/'restore.sqf').write_text(build())
            tag='BCR_savedRegistration = bcombat_fnc_reveal;'
            code=revised(entry.read_text(),tag,tag+'\ncall compile preprocessFileLineNumbers "restore.sqf";')
            tag='bcombat_fnc_reveal = BCR_savedRegistration;'
            code=revised(code,tag,tag+'\nBCB_originalHearing = BCR_savedHear;\nbcombat_fnc_bullet_incoming = BCR_savedPass;')
            entry.write_text(code)
        orig(*args)
    origin=replay.replay
    def use(world, panel, rotations, dest):
        return origin(world,panel,rotations,'addback')
    with patch.object(replay,'replay',use), patch.object(launch,'compare_candidate',adapt):
        observe(panel,rotations)
if __name__=='__main__':
    alt('suddenOn',range(1,int(sys.argv[1])+1))
