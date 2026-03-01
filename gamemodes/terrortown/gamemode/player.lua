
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
--   if not timer.IsTimer("specfixer") then
--      timer.Create("specfixer", 3, 0, FixSpectators)
--   end

end

-- Override this to avoid the base gamemode messing with our spectators
function GM:PlayerSpawn(ply)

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

   ply:UnSpectate()

   -- ye olde hooks
   self:PlayerLoadout(ply)
   self:PlayerSetModel(ply)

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
   if not ValidEntity(ply) then return false end

   -- always allow turning off
   return (on == false) or (ply:Team() == TEAM_TERROR)
end
hook.Add("PlayerSwitchFlashlight", "TTTFlashlight", CanFlashlight)

local function CanUse(ply, ent)
   return ply:Team() == TEAM_TERROR
end
hook.Add("PlayerUse", "TTTPlayerUse", CanUse)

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

   victim:Flashlight(false)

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

local function ShowHelp(ply)
   if ValidEntity(ply) then
      ply:ConCommand("ttt_helpscreen")
   end
end
hook.Add("ShowHelp", "TTTHelp", ShowHelp)
