#include <sourcemod>
#include <sdktools>
#include <profiler>

#pragma newdecls required
#include <navmesh>

#undef REQUIRE_EXTENSIONS
#tryinclude <navbot_stocks>

#define PLUGIN_VERSION "26w53a"

public Plugin myinfo = 
{
    name = "SourcePawn Navigation Mesh Test",
    author	= "KitRifty, Benoist3012, Heapons",
    description	= "Testing plugin of the Navigation Mesh plugin.",
    version = PLUGIN_VERSION,
    url = "https://github.com/Heapons/sourcepawn-navmesh"
}

static const char libraries[][] =
{
	// Extensions
    "navbot.ext"
};

enum
{
	// Extensions
    navbot,

	MAX_LIBRARIES
}

bool g_Libraries[MAX_LIBRARIES];

float g_flTrackNavAreaThinkRate = 0.1;
float g_flTrackNavAreaNextThink = 0.0;

int g_iPathLaserModelIndex = -1;
int g_iPlayerTrackNavMode[MAXPLAYERS + 1] = { 0, ... };

EngineVersion g_EngineVersion;

Handle g_hPlayerTrackNavAreaInfoHudSync = null;

public void OnPluginStart()
{
	RegAdminCmd("sm_navmesh_collectsurroundingareas", Command_NavMeshCollectSurroundingAreas, ADMFLAG_CHEATS);
	RegAdminCmd("sm_navmesh_buildpath", Command_NavMeshBuildPath, ADMFLAG_CHEATS);
	RegAdminCmd("sm_navmesh_getnearestarea", Command_GetNearestArea, ADMFLAG_CHEATS);
	RegAdminCmd("sm_navmesh_show", Command_Show, ADMFLAG_CHEATS);
	RegAdminCmd("sm_navmesh_goto", Command_AreaTeleport, ADMFLAG_CHEATS);

	g_EngineVersion = GetEngineVersion();
	g_hPlayerTrackNavAreaInfoHudSync = CreateHudSynchronizer();
}

public void OnAllPluginsLoaded()
{
    for (int i = 0; i < MAX_LIBRARIES; i++)
    {
        if (StrContains(libraries[i], ".ext") == (strlen(libraries[i]) - 4))
            g_Libraries[i] = GetExtensionFileStatus(libraries[i]) > 0;
        else
        	g_Libraries[i] = LibraryExists(libraries[i]);
    }
}

public void OnLibraryAdded(const char[] name)
{
	for (int i = 0; i < MAX_LIBRARIES; i++)
	{
		if (StrEqual(name, libraries[i]))
		{
			g_Libraries[i] = true;
			break;
		}
	}
}

public void OnLibraryRemoved(const char[] name)
{
	for (int i = 0; i < MAX_LIBRARIES; i++)
	{
		if (StrEqual(name, libraries[i]))
		{
			g_Libraries[i] = false;
			break;
		}
	}
}

public void OnMapStart()
{
	g_iPathLaserModelIndex = PrecacheModel("materials/sprites/laserbeam.vmt");

	g_flTrackNavAreaNextThink = 0.0;
}

void DrawNavArea(int client, CNavArea area, const int color[4], float duration=0.15) 
{
	if (!IsClientInGame(client) || area == INVALID_NAV_AREA)
		return;

	float from[3], to[3];
	area.GetCorner(NAV_CORNER_NORTH_WEST, from);
	area.GetCorner(NAV_CORNER_NORTH_EAST, to);
	from[2] += 2; to[2] += 2;

	TE_SetupBeamPoints(from, to, g_iPathLaserModelIndex, g_iPathLaserModelIndex, 0, 30, duration, 1.0, 1.0, 0, 0.0, color, 1);
	TE_SendToClient(client);

	area.GetCorner(NAV_CORNER_NORTH_EAST, from);
	area.GetCorner(NAV_CORNER_SOUTH_EAST, to);
	from[2] += 2; to[2] += 2;

	TE_SetupBeamPoints(from, to, g_iPathLaserModelIndex, g_iPathLaserModelIndex, 0, 30, duration, 1.0, 1.0, 0, 0.0, color, 1);
	TE_SendToClient(client);

	area.GetCorner(NAV_CORNER_SOUTH_EAST, from);
	area.GetCorner(NAV_CORNER_SOUTH_WEST, to);
	from[2] += 2; to[2] += 2;

	TE_SetupBeamPoints(from, to, g_iPathLaserModelIndex, g_iPathLaserModelIndex, 0, 30, duration, 1.0, 1.0, 0, 0.0, color, 1);
	TE_SendToClient(client);

	area.GetCorner(NAV_CORNER_SOUTH_WEST, from);
	area.GetCorner(NAV_CORNER_NORTH_WEST, to);
	from[2] += 2; to[2] += 2;

	TE_SetupBeamPoints(from, to, g_iPathLaserModelIndex, g_iPathLaserModelIndex, 0, 30, duration, 1.0, 1.0, 0, 0.0, color, 1);
	TE_SendToClient(client);
}

void NavBot_DrawNavArea(int client, Address area, const int color[4], float duration=0.15)
{
	if (!IsClientInGame(client) || area == Address_Null)
		return;

	float from[3], to[3];
	NavBotNavArea.GetCorner(area, NAVBOT_NAV_CORNER_NORTH_WEST, from);
	NavBotNavArea.GetCorner(area, NAVBOT_NAV_CORNER_NORTH_EAST, to);
	from[2] += 2; to[2] += 2;

	TE_SetupBeamPoints(from, to, g_iPathLaserModelIndex, g_iPathLaserModelIndex, 0, 30, duration, 1.0, 1.0, 0, 0.0, color, 1);
	TE_SendToClient(client);

	NavBotNavArea.GetCorner(area, NAVBOT_NAV_CORNER_NORTH_EAST, from);
	NavBotNavArea.GetCorner(area, NAVBOT_NAV_CORNER_SOUTH_EAST, to);
	from[2] += 2; to[2] += 2;

	TE_SetupBeamPoints(from, to, g_iPathLaserModelIndex, g_iPathLaserModelIndex, 0, 30, duration, 1.0, 1.0, 0, 0.0, color, 1);
	TE_SendToClient(client);

	NavBotNavArea.GetCorner(area, NAVBOT_NAV_CORNER_SOUTH_EAST, from);
	NavBotNavArea.GetCorner(area, NAVBOT_NAV_CORNER_SOUTH_WEST, to);
	from[2] += 2; to[2] += 2;

	TE_SetupBeamPoints(from, to, g_iPathLaserModelIndex, g_iPathLaserModelIndex, 0, 30, duration, 1.0, 1.0, 0, 0.0, color, 1);
	TE_SendToClient(client);

	NavBotNavArea.GetCorner(area, NAVBOT_NAV_CORNER_SOUTH_WEST, from);
	NavBotNavArea.GetCorner(area, NAVBOT_NAV_CORNER_NORTH_WEST, to);
	from[2] += 2; to[2] += 2;

	TE_SetupBeamPoints(from, to, g_iPathLaserModelIndex, g_iPathLaserModelIndex, 0, 30, duration, 1.0, 1.0, 0, 0.0, color, 1);
	TE_SendToClient(client);
}

public void OnGameFrame()
{
	if (GetGameTime() >= g_flTrackNavAreaNextThink)
	{
		g_flTrackNavAreaNextThink = GetGameTime() + g_flTrackNavAreaThinkRate;

		for (int client = 1; client <= MaxClients; client++)
		{
			static const int DefaultAreaColor[] = { 255, 0, 0, 255 };
			static const int FocusedAreaColor[] = { 255, 255, 0, 255 };
			static const int IncomingAreaColor[] = { 255, 165, 0, 255 };

			if (!IsClientInGame(client))
				continue;
			
			switch (g_iPlayerTrackNavMode[client])
			{
				// Valve NavMesh
				case 1:
				{
					float flEyePos[3], flEyeDir[3], flEndPos[3];
					GetClientEyePosition(client, flEyePos);
					GetClientEyeAngles(client, flEyeDir);
					GetAngleVectors(flEyeDir, flEyeDir, NULL_VECTOR, NULL_VECTOR);
					NormalizeVector(flEyeDir, flEyeDir);
					ScaleVector(flEyeDir, 1000.0);
					AddVectors(flEyePos, flEyeDir, flEndPos);

					Handle hTrace = TR_TraceRayFilterEx(flEyePos,
						flEndPos,
						MASK_PLAYERSOLID_BRUSHONLY,
						RayType_EndPoint,
						TraceRayDontHitEntity,
						client);

					TR_GetEndPosition(flEndPos, hTrace);
					delete hTrace;

					CNavArea area = NavMesh_GetNearestArea(flEndPos);
					if (area == INVALID_NAV_AREA)
						continue;

					DrawNavArea(client, area, FocusedAreaColor);

					ArrayList connections = new ArrayList();
					area.GetAdjacentList(NAV_DIR_COUNT, connections);
					ArrayList incomingConnections = new ArrayList();
					area.GetIncomingConnections(NAV_DIR_COUNT, incomingConnections);

					for (int i = 0; i < connections.Length; i++)
					{
						DrawNavArea(client, connections.Get(i), DefaultAreaColor);	
					}

					for (int i = 0; i < incomingConnections.Length; i++)
					{
						DrawNavArea(client, incomingConnections.Get(i), IncomingAreaColor);
					}

					switch (g_EngineVersion)
					{
						case Engine_Left4Dead2:
						{
							PrintHintText(client, "ID: %d, # Connections: %d, # Incoming: %d", area.ID, connections.Length, incomingConnections.Length);
						}
						default:
						{
							SetHudTextParams(-1.0, 0.75, 0.2, 255, 255, 0, 150, 0, 0.0, 0.0, 0.0);
							ShowSyncHudText(client, g_hPlayerTrackNavAreaInfoHudSync, "ID: %d\n# Connections: %d\n# Incoming: %d\n", area.ID, connections.Length, incomingConnections.Length);
						}
					}

					delete connections;
					delete incomingConnections;
				}
				// NavBot NavMesh
				case 2:
				{
					if (!g_Libraries[navbot])
						continue;

					if (!NavBotNavMesh.IsLoaded())
						continue;

					float flEyePos[3], flEyeDir[3], flEndPos[3];
					GetClientEyePosition(client, flEyePos);
					GetClientEyeAngles(client, flEyeDir);
					GetAngleVectors(flEyeDir, flEyeDir, NULL_VECTOR, NULL_VECTOR);
					NormalizeVector(flEyeDir, flEyeDir);
					ScaleVector(flEyeDir, 1000.0);
					AddVectors(flEyePos, flEyeDir, flEndPos);

					Handle hTrace = TR_TraceRayFilterEx(flEyePos,
						flEndPos,
						MASK_PLAYERSOLID_BRUSHONLY,
						RayType_EndPoint,
						TraceRayDontHitEntity,
						client);

					TR_GetEndPosition(flEndPos, hTrace);
					delete hTrace;

					Address area = NavBotNavMesh.GetNearestNavArea(flEndPos, 1000.0, false, false);
					if (area == Address_Null)
						continue;

					NavBot_DrawNavArea(client, area, FocusedAreaColor);

					for (int dir = 0; dir < view_as<int>(NAVBOT_NAV_DIR_NUM_DIRECTIONS); dir++)
					{
						int iAdjacentCount = NavBotNavArea.GetAdjacentAreaCount(area, view_as<NavBotNavDirType>(dir));

						for (int i = 0; i < iAdjacentCount; i++)
						{
							Address adjacentArea = NavBotNavArea.GetAdjacentArea(area, view_as<NavBotNavDirType>(dir), i);
							NavBot_DrawNavArea(client, adjacentArea, DefaultAreaColor);
						}
					}

					int iAreaID = NavBotNavArea.GetID(area);

					switch (g_EngineVersion)
					{
						case Engine_Left4Dead2:
						{
							PrintHintText(client, "ID: %d", iAreaID);
						}
						default:
						{
							SetHudTextParams(-1.0, 0.75, 0.2, 255, 255, 0, 150, 0, 0.0, 0.0, 0.0);
							ShowSyncHudText(client, g_hPlayerTrackNavAreaInfoHudSync, "ID: %d\n", iAreaID);
						}
					}
				}
			}
		}
	}
}

public void OnClientDisconnect(int client)
{
	g_iPlayerTrackNavMode[client] = 0;
}

public Action Command_Show(int client,int args)
{
	if (args < 1) 
	{
		ReplyToCommand(client, "Usage: sm_navmesh_show <0|1|2>\n\x040\x01 = Disabled, \x041\x01 = \x05Valve NavMesh\x01, \x042\x01 = \x05NavBot NavMesh\x01");
		return Plugin_Handled;
	}

	char sArg[16];
	GetCmdArg(1, sArg, sizeof(sArg));
	int mode = StringToInt(sArg);

	switch (mode)
	{
		case 1:
		{
			if (!NavMesh_Exists())
				return Plugin_Handled;
		}
		case 2:
		{
			if (!g_Libraries[navbot])
				return Plugin_Handled;

			if (!NavBotNavMesh.IsLoaded())
				return Plugin_Handled;
		}
	}

	g_iPlayerTrackNavMode[client] = mode;

	return Plugin_Handled;
}

public Action Command_GetNearestArea(int client,int args)
{
	if (!NavMesh_Exists()) return Plugin_Handled;
	float flEyePos[3], flEyeDir[3], flEndPos[3];
	GetClientEyePosition(client, flEyePos);
	GetClientEyeAngles(client, flEyeDir);
	GetAngleVectors(flEyeDir, flEyeDir, NULL_VECTOR, NULL_VECTOR);
	NormalizeVector(flEyeDir, flEyeDir);
	ScaleVector(flEyeDir, 1000.0);
	AddVectors(flEyePos, flEyeDir, flEndPos);
	
	Handle hTrace = TR_TraceRayFilterEx(flEyePos,
		flEndPos,
		MASK_PLAYERSOLID_BRUSHONLY,
		RayType_EndPoint,
		TraceRayDontHitEntity,
		client);
	
	TR_GetEndPosition(flEndPos, hTrace);
	CloseHandle(hTrace);
	
	CNavArea area = NavMesh_GetNearestArea(flEndPos);
	if (area != INVALID_NAV_AREA)
	{
		PrintToChat(client, "Nearest area ID: \x04%d", area.ID);
	}
	else
	{
		PrintToChat(client, "Could not find an area.");
	}
	
	return Plugin_Handled;
}

public Action Command_NavMeshCollectSurroundingAreas(int client,int args)
{
	return Plugin_Handled;
}

