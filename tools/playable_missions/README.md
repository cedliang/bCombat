# Playable multi-squad teamfight scenes

These single-player spectator missions reproduce the four core 24v24 teamfight benchmark layouts with standard bCombat gameplay settings, normal perception (no `reveal`), live opposition and damage enabled. They leave every bCombat setting untouched so you can judge builds by eye under your own settings.

## Included missions

| Folder | World | Layout |
| --- | --- | --- |
| `TeamfightBrokenGround.VR` | VR | 24v24 broken ground advance with low barriers, tall blind fences/walls, support push and counter-move; includes an action to trigger the 90° east route edit |
| `TeamfightVillage.VR` | VR | 24v24 defended village across three parallel streets with houses, compound walls and reserve redeploy |
| `TeamfightVillage.Altis` | Altis | 24v24 real-terrain Sofia defended village along the southwest-to-northeast street corridors |
| `TeamfightWaypointless.VR` | VR | 24v24 waypointless combat against an opponent that shifts position twice (at 45 s and 95 s) |

## How to run in Arma 3

1. Copy the desired mission folder(s) into your Arma 3 profile `missions/` directory (for example `Documents\Arma 3\missions\`).
2. Launch Arma 3 with CBA_A3 and the bCombat build you want to observe.
3. Open the mission in the Eden Editor (Play Scenario) or Singleplayer -> Scenarios.
4. Use the mouse-wheel action menu to:
   - Start with West attacking or East attacking (mirrored sides on the same terrain).
   - Switch between overhead overview, follow-squad cameras (`A1`, `A2`, `A3`, `D1`, `D2`, `D3`), or free player movement.
   - Trigger an optional route edit (in `TeamfightBrokenGround.VR`) or reset the battle.

3D markers label each soldier by squad and slot (`A1-0`..`D3-7`) and colour-code live status: cyan/blue = advancing, green = protected with sight, amber = blind stationary behind cover, red = suppressed/under fire.
