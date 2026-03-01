

GM.Name = "Trouble in Terrorist Town"
GM.Author = "theGreenBunny"
GM.Email = "thegreenbunny@gmail.com"
GM.Website = "zombiemaster.org"
GM.Version = "260909b"

-- Round status consts
ROUND_WAIT = 1
ROUND_PREP = 2
ROUND_ACTIVE = 3
ROUND_POST = 4

-- Game event log defs
EVENT_KILL = 1
EVENT_SPAWN = 2
EVENT_GAME = 3
EVENT_FINISH = 4
EVENT_SELECTED = 5

WIN_NONE = 1
WIN_TRAITOR = 2
WIN_INNOCENT = 3
WIN_TIMELIMIT = 4

-- No longer using CTakeDamageInfo ammo types, but still using these consts
-- Following match ammo type enum
AMMO_DEAGLE = 2
AMMO_PISTOL = 3
AMMO_MAC10 = 4
AMMO_RIFLE = 5
AMMO_SHOTGUN = 7
-- Following are custom, intentionally out of ammo enum range
AMMO_CROWBAR = 50

-- Traitor menu equipment
EQUIP_NONE = 0
EQUIP_ARMOR = 1
EQUIP_MAX = 2 -- id is valid if EQUIP_NONE < id < EQUIP_MAX

-- Create teams
TEAM_TERROR = 1
TEAM_SPEC = TEAM_SPECTATOR

team.SetUp(TEAM_TERROR, "Terrorists", Color(0, 200, 0, 255), false)
team.SetUp(TEAM_SPEC, "Spectators", Color(200, 200, 0, 255), true)

-- Spawn in the same places
team.SetSpawnPoint(TEAM_TERROR, "info_player_deathmatch")
team.SetSpawnPoint(TEAM_SPEC, "info_player_deathmatch")

-- Everyone's model
local ttt_playermodels = { 
   Model("models/player/phoenix.mdl"),
   Model("models/player/arctic.mdl"),
   Model("models/player/guerilla.mdl"),
   Model("models/player/leet.mdl")
};

function GetRandomPlayerModel()
   return table.Random(ttt_playermodels)
end

-- Kill footsteps on player and client
function GM:PlayerFootstep(ply, pos, foot, sound, volume, rf)
   if ValidEntity(ply) and (ply:Crouching() or ply:KeyDown(IN_WALK)) then
      -- do not play anything, just prevent normal sounds from playing
      return true
   end
end

