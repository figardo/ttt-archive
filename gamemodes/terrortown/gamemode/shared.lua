

GM.Name = "Trouble in Terrorist Town"
GM.Author = "theGreenBunny"
GM.Email = "thegreenbunny@gmail.com"
GM.Website = "zombiemaster.org"
GM.Version = "111009"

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
EVENT_BODYFOUND = 6

WIN_NONE = 1
WIN_TRAITOR = 2
WIN_INNOCENT = 3
WIN_TIMELIMIT = 4

-- Not actually ammo identifiers anymore, but still gun identifiers
AMMO_DEAGLE = 2
AMMO_PISTOL = 3
AMMO_MAC10 = 4
AMMO_RIFLE = 5
AMMO_SHOTGUN = 7
-- Following are custom, intentionally out of ammo enum range
AMMO_CROWBAR = 50
AMMO_SIPISTOL = 51
AMMO_C4 = 52
AMMO_FLARE = 53
AMMO_KNIFE = 54

-- Keep gun ids within 1 byte range please, future me.

-- Traitor menu equipment
EQUIP_NONE = 0
EQUIP_ARMOR = 1
EQUIP_MAX = 2 -- id is valid if EQUIP_NONE < id < EQUIP_MAX

-- Detective mode toggle, replicated as the server enforces it
local ttt_detective = CreateConVar("ttt_detective_mode", "0", FCVAR_ARCHIVE + FCVAR_REPLICATED + FCVAR_NOTIFY)

function DetectiveMode() return ttt_detective:GetBool() end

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

-- something the client can display
function EnumToWep(ammo)
   if ammo == AMMO_PISTOL then
      return "pistol"
   elseif ammo == AMMO_MAC10 then
      return "MAC10"
   elseif ammo == AMMO_SHOTGUN then
      return "shotgun"
   elseif ammo == AMMO_RIFLE then
      return "rifle"
   elseif ammo == AMMO_DEAGLE then
      return "deagle"
   elseif ammo == AMMO_CROWBAR then
      return "crowbar"
   elseif ammo == AMMO_SIPISTOL then
      return "silenced pistol"
   elseif ammo == AMMO_C4 then
      return "bomb"
   elseif ammo == AMMO_KNIFE then
      return "knife"
   elseif ammo == AMMO_FLARE then
      return "flare gun"
   else
      return nil
   end
end

-- something cheap to send over the network
function WepToEnum(wep)
   if not ValidEntity(wep) then return -1 end

   local cls = wep:GetClass()
   if cls == "weapon_zm_pistol" then
      return AMMO_PISTOL
   elseif cls == "weapon_zm_shotgun" then
      return AMMO_SHOTGUN
   elseif cls == "weapon_zm_rifle" then 
      return AMMO_RIFLE
   elseif cls == "weapon_zm_revolver" then
      return AMMO_DEAGLE
   elseif cls == "weapon_zm_mac10" then
      return AMMO_MAC10
   elseif cls == "weapon_zm_improvised" then
      return AMMO_CROWBAR
   elseif cls == "weapon_ttt_sipistol" then
      return AMMO_SIPISTOL
   elseif cls == "weapon_ttt_c4" then
      return AMMO_C4
   elseif cls == "weapon_ttt_knife" or "ttt_knife_proj" then
      return AMMO_KNIFE
   elseif cls == "weapon_ttt_flaregun" then
      return AMMO_FLARE
   else
      return -1
   end
end


