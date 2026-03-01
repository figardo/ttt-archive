-- burning nade projectile

if SERVER then
   AddCSLuaFile("shared.lua")
end

ENT.Type = "anim"
ENT.Base = "ttt_basegrenade_proj"
ENT.Model = Model("models/weapons/w_eq_flashbang_thrown.mdl")


AccessorFunc( ENT, "radius", "Radius", FORCE_NUMBER )
AccessorFunc( ENT, "dmg", "Dmg", FORCE_NUMBER )

function ENT:Initialize()
   if not self:GetRadius() then self:SetRadius(256) end
   if not self:GetDmg() then self:SetDmg(25) end

   return self.BaseClass.Initialize(self)
end

function ENT:StartFires(tr)
   local pos = self:GetPos()

   for i=1, 10 do
--      local ang = Angle(math.Rand(60, 120), math.Rand(0, 360), 0)
      local ang = Angle(-math.Rand(0, 180), math.Rand(0, 360), math.Rand(0, 360))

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
         -- the balance between mass and force is subtle, be careful adjusting
         phys:SetMass(2)
         phys:ApplyForceCenter(ang:Forward() * 500)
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

      self:SetDetonateExact(0)

      self:Remove()
   else
      local spos = self.Entity:GetPos()
      local trs = util.TraceLine({start=spos + Vector(0,0,64), endpos=spos + Vector(0,0,-128), filter=self})
      util.Decal("Scorch", trs.HitPos + trs.HitNormal, trs.HitPos - trs.HitNormal)      

      self:SetDetonateExact(0)
   end
end

