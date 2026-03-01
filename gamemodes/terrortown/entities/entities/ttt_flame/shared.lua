-- fire handler that does owned damage

if SERVER then AddCSLuaFile("shared.lua") end

ENT.Type = "anim"
--ENT.Model = Model("models/Gibs/metal_gib4.mdl")
ENT.Model = Model("models/weapons/w_eq_flashbang_thrown.mdl")

AccessorFunc(ENT, "dmgparent", "DamageParent")

ENT.firechild = nil
ENT.fireparams = {size=125, growth=1}

ENT.dietime = 0
ENT.next_hurt = 0
ENT.hurt_interval = 1

function ENT:Initialize()
   self.Entity:SetModel(self.Model)
   --self.Entity:SetNoDraw(true)

   self.Entity:PhysicsInit(SOLID_VPHYSICS)
   self.Entity:SetMoveType(MOVETYPE_VPHYSICS)
   self.Entity:SetSolid(SOLID_VPHYSICS)
   self.Entity:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
   self.Entity:SetHealth(99999)

   self.next_hurt = CurTime() + self.hurt_interval + math.Rand(0, 3)

   if self.dietime == 0 then self.dietime = CurTime() + 20 end
end

function SpawnFire(pos, size, attack, fuel, owner, parent)
   local fire = ents.Create("env_fire")
   if not ValidEntity(fire) then return end

   fire:SetParent(parent)
   fire:SetOwner(owner)
   fire:SetPos(pos)
   --no glow + delete when out + start on + last forever
   fire:SetKeyValue("spawnflags", tostring(128 + 32 + 4 + 2 + 1))
   fire:SetKeyValue("firesize", size)
   fire:SetKeyValue("fireattack", attack)
   fire:SetKeyValue("health", fuel)
   fire:SetKeyValue("damagescale", "-10") -- only neg. value prevents dmg
   
   fire:Spawn()
   fire:Activate()

   return fire
end



-- greatly simplified version of SDK's game_shard/gamerules.cpp:RadiusDamage
-- does no block checking, radius should be very small
function RadiusDamage(dmginfo, pos, radius, inflictor)
   local victims = ents.FindInSphere(pos, radius)

   local tr = nil
   for k, vic in pairs(victims) do
      if ValidEntity(vic) and inflictor:Visible(vic) then
         if vic:IsPlayer() and vic:Alive() and vic:Team() == TEAM_TERROR then
            vic:TakeDamageInfo(dmginfo)
--         elseif not vic:IsOnFire() and vic:Health() > 0 and vic:Team() != TEAM_TERROR not (vic:GetClass() == "ttt_flame" or vic:GetClass() == "env_fire" or vic:GetClass() == "_firesmoke") then
--            vic:Ignite(10, 0)
         end
      end
   end
end

function ENT:OnRemove()
   if ValidEntity(self.firechild) then
      self.firechild:Remove()
   end
end

function ENT:OnTakeDamage()
end

function ENT:Think()

   if CLIENT then return end

   if self.dietime < CurTime() then
      self:Remove()
      return
   end

   if ValidEntity(self.firechild) then
      if self.next_hurt < CurTime() then
         -- deal damage

         local dmg = DamageInfo()
         dmg:SetDamageType(DMG_BURN)
         dmg:SetDamage(math.random(4,6))
         dmg:SetAttacker(self:GetDamageParent())
         dmg:SetInflictor(self.firechild)
         
         RadiusDamage(dmg, self:GetPos(), 128, self)

         self.next_hurt = CurTime() + self.hurt_interval
      end
      return
   elseif self.Entity:GetVelocity() == Vector(0,0,0) then
      self.firechild = SpawnFire(self:GetPos(), self.fireparams.size, self.fireparams.growth, 999, self:GetDamageParent(), self)
   end

end