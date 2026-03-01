
if SERVER then
   AddCSLuaFile("shared.lua")
end

ENT.Type = "anim"
ENT.Base = "ttt_basegrenade_proj"
ENT.Model = Model("models/weapons/w_eq_smokegrenade_thrown.mdl")


AccessorFunc( ENT, "radius", "Radius", FORCE_NUMBER )

function ENT:Initialize()
   if not self:GetRadius() then self:SetRadius(20) end

   return self.BaseClass.Initialize(self)
end

local function randb(n)
   return math.Rand(-n, n)
end

function ENT:CreateSmoke(center)
   local em = ParticleEmitter(center)

   for i=1, 50 do
      local prpos = Vector(randb(self:GetRadius()), randb(self:GetRadius()), randb(self:GetRadius()))
      prpos.z = prpos.z + 32
      local p = em:Add("particle/particle_smokegrenade", center + prpos)
      if p then
         local gray = math.random(200, 235)
         p:SetColor(gray, gray, gray)
         p:SetStartAlpha(math.Rand(240, 255))
         p:SetEndAlpha(100)
         p:SetVelocity(VectorRand() * math.Rand(900, 3000))
         p:SetLifeTime(0)
         p:SetDieTime(math.Rand(32, 48))
         p:SetStartSize(math.random(100, 140))
         p:SetEndSize(math.random(80, 110))
         p:SetRoll(math.random(-180, 180))
         p:SetRollDelta(math.Rand(-0.25, 0.25))
         p:SetAirResistance(math.random(500, 600))
         p:SetGravity(Vector(randb(10), randb(10), math.Rand(-20, -45)))
         p:SetCollide(true)
         p:SetBounce(0.4)
         p:SetLighting(1)
      end
   end

   em:Finish()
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

      self:Remove()
   else
      local spos = self.Entity:GetPos()
      local trs = util.TraceLine({start=spos + Vector(0,0,64), endpos=spos + Vector(0,0,-128), filter=self})
      util.Decal("SmallScorch", trs.HitPos + trs.HitNormal, trs.HitPos - trs.HitNormal)      

      self:SetDetonateExact(0)

      if tr.Fraction != 1.0 then
         spos = tr.HitPos + tr.HitNormal * 0.6
      end

      self:CreateSmoke(spos)      
   end
end