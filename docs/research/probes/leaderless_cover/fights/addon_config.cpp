// The probe's own addon, packed next to the unmodified bCombat build by run.py. bCombat replaces fsmDanger on CAManBase for every
// soldier. This class gets Arma's own value back, so that the ambushers are Arma's own soldiers.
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
	class O_Soldier_F;
	class BCT_O_Soldier_F: O_Soldier_F { fsmDanger = "-"; };
};
