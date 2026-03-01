
---- Player spawning/dying

CreateConVar("ttt_server_ragdolls", "1")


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

   local rstate = GetRoundState()
   -- We should update the traitor list, if we are not about to send it
   if rstate <= ROUND_PREP then
      SendTraitorList()
   end

   -- Game has started, tell this guy where the round is at
   if rstate != ROUND_WAIT then
      SendRoundState(rstate, ply)
   end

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
   ply:SetModel(GAMEMODE.playermodel or "models/player/phoenix.mdl")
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
      ply:Give("weapon_ttt_unarmed")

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
      ply:Give("weapon_ttt_unarmed")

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

local function PlayerSpray(ply)
   if not ValidEntity(ply) or ply:Team() != TEAM_TERROR then
      return true -- block
   end
end
hook.Add("PlayerSpray", "TTTPlayerSpray", PlayerSpray)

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

-- Creates client or server ragdoll depending on settings
function MakeRagdoll(ply)
   if not GetConVar("ttt_server_ragdolls"):GetBool() then
      ply:CreateRagdoll()
      return nil -- signifies we should spectate GetRagdollEntity
   else
      local rag = ents.Create("prop_ragdoll")
      if not ValidEntity(rag) then return nil end

      rag:SetPos(ply:GetPos())
      rag:SetModel(ply:GetModel())
      rag:SetAngles(ply:GetAngles())

      rag:Spawn()
      rag:Activate()

      -- nonsolid to players, but can be picked up and shot
      rag:SetCollisionGroup(COLLISION_GROUP_WEAPON)

      -- flag this ragdoll as being a player's
      rag.player_ragdoll = true
      -- will add more data when body discovery is in


      -- position the bones
      local num = rag:GetPhysicsObjectCount()-1
      local v = ply:GetVelocity() / (num / 2)
      for i=0, num do
         local bone = rag:GetPhysicsObjectNum(i)
         if ValidEntity(bone) then
            local bp, ba = ply:GetBonePosition(rag:TranslatePhysBoneToBone(i))
            bone:SetPos(bp)
            bone:SetAngle(ba)
            -- not sure if this will work:
            bone:SetVelocity(v)

            -- increase their weight
--            bone:SetMass( 40 )
         end
      end

      return rag -- we'll be speccing this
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
   local rag = MakeRagdoll(ply)
   ply.server_ragdoll = rag -- nil if clientside
   
   CreateDeathEffect(ply, false)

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

   local rag_ent = victim.server_ragdoll or victim:GetRagdollEntity()
   victim:SpectateEntity(rag_ent)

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
      local wep = util.WeaponFromDamage(dmginfo)
      local cls = wep:GetClass()
      local s = 3

      if cls == "weapon_zm_mac10" or cls == "weapon_zm_shotgun" then
         -- these weapons have large spreads with high bullet counts and
         -- therefore random headshots, which should not do as much damage
         s = 3
      elseif cls == "weapon_zm_rifle" or cls == "weapon_zm_revolver" then
         -- these weapons have instakill headshots
         s = 4 
      end

      dmginfo:ScaleDamage(s)
   end
   
   if (hitgroup == HITGROUP_LEFTARM or
       hitgroup == HITGROUP_RIGHTARM or 
       hitgroup == HITGROUP_LEFTLEG or
       hitgroup == HITGROUP_LEFTLEG or
       hitgroup == HITGROUP_GEAR ) then
      
      dmginfo:ScaleDamage(0.5)
   end

--   Msg("Hitgroup: " .. hitgroup .. ", d: " .. dmginfo:GetDamage() .. "\n")
end

-- The GetFallDamage hook does not get called until around 600 speed, which is a
-- rather high drop already. Hence we do our own fall damage handling in
-- OnPlayerHitGround.
function GM:GetFallDamage(ply, speed)
   return 1
end

function GM:OnPlayerHitGround(ply, in_water, on_floater, speed)
   if in_water or speed < 425 or not ValidEntity(ply) then return end

   -- Everything over a threshold hurts you, rising exponentially with speed
   local damage = math.pow(0.05 * (speed - 425), 1.75)

   -- I don't know exactly when on_floater is true, but it's probably when
   -- landing on something that is in water.
   if on_floater then damage = damage / 2 end

   if math.floor(damage) > 0 then
      local dmg = DamageInfo()
      dmg:SetDamageType(DMG_FALL)
      dmg:SetAttacker(GetWorldEntity())
      dmg:SetInflictor(GetWorldEntity())
      dmg:SetDamageForce(Vector(0,0,1))
      dmg:SetDamage(damage)

      if ply.was_pushed and ValidEntity(ply.was_pushed.att) then
         -- was pushed recently
         if ply.was_pushed.t and ply.was_pushed.t > CurTime() - 5 then
            dmg:SetAttacker(ply.was_pushed.att)
         end
      end

--      print("Dealing fall damage:", damage, "for speed", speed)
      ply:TakeDamageInfo(dmg)

   end
end

-- No damage during prep, etc
local function TakeDamage(ent, infl, att, amount, dmginfo)
   if not ValidEntity(ent) then return end

   if GetRoundState() == ROUND_PREP then
      -- if player vs player damage, or if damage versus a prop, then zero
      if (ent:IsExplosive() or (ent:IsPlayer() and ValidEntity(att) and att:IsPlayer())) then
         dmginfo:ScaleDamage(0)
         dmginfo:SetDamage(0)
      end
   elseif ent:IsPlayer() then
      -- scale phys damage
      if dmginfo:GetDamageType() == DMG_CRUSH then
         dmginfo:ScaleDamage(0.25)
         if ValidEntity(infl) and ValidEntity(infl:GetOwner()) and infl:GetOwner():IsPlayer() then
            dmginfo:ScaleDamage(0)
            dmginfo:SetDamage(0)
         end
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
