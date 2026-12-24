// The probe's own addon, packed next to the unmodified bCombat build by run.py. bCombat replaces fsmDanger on
// CAManBase for every soldier; these classes get Arma's own value back, so that a squad with the engine's danger
// handling can fight in the same mission as bCombat's soldiers.
class CfgPatches
{
	class bct_arms
	{
		units[] = {};
		weapons[] = {};
		requiredAddons[] = {"A3_Characters_F", "bcombat"};
		requiredVersion = 2.22;
	};
};
class CfgVehicles
{
	class B_Soldier_F;
	class B_Soldier_TL_F;
	class B_Soldier_AR_F;
	class O_Soldier_F;
	class BCT_B_Soldier_F: B_Soldier_F { fsmDanger = "-"; };
	class BCT_B_Soldier_TL_F: B_Soldier_TL_F { fsmDanger = "-"; };
	class BCT_B_Soldier_AR_F: B_Soldier_AR_F { fsmDanger = "-"; };
	class BCT_O_Soldier_F: O_Soldier_F { fsmDanger = "-"; };
};
