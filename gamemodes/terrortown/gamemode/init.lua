

AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
AddCSLuaFile("cl_hud.lua")
AddCSLuaFile("cl_msgstack.lua")
AddCSLuaFile("cl_hudpickup.lua")
AddCSLuaFile("cl_keys.lua")
AddCSLuaFile("cl_wepswitch.lua")
AddCSLuaFile("cl_awards.lua")
AddCSLuaFile("cl_scoring.lua")
AddCSLuaFile("cl_popups.lua")

include("shared.lua")
include("traitor_state.lua")
include("weaponry.lua")
include("gamemsg.lua")
include("ent_replace.lua")
include("scoring.lua")


CreateConVar("ttt_roundtime_minutes", "30", FCVAR_ARCHIVE + FCVAR_NOTIFY)
CreateConVar("ttt_preptime_seconds", "30", FCVAR_ARCHIVE + FCVAR_NOTIFY)
CreateConVar("ttt_posttime_seconds", "30", FCVAR_ARCHIVE + FCVAR_NOTIFY)
--CreateConVar("ttt_latejoin_seconds", "0", FCVAR_ARCHIVE + FCVAR_NOTIFY)
CreateConVar("ttt_traitor_pct", "0.3", FCVAR_ARCHIVE)
local ttt_minply = CreateConVar("ttt_minimum_players", "2", FCVAR_ARCHIVE + FCVAR_NOTIFY)

CreateConVar("ttt_announce_deaths", "1", FCVAR_ARCHIVE + FCVAR_NOTIFY)

CreateConVar("ttt_ammo_removed_pct", "0.0", FCVAR_ARCHIVE)
CreateConVar("ttt_weapon_removed_pct", "0.0", FCVAR_ARCHIVE)

-- debuggery
local ttt_dbgwin = CreateConVar("ttt_debug_preventwin", "0")
local ttt_dbgdumpwin = CreateConVar("ttt_debug_show_win_checks", "0")


---- Round mechanics
function GameInit()
--   GAMEMODE.traitors = nil
   GAMEMODE.round_start = -1
   GAMEMODE.round_end = -1

   math.randomseed(os.time())

--   SetRoundState(ROUND_WAIT)
   WaitForPlayers()

   timer.Create("specfixer", 3, 0, FixSpectators)

   GameMsg("GAME HAS LOADED, WAITING FOR PLAYERS...")
end
hook.Add("Initialize", "TTTInit", GameInit)

-- Round state is encapsulated by set/get so that it can easily be changed to
-- eg. a networked var if this proves more convenient
function SetRoundState(state)
   GAMEMODE.round_state = state
   
   SCORE:RoundStateChange(state)

   umsg.Start("round_state")
   umsg.Char(state)
   umsg.End()
end

function GetRoundState()
   return GAMEMODE.round_state
end

function EnoughPlayers()
   return #player.GetAll() >= ttt_minply:GetInt()
end

-- Used to be in Think/Tick, now in a timer
function WaitingForPlayersChecker()
   if GetRoundState() == ROUND_WAIT then
      if EnoughPlayers() then
         timer.Create("wait2prep", 1, 1, PrepareRound)

         timer.Stop("waitingforply")
      end
   end
end

-- Start waiting for players
function WaitForPlayers()
   SetRoundState(ROUND_WAIT)

   if not timer.Start("waitingforply") then
      timer.Create("waitingforply", 2, 0, WaitingForPlayersChecker)
   end
end

-- When a player initially spawns after mapload, everything is a bit strange;
-- just making him spectator for some reason does not work right. Therefore,
-- we regularly check for these broken spectators while we wait for players
-- and immediately fix them.
function FixSpectators()
   for k, ply in pairs(player.GetAll()) do
      if ply:Team() == TEAM_SPEC and ply.spec_ragdoll != true and ply:GetMoveType() < MOVETYPE_NOCLIP then
         ply:Spectate(OBS_MODE_ROAMING)
      end
   end
end

-- Used to be in think, now a timer
function WinChecker()
   if GetRoundState() == ROUND_ACTIVE then
      if CurTime() > GAMEMODE.round_end then
         EndRound(WIN_TIMELIMIT)
      else
         local win = CheckForWin()
         if win != WIN_NONE then
            Msg("Checked for win at " .. CurTime() .. " and there is a winner ("..win..")\n")
            EndRound(win)
            return
         end

         if ttt_dbgdumpwin:GetBool() then
            Msg("Checked for win at " .. CurTime() .. ", no winner ("..win..")\n")
         end
      end
   end
end

function StartWinChecks()
   if not timer.Start("winchecker") then
      timer.Create("winchecker", 1, 0, WinChecker)
   end
end

function StopWinChecks()
   timer.Stop("winchecker")
end

function Tick()
   -- all moved into timers
end
-- Hook into Tick instead
--hook.Add("Tick", "TTTTick", Tick)

local function CleanUp()
   game.CleanUpMap()
   ReplaceEntities()
end

function PrepareRound()
   -- Check playercount
   if not EnoughPlayers() then
      GameMsg("NOT ENOUGH PLAYERS TO START A NEW ROUND...")
--      SetRoundState(ROUND_WAIT)
      WaitForPlayers()
      return
   end

   -- Cleanup
   GameMsg("CLEANING UP THE MAP... TIME TO GET THIS SHOW ON THE ROAD!")
   SetAmmoRemovalChance(GetConVar("ttt_ammo_removed_pct"):GetFloat())
   SetWeaponRemovalChance(GetConVar("ttt_weapon_removed_pct"):GetFloat())
   CleanUp()

   SCORE:Reset()

   -- Spawn in players
   SpawnWillingPlayers()

   -- Schedule round start
   local ptime = GetConVar("ttt_preptime_seconds"):GetInt()
   timer.Create("prep2begin", ptime, 1, BeginRound)

   GameMsg("A NEW ROUND BEGINS IN " .. ptime .. " SECONDS. PREPARE YOURSELF.")
   SetRoundState(ROUND_PREP)
end

function SetRoundEnd(endtime)
   GAMEMODE.round_end = endtime

   umsg.Start("round_end")
   umsg.Long(endtime)
   umsg.End()
end

function TellTraitorsAboutTraitors()
   local traitornicks = {}
   for k,v in pairs(player.GetAll()) do
      if v.is_traitor then
         table.insert(traitornicks, v:Nick())
      end
   end

   -- This is ugly as hell, but it's kinda nice to filter out the names of the
   -- traitors themselves in the messages to them
   for k,v in pairs(player.GetAll()) do
      if v.is_traitor then
         if #traitornicks < 2 then
            TraitorMsg(v, "TRAITOR, YOU STAND ALONE.")
            return
         else
            local names = ""
            for i,name in pairs(traitornicks) do
               if name != v:Nick() then
                  names = names .. name .. ", "
               end
            end
            names = string.sub(names, 1, -3)
            TraitorMsg(v, "TRAITOR, THESE ARE YOUR ALLIES: " .. names)
         end
      end
   end
end

function SpawnWillingPlayers(dead_only)
   for k, ply in pairs(player.GetAll()) do
      -- this would be simpler if lua had a continue statement
      -- do not respawn forced speccers, or if dead only and he's alive
      if not ((ply:Team() == TEAM_SPEC and ply.force_spectate) or
              (dead_only and ply:Alive())) then
         
         if ply:Team() == TEAM_SPEC then
            ply:UnSpectate()
         end
         
         ply:StripWeapons()
         ply:RemoveAllAmmo()
         ply:SetTeam(TEAM_TERROR)
         ply:Spawn()
      end
   end
end

local function StopRoundTimers()
   -- remove all timers
   timer.Stop("wait2prep")
   timer.Stop("prep2begin")
   timer.Stop("end2begin")
   timer.Stop("winchecker")
end

function BeginRound()
   -- Make sure we have the players to do a round, people can leave during prep
   if not EnoughPlayers() then
      GameMsg("NOT ENOUGH PLAYERS TO START A NEW ROUND...")
      StopRoundTimers()
--      SetRoundState(ROUND_WAIT)
      WaitForPlayers()
      return
   end

   -- Init round values
   GAMEMODE.round_start = CurTime()
   SetRoundEnd(CurTime() + (GetConVar("ttt_roundtime_minutes"):GetInt() * 60))

   -- Respawn dumb people who died during prep
   SpawnWillingPlayers(true)

   -- Select traitors
   SelectTraitors()
   GameMsg("THE TRAITORS HAVE BEEN SELECTED.")
   SendTraitorState()
   SendTraitorList()

   SCORE:HandleTraitorSelection() -- log traitors

   timer.Simple(1, TellTraitorsAboutTraitors)

   -- Give the status messages ample time to arrive
   timer.Simple(2, ShowRoundStartPopup)

   -- Start the win condition check timer
   StartWinChecks()

   -- Sound start alarm
   SetRoundState(ROUND_ACTIVE)
   GameMsg("THE ROUND HAS BEGUN!")
end

function EndRound(type)
   Msg("Round is ending.\n")

   if type == WIN_TIMELIMIT then
      GameMsg("TIME HAS RUN OUT. THE TRAITORS LOSE.")
   elseif type == WIN_TRAITOR then
      GameMsg("THE TRAITORS HAVE WON!")
   elseif type == WIN_INNOCENT then
      GameMsg("THE TRAITORS HAVE BEEN DEFEATED!")
   else
      GameMsg("SOMETHING HAPPENED! THE ROUND IS OVER!")
   end

   -- Stop checking for wins
   StopWinChecks()

   -- register an end of round event
   SCORE:RoundComplete(type)

   -- update player scores
   SCORE:ApplyEventLogScores()

   local ptime = GetConVar("ttt_posttime_seconds"):GetInt()
   GameMsg("WELL THAT WAS SOMETHING, LET'S HAVE A BREATHER FOR " .. ptime .. " SECONDS AND SHOOT EVERYONE.")
   timer.Create("end2prep", ptime, 1, PrepareRound)

   -- send the clients the round log, players will be shown the report
   SCORE:StreamToClients()

   SetRoundState(ROUND_POST)
end

-- The most basic win check is whether both sides have one dude alive
function CheckForWin()
   if ttt_dbgwin:GetBool() then return WIN_NONE end

   local traitor_alive = false
   local innocent_alive = false
   for k,v in pairs(player.GetAll()) do
      if v:Alive() and v:Team() == TEAM_TERROR then
         if v.is_traitor then
            traitor_alive = true
         else
            innocent_alive = true
         end
      end

      if traitor_alive and innocent_alive then
         return WIN_NONE --early out
      end
   end

   if traitor_alive and not innocent_alive then
      return WIN_TRAITOR
   elseif not traitor_alive and innocent_alive then
      return WIN_INNOCENT
   elseif not innocent_alive then
      -- ultimately if no one is alive, traitors win
      return WIN_TRAITOR
   end
   
   return WIN_NONE
end

function SelectTraitors()
   -- build a table of all players who can be traitor
   local choices = {}
   local prev_traitors = {}
   for k,v in pairs(player.GetAll()) do
      if v.is_traitor then
         table.insert(prev_traitors, v)
      end

      v.is_traitor = false

      if not (v:Team() == TEAM_SPECTATE and v.force_spectate) then
         table.insert(choices, v)
      end
   end

   -- count the number of available players
   local ply_count = table.Count(choices)
   -- get number of traitors: pct of players rounded down
   local traitor_count = math.floor(ply_count * GetConVar("ttt_traitor_pct"):GetFloat())
   -- make sure there is at least 1 traitor
   traitor_count = math.Clamp(traitor_count, 1, ply_count)

   local ts = 0
   while ts < traitor_count do
      -- select random index in choices table
      local pick = math.random(1, ply_count - ts)

      -- make this guy traitor if he was not a traitor last time, or if he makes
      -- a roll
      choices[pick].is_traitor = (not table.HasValue(prev_traitors, pick) or
                                  math.random(1, 3) != 3)

      -- if he was picked, remove from table and count
      if choices[pick].is_traitor then
         table.remove(choices, pick)
         ts = ts + 1
      end
   end
end

function ForceRoundRestart(ply, command, args)
   -- ply is nil on dedicated server console
   if ply == nil or ply:IsAdmin() or ply:IsSuperAdmin() or server_settings.Bool("sv_cheats", 0) then
      GameMsg("THE ROUND HAS BEEN FORCED TO RESTART BY WAY OF THE CONSOLE.")

      StopRoundTimers()

      -- do prep
      PrepareRound()
   else
      ply:PrintMessage(HUD_PRINTCONSOLE, "You must be a GMod Admin or SuperAdmin on the server to use this command, or sv_cheats must be enabled.")
   end
end
concommand.Add("ttt_roundrestart", ForceRoundRestart)

---- Player spawning/dying

