#include "script_mod.hpp"

class CfgPatches
{
	class bcombat
	{
		units[] = { };
		weapons[] = { };
		requiredAddons[] = {"A3_Characters_F", "CBA_Extended_EventHandlers", "cba_main"};
		requiredVersion = 2.14;
		version = BCOMBAT_VERSION_STR;
		versionStr = BCOMBAT_VERSION_STR;
		versionDesc = "bCombat | infantry AI mod";
		versionAr[] = {BCOMBAT_VERSION_AR};
		author = "fabrizio_T";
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
	class Man;
	class CAManBase: Man
	{
		fsmDanger = "x\bcombat\addons\main\fsm\danger.fsm";
	};
};
