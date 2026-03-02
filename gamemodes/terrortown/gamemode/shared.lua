

GM.Name = "Trouble in Terrorist Town"
GM.Author = "Bad King Urgrain"
GM.Email = "thegreenbunny@gmail.com"
GM.Website = "ttt.badking.net"
GM.Version = "130410 alpha"

-- This is for Fretta but won't interfere with anything. Many of them will
-- probably go unused due to overrides but I'm lazy.
GM.Help = "Traitors must try to kill all Innocent Terrorists before their treachery is found out!"
GM.TeamBased = false
GM.AllowAutoTeam = false
GM.AllowSpectating = true
GM.SelectClass = false
GM.NoPlayerDamage = false
GM.NoPlayerSelfDamage = false
GM.NoPlayerTeamDamage = true
GM.NoPlayerPlayerDamage = false
GM.NoNonPlayerPlayerDamage = false
GM.TakeFragOnSuicide = true
GM.SelectColor = false
GM.NoAutomaticSpawning = true -- doing our own spawning, thanks

-- Round status consts
ROUND_WAIT   = 1
ROUND_PREP   = 2
ROUND_ACTIVE = 3
ROUND_POST   = 4

-- Player roles
ROLE_INNOCENT  = 0
ROLE_TRAITOR   = 1
ROLE_DETECTIVE = 2
ROLE_NONE = ROLE_INNOCENT

-- Game event log defs
EVENT_KILL = 1
EVENT_SPAWN = 2
EVENT_GAME = 3
EVENT_FINISH = 4
EVENT_SELECTED = 5
EVENT_BODYFOUND = 6
EVENT_C4PLANT = 7
EVENT_C4EXPLODE = 8

WIN_NONE = 1
WIN_TRAITOR = 2
WIN_INNOCENT = 3
WIN_TIMELIMIT = 4

-- Not actually ammo identifiers anymore, but still weapon identifiers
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
AMMO_M249 = 55
AMMO_M16 = 56
AMMO_DISCOMB = 57
AMMO_POLTER = 58
AMMO_TELEPORT = 59
AMMO_RADIO = 60
AMMO_DEFUSER = 61
AMMO_WTESTER = 62
AMMO_BEACON = 63
AMMO_HEALTHSTATION = 64
AMMO_MOLOTOV = 65
AMMO_SMOKE = 66

-- Keep weapon ids within 1 byte range please, future me.

-- Kill types discerned by last words
KILL_NORMAL = 0
KILL_SUICIDE = 1
KILL_FALL = 2
KILL_BURN = 3

-- Entity types a crowbar might open
OPEN_NO = 0
OPEN_DOOR = 1
OPEN_ROT = 2
OPEN_BUT = 3
OPEN_NOTOGGLE = 4 --movelinear

-- Special equipment bitflags
EQUIP_NONE = 0
EQUIP_ARMOR = 1
EQUIP_RADAR = 2
EQUIP_DISGUISE = 4
--EQUIP_FOOTSTEPS = 8
EQUIP_MAX = 8 -- id is valid if EQUIP_NONE < id < EQUIP_MAX


-- Install the Fretta bits and bobs we use, while overriding/removing the rest
-- (ie. most of it)
if SERVER then
   include("fretta_must_die.lua")
elseif CLIENT then
   include("cl_fretta_must_die.lua")
end

-- All servers run this at this point
function DetectiveMode() return GetGlobalBool("ttt_detective", false) end

-- Create teams
TEAM_TERROR = 1
TEAM_SPEC = TEAM_SPECTATOR

function GM:CreateTeams()
   team.SetUp(TEAM_TERROR, "Terrorists", Color(0, 200, 0, 255), false)
   team.SetUp(TEAM_SPEC, "Spectators", Color(200, 200, 0, 255), true)

   -- Not that we use this, but feels good
   team.SetSpawnPoint(TEAM_TERROR, "info_player_deathmatch")
   team.SetSpawnPoint(TEAM_SPEC, "info_player_deathmatch")
end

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
--   if SERVER then
--      GAMEMODE:SendFootStep(ply, pos, foot)
--   end

   if ValidEntity(ply) and (ply:Crouching() or ply:GetMaxSpeed() < 150) then
      -- do not play anything, just prevent normal sounds from playing
      return true
   end
end

local e2w = {
   [AMMO_PISTOL] = "pistol",
   [AMMO_MAC10] = "MAC10",
   [AMMO_SHOTGUN] = "shotgun",
   [AMMO_RIFLE] = "rifle",
   [AMMO_DEAGLE] = "deagle",
   [AMMO_CROWBAR] = "crowbar",
   [AMMO_SIPISTOL] = "silenced pistol",
   [AMMO_C4] = "bomb",
   [AMMO_KNIFE] = "knife",
   [AMMO_M249] = "H.U.G.E",
   [AMMO_DISCOMB] = "discombobulator",
   [AMMO_M16] = "M16",
   [AMMO_FLARE] = "flare gun",
   [AMMO_POLTER] = "Poltergeist",
   [AMMO_TELEPORT] = "teleporter",
   [AMMO_RADIO] = "radio",
   [AMMO_DEFUSER] = "bomb defuser",
   [AMMO_WTESTER] = "DNA sampler",
   [AMMO_BEACON] = "beacon",
   [AMMO_HEALTHSTATION] = "health station",
   [AMMO_SMOKE] = "smoke grenade",
   [AMMO_MOLOTOV] = "incendiary grenade"
};

-- something the client can display
function EnumToWep(ammo)
   return e2w[ammo] or nil
end

-- could just smack these ids on the SWEPs... oh well
local w2e = {
   weapon_zm_pistol    = AMMO_PISTOL,
   weapon_zm_shotgun   = AMMO_SHOTGUN,
   weapon_zm_rifle     = AMMO_RIFLE,
   weapon_zm_revolver  = AMMO_DEAGLE,
   weapon_zm_mac10     = AMMO_MAC10,
   weapon_zm_improvised= AMMO_CROWBAR,
   weapon_ttt_sipistol = AMMO_SIPISTOL,
   weapon_ttt_c4       = AMMO_C4,
   weapon_ttt_knife    = AMMO_KNIFE,
   ttt_knife_proj      = AMMO_KNIFE,
   weapon_ttt_flaregun = AMMO_FLARE,
   weapon_zm_sledge    = AMMO_M249,
   weapon_ttt_confgrenade = AMMO_DISCOMB,
   weapon_ttt_m16      = AMMO_M16,
   weapon_ttt_wtester  = AMMO_WTESTER,
   weapon_ttt_radio    = AMMO_RADIO,
   weapon_ttt_health_station = AMMO_HEALTHSTATION,
   weapon_ttt_beacon   = AMMO_BEACON,
   weapon_ttt_teleport = AMMO_TELEPORT,
   weapon_ttt_defuser  = AMMO_DEFUSER,
   weapon_ttt_phammer  = AMMO_POLTER,
   weapon_ttt_smokegrenade = AMMO_SMOKE,
   weapon_zm_molotov   = AMMO_MOLOTOV
};

-- something cheap to send over the network
function WepToEnum(wep)
   if not ValidEntity(wep) then return -1 end

   local cls = wep:GetClass()
   local e = w2e[cls]
   if e then
      return e
   else
      return -1
   end
end
