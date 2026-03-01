
local footstep = Material( "effects/ttt/footstep" )

function EFFECT:Init(data)
   self:SetPos(data:GetOrigin())
   self:SetAngles(data:GetAngle())

   self:SetPos(self:GetPos() + self:GetAngles():Right() * (data:GetMagnitude() == 1 and 8 or -8))

   self.Rotation = self:GetAngles().y

   --self.StartFade = CurTime() + 1

   self.Alpha = 1

   local tr = util.TraceLine({start=self:GetPos() + Vector(0,0,1), endpos=self:GetPos() + Vector(0,0,-10), mask=PLAYERSOLID_BRUSHONLY})

   self.Normal = tr.HitWorld and tr.HitNormal or Vector(0,0,1)
end

function EFFECT:Think()
   if self.Alpha < 0 then return end

   --if self.StartFade < CurTime() then
   --   self.Alpha = self.Alpha - FrameTime() * 0.02
   --end

   self.Alpha = self.Alpha - FrameTime() * 0.05

   return true
end

function EFFECT:Render()
   render.SetMaterial(footstep)

   render.DrawQuadEasy(self:GetPos(),
                       self.Normal,
                       16, 16,
                       Color( 55, 55, 255, (self.Alpha ^ 1.1) * 255 ),
                       self.Rotation)
end


