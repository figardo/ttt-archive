-- burning nade projectile

if SERVER then
   AddCSLuaFile("shared.lua")
end

ENT.Type = "anim"
ENT.Model = Model("models/weapons/w_eq_flashbang_thrown.mdl")

ENT.spawn_time = 0
ENT.explode_time = 0

AccessorFunc( ENT, "thrower", "Thrower")
AccessorFunc( ENT, "radius", "Radius", FORCE_NUMBER )
AccessorFunc( ENT, "dmg", "Dmg", FORCE_NUMBER )

function ENT:Initialize()
   self.Entity:SetModel(self.Model)
   
   self.Entity:PhysicsInit(SOLID_VPHYSICS)
   self.Entity:SetMoveType(MOVETYPE_VPHYSICS)
   self.Entity:SetSolid(SOLID_BBOX)
   self.Entity:SetCollisionGroup(COLLISION_GROUP_PROJECTILE)

--   self.Entity:SetMoveType(MOVETYPE_FLYGRAVITY)
--   if SERVER then 
--      self.Entity:SetMoveCollide(MOVECOLLIDE_FLY_BOUNCE)
   --   end

   if not self:GetRadius() then self:SetRadius(128) end
   if not self:GetDmg() then self:SetDmg(25) end

   self.spawn_time = CurTime()

end

function ENT:SetDetonateTimer(length)
   self.explode_time = CurTime() + length
end

function ENT:SetDetonateExact(t)
   self.explode_time = t
end

function ENT:StartFires(tr)
   local pos = self:GetPos()

   for i=1, 7 do
--      local ang = Angle(math.Rand(60, 120), math.Rand(0, 360), 0)
      local ang = Angle(math.Rand(0, 360), math.Rand(0, 360), math.Rand(0, 360))

      local vstart = pos + tr.HitNormal * 64

      local flame = ents.Create("ttt_flame")
--      flame:SetPos(vstart)
      flame:SetPos(pos)
      flame:SetDamageParent(self:GetThrower())
      flame:SetOwner(self:GetThrower())
      flame.dietime = CurTime() + 20

      flame:Spawn()
      flame:PhysWake()

      local phys = flame:GetPhysicsObject()
      if ValidEntity(phys) then
         phys:SetMass(1)
         phys:ApplyForceCenter(ang:Forward() * 200)
         phys:AddAngleVelocity(ang)
      end

   end
   
end

function ENT:Explode(tr)
   if SERVER then
      self.Entity:SetNoDraw(true)
      self.Entity:SetSolid(SOLID_NONE)

      -- pull out of the surface
      if tr.Fraction != 1.0 then
         self.Entity:SetPos(tr.HitPos + tr.HitNormal * 0.6)
      end

      local pos = self.Entity:GetPos()

      if util.PointContents(pos) == CONTENTS_WATER then
         self:Remove()
         return
      end

      local effect = EffectData()
      effect:SetStart(pos)
      effect:SetOrigin(pos)
      effect:SetScale(self:GetRadius() * 0.3)
      effect:SetRadius(self:GetRadius())
      effect:SetMagnitude(self.dmg)

      if tr.Fraction != 1.0 then
         effect:SetNormal(tr.HitNormal)
      end

      util.Effect("Explosion", effect, true, true)

      util.BlastDamage(self, self:GetThrower(), pos, self:GetRadius(), self:GetDmg())

      self:StartFires(tr)

--      if tr.Fraction != 1.0 then
--         local trs = util.TraceLine({start=self.Entity:GetPos() + Vector(0,0,64), endpos=pos + Vector(0,0,-128), filter=self})
--         util.Decal("Scorch", trs.HitPos + trs.HitNormal, trs.HitPos - trs.HitNormal)
--      end

      self:Remove()
   end
end

function ENT:Think()

   if SERVER and self.explode_time < CurTime() then
      -- find the ground if it's near
      local spos = self.Entity:GetPos()
      local tr = util.TraceLine({start=spos, endpos=spos + Vector(0,0,-32), mask=MASK_SHOT_HULL, filter=self.thrower})

      self:Explode(tr)
   end

end