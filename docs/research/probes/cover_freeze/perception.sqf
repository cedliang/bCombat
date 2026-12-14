// Compare the fixture's explicit reveal with observation and the mod's own reveal helper.
BCR_originalReveal = bcombat_fnc_reveal;
bcombat_fnc_reveal = {
    params ["_u","_enemy"];
    private _arm = _u getVariable ["BCR_arm",""];
    if !(_arm in ["knownHit","observeOnlyHit","skipRevealHit"]) exitWith { _this call BCR_originalReveal };
    private _before = _u knowsAbout _enemy;
    if (_arm != "skipRevealHit") then { _this call BCR_originalReveal };
    (_u getVariable "BCR_checks") pushBack [time,"helper",_arm == "skipRevealHit",_before,_u knowsAbout _enemy];
};
