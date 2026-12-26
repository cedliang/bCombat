// The quiet wall under a native attack. The six cases in halt_keep
// use the same permissions as the combat wall in test_halt_cover_rules.
// Keep the thirty-second watch on its own mission clock.
private _limits = [bcombat_degradation_distance,bcombat_danger_max_distance,bcombat_allow_smoke_grenades,bcombat_allow_initiative];
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_smoke_grenades = false;
bcombat_allow_initiative = false;

#include "halt_keep.sqf"

bcombat_allow_initiative = _limits select 3;
bcombat_allow_smoke_grenades = _limits select 2;
bcombat_danger_max_distance = _limits select 1;
bcombat_degradation_distance = _limits select 0;