public Action Command_NavMeshBuildPath(int client,int args)
{
	if (args < 2)
	{
		ReplyToCommand(client, "Usage: sm_navmesh_buildpath <start area ID> <goal area ID>");
		return Plugin_Handled;
	}
	
	if (!NavMesh_Exists()) return Plugin_Handled;
	
	char sStartAreaID[64], sGoalAreaID[64];
	GetCmdArg(1, sStartAreaID, sizeof(sStartAreaID));
	GetCmdArg(2, sGoalAreaID, sizeof(sGoalAreaID));
	
	CNavArea startArea =  NavMesh_FindAreaByID(StringToInt(sStartAreaID));
	CNavArea goalArea = NavMesh_FindAreaByID(StringToInt(sGoalAreaID));
	
	if (startArea == INVALID_NAV_AREA || goalArea == INVALID_NAV_AREA) return Plugin_Handled;
	
	float flGoalPos[3];
	goalArea.GetCenter(flGoalPos);

	int iColor[4] = { 0, 255, 0, 255 };
	
	float flMaxPathLength = 0.0;
	if (args > 2)
	{
		char sMaxPathLength[64];
		GetCmdArg(3, sMaxPathLength, sizeof(sMaxPathLength));
		flMaxPathLength = StringToFloat(sMaxPathLength);
		
		if (flMaxPathLength < 0.0) return Plugin_Handled;
	}
	
	float flMaxStepSize = 0.0;
	if (args > 3)
	{
		char sMaxStepSize[64];
		GetCmdArg(4, sMaxStepSize, sizeof(sMaxStepSize));
		flMaxStepSize = StringToFloat(sMaxStepSize);
	}
	
	CNavArea closestArea = INVALID_NAV_AREA;
	
	Profiler profiler = CreateProfiler();
	profiler.Start();
	
	bool bBuiltPath = NavMesh_BuildPath(startArea, goalArea, flGoalPos, NavMeshShortestPathCost, _, closestArea, flMaxPathLength, flMaxStepSize);
	
	profiler.Stop();
	float flProfileTime = profiler.Time;
	delete profiler;

	if (client > 0) 
	{
		PrintToChat(client, "Build path time: %f\nReached goal: %d", flProfileTime, bBuiltPath);
		
		CNavArea tempArea = closestArea;
		CNavArea parentArea = tempArea.Parent;

		int iNavDirection;
		float flHalfWidth;
		float flCenterPortal[3], flClosestPoint[3];
		
		ArrayList positions = new ArrayList(3);
		positions.PushArray(flGoalPos, 3);

		while (parentArea != INVALID_NAV_AREA)
		{
			float flTempAreaCenter[3], flParentAreaCenter[3];
			tempArea.GetCenter(flTempAreaCenter);
			parentArea.GetCenter(flParentAreaCenter);

			iNavDirection = tempArea.ComputeDirection(flParentAreaCenter);
			tempArea.ComputePortal(parentArea, iNavDirection, flCenterPortal, flHalfWidth);
			tempArea.ComputeClosestPointInPortal(parentArea, iNavDirection, flCenterPortal, flClosestPoint);

			flClosestPoint[2] = tempArea.GetZ(flClosestPoint);
			positions.PushArray(flClosestPoint, 3);

			tempArea = parentArea;
			parentArea = tempArea.Parent;
		}
		
		float flStartPos[3];
		startArea.GetCenter(flStartPos);
		positions.PushArray(flStartPos, 3);

		for (int i = positions.Length - 1; i > 0; i--)
		{
			float flFromPos[3], flToPos[3];
			positions.GetArray(i, flFromPos, 3);
			positions.GetArray(i - 1, flToPos, 3);

			TE_SetupBeamPoints(flFromPos, flToPos, g_iPathLaserModelIndex, g_iPathLaserModelIndex, 0, 30, 5.0, 5.0, 5.0, 5,  0.0, iColor, 30);
			TE_SendToClient(client);
		}
	}
	else 
	{
		PrintToServer("Path built!\nBuild path time: %f\nReached goal: %d", flProfileTime, bBuiltPath);
	}
	
	return Plugin_Handled;
}

public Action Command_AreaTeleport(int client, int args)
{
    if (args < 1)
    {
        ReplyToCommand(client, "Usage: sm_navmesh_goto <area ID>");
        return Plugin_Handled;
    }

    if (!NavMesh_Exists()) return Plugin_Handled;

    char sAreaID[64];
    GetCmdArg(1, sAreaID, sizeof(sAreaID));
    int iAreaID = StringToInt(sAreaID);

    CNavArea area = NavMesh_FindAreaByID(iAreaID);
    if (area == INVALID_NAV_AREA)
    {
        ReplyToCommand(client, "Could not find an area.");
        return Plugin_Handled;
    }

    float flCenter[3];
    area.GetCenter(flCenter);

    flCenter[2] += HalfHumanHeight;

    TeleportEntity(client, flCenter, NULL_VECTOR, NULL_VECTOR);

    ReplyToCommand(client, "Teleported to area ID: \x04%d", iAreaID);
    
	return Plugin_Handled;
}

public bool TraceRayDontHitEntity(int entity,int mask, any data)
{
	if (entity == data) return false;
	return true;
}