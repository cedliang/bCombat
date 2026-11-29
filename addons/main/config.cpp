class CfgPatches
{
	class bcombat
	{
		units[] = { };
		weapons[] = { };
		requiredAddons[] = {"A3_Characters_F", "CBA_Extended_EventHandlers", "cba_main"};
		requiredVersion = 2.14;
		version = "0.18";
		versionStr = "0.18";
		versionDesc = "bCombat | infantry AI mod";
		versionAr[] = {0,18,0};
		author[] = {"fabrizio_T"};
	};
};

class Extended_PreInit_EventHandlers
{
	class bcombat
	{
		init = "call compile preprocessFileLineNumbers '\x\bcombat\addons\main\XEH_preInit.sqf'";
	};
};

class Extended_PostInit_EventHandlers
{
	class bcombat
	{
		init = "call compile preprocessFileLineNumbers '\x\bcombat\addons\main\XEH_postInit.sqf'";
	};
};

class CfgVehicles
{
	class Land;
	class Man: Land{};
	class CAManBase: Man
	{
		fsmDanger = "x\bcombat\addons\main\fsm\danger.fsm";
	};
};