-- The team the player spawns on depends on the round state
local function SelectTeam()
   local r = GetRoundState()
   if r == ROUND_WAITING or r == ROUND_POST then
      return TEAM_SPEC
   elseif r == ROUND_ACTIVE then
      -- There is a server-set grace period for joining late during a round
--      local grace = GAMEMODE.round_start + GetConVar("ttt_latejoin_seconds"):GetInt()
      -- disable latejoin for now, it needs more work and is exploitable until
      -- it works properly
      local grace = 0
      if CurTime() < grace then
         return TEAM_TERROR
      else
         return TEAM_SPEC
      end
   elseif r == ROUND_PREP then
      return TEAM_TERROR
   else
      return TEAM_SPEC
   end
end

-- First spawn on the server
function GM:PlayerInitialSpawn( ply )

   ply:SetTeam(SelectTeam())

   -- Change some gmod defaults
   ply:SetCanZoom(false)
   ply:SetJumpPower(160)
   ply:SetWalkSpeed(220)
   ply:SetRunSpeed(220)

   -- Always spawn innocent initially, traitor will be selected later
   ply.is_traitor = false
   
   ply.spec_ragdoll = false
   ply.force_spectate = false

   -- We should update the traitor list, if we are not about to send it
   if GetRoundState() <= ROUND_PREP then
      SendTraitorList()
   end

   -- Make sure someone is around to fix us if we're a broken spec
   if not timer.IsTimer("specfixer") then
      timer.Create("specfixer", 3, 0, FixSpectators)
   end

end

local function PlayerSpawn(ply)

   if ply:Team() == TEAM_SPEC then
      ply:StripAmmo()
      ply:StripWeapons()
      ply:Spectate(OBS_MODE_ROAMING)
      return
   end

   -- latejoiner, send him some info
--   if GetRoundState() == ROUND_ACTIVE then
      -- TODO: send update with round info
--   end

--   ply:UnSpectate() -- happens in gmod's playerspawn
--   ply:SetMoveType(MOVETYPE_WALK)

   SCORE:HandleSpawn(ply)
   
end
hook.Add("PlayerSpawn", "TTTPlayerSpawn", PlayerSpawn)

function GM:PlayerSetModel(ply)
   ply:SetModel(ttt_playermodel)
end

local function LateLoadout(id)
   local ply = player.GetByID(id)
   if not ValidEntity(ply) then 
      timer.Destroy("lateloadout" .. id)
      return 
   end

   local num = table.Count(ply:GetWeapons())
   if num == 0 and ply:Team() != TEAM_SPEC then
--      Msg(ply:Nick() .. " does not have guns. Trying to load out again.\n")
      ply:Give("weapon_zm_improvised")
      ply:Give("weapon_zm_carry")

      num = table.Count(ply:GetWeapons())
      if num > 0 then
         timer.Destroy("lateloadout" .. id)
--      else
--         Msg("Failed again, will retry\n")
      end
   end      
end

function GM:PlayerLoadout( ply )
   if ply:Team() != TEAM_SPEC then
      ply:Give("weapon_zm_improvised")
      ply:Give("weapon_zm_carry")
      local num = table.Count(ply:GetWeapons())
      if num == 0 then
         Msg("Could not spawn weapons for " .. ply:Nick() .. ", will retry.\n")
         timer.Create("lateloadout" .. ply:EntIndex(), 1, 0, LateLoadout, ply:EntIndex())
      end
   end
end
-- Don't bother to hook or we'll get a stunstick and shit, just override
--hook.Add("PlayerLoadout", "TTTPlayerLoadout", PlayerLoadout)

-- Only active players can use kill cmd
local function CanSuicide(ply)
   return ply:Team() == TEAM_TERROR
end
hook.Add("CanPlayerSuicide", "TTTCanSuicide", CanSuicide)

local function CanFlashlight(ply, on)
   if ply:Team() == TEAM_TERROR then
      return on
   else
      return not on
   end
end

local function PlayerDisconnect(ply)
   -- Keep traitor entindices in sync on traitor clients
   SendTraitorList()
end
hook.Add("PlayerDisconnected", "TTTPlayerDisconnect", PlayerDisconnect)

---- Death affairs

local function PaintDown(start, effname, ignore)
   local btrace = {start=start, endpos=(start + (Vector(0,0,-1) * 256)), filter=ignore}
   
   local btr = util.TraceLine(btrace)
   util.Decal(effname, btr.HitPos+btr.HitNormal, btr.HitPos-btr.HitNormal)
end

local function CreateDeathEffect(ent, marked)
   local pos = ent:GetPos() + Vector(0, 0, 20)

   local jit = 35.0

   for i=1, 3 do
      local jitter = Vector(math.Rand(-jit, jit), math.Rand(-jit, jit), 0)
      PaintDown(pos + jitter, "Blood", ent)
   end

   if marked then
      PaintDown(pos, "Cross", ent)
   end
end

function GM:DoPlayerDeath(ply, attacker, dmginfo)
   if ply:Team() == TEAM_SPEC then
      return
   end

   -- Drop all weapons
   for k, v in pairs(ply:GetWeapons()) do
      DropNotifiedWeapon(ply, v) -- with ammo in them
   end

   -- Create ragdoll and hook up marking effects
   ply:CreateRagdoll()

   CreateDeathEffect(ply, true)

   -- Score only when there is a round active.
   if GetRoundState() == ROUND_ACTIVE then
      SCORE:HandleKill(ply, attacker, dmginfo)
      ply:AddDeaths(1)
   end
end

function GM:PlayerDeath( victim, infl, attacker)
   -- tell no one
   self:PlayerSilentDeath(victim)

   victim:SetTeam(TEAM_SPEC)

   victim.spec_ragdoll = true
   victim.spec_ragdoll_start = CurTime()
--   victim:Spectate(OBS_MODE_NOCLIP)
   victim:Spectate(OBS_MODE_CHASE)
   victim:SpectateEntity(victim:GetRagdollEntity())

   -- Generic message
   if GetConVar("ttt_announce_deaths"):GetBool() then
      if victim.is_traitor then
         GameMsg("A TRAITOR HAS DIED!")
      else
         GameMsg("AN INNOCENT TERRORIST HAS DIED!")
      end
   end
end

function GM:PlayerDeathThink(ply)
   if ply.spec_ragdoll == true then
      if ply:KeyPressed(IN_ATTACK) or CurTime() > ply.spec_ragdoll_start + 5 then
         ply.spec_ragdoll = false
         ply:Spectate(OBS_MODE_ROAMING)
      end
   elseif ply:GetMoveType() < MOVETYPE_NOCLIP then
      ply:Spectate(OBS_MODE_ROAMING)
   end
end

function GM:ScalePlayerDamage(ply, hitgroup, dmginfo)
   if hitgroup == HITGROUP_HEAD then
      -- communicate headshot in roundabout way
      ply.was_headshot = true
   else
      ply.was_headshot = false
   end

   -- For unknown reasons, damage is doubled after we see it. Compensate for
   -- that here.
   dmginfo:SetDamage(dmginfo:GetBaseDamage() / 2)

   -- actual damage scaling
   if hitgroup == HITGROUP_HEAD then
      dmginfo:ScaleDamage(4)
   end
   
   if (hitgroup == HITGROUP_LEFTARM or
       hitgroup == HITGROUP_RIGHTARM or 
       hitgroup == HITGROUP_LEFTLEG or
       hitgroup == HITGROUP_LEFTLEG or
       hitgroup == HITGROUP_GEAR ) then
      
      dmginfo:ScaleDamage(0.2)
   end

--   Msg("Hitgroup: " .. hitgroup .. ", d: " .. dmginfo:GetDamage() .. " bd: " .. dmginfo:GetBaseDamage() .. "\n")
end

function GM:GetFallDamage(ply, speed)
   return 100
end

-- No damage during prep, etc
local function TakeDamage(ent, infl, att, amount, dmginfo)
   if not ValidEntity(ent) then return end

   if GetRoundState() == ROUND_PREP then
      if ent:IsPlayer() or (ent:Health() > 0 and ent:GetKeyValues()["ExplodeDamage"] > 0) then
         dmginfo:ScaleDamage(0)
         dmginfo:SetDamage(0)
      end
   elseif ent:IsPlayer() then
      if dmginfo:GetDamageType() == DMG_CRUSH then
         dmginfo:ScaleDamage(0.25)
      end
   end

--   Msg("TD: " .. tostring(dmginfo:GetDamage()) .. "\n")
end
hook.Add("EntityTakeDamage", "TTTDamage", TakeDamage)

