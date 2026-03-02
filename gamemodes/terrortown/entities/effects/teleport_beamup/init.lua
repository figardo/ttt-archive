
local mat_rising = Material( "models/props_combine/stasisshield_sheet" )
--local mat_rising = Material( "models/shadertest/shader4" )
--local mat_rising = Material( "models/props_lab/Tank_Glass001" )
local mat_sparkle = Material("models/effects/comball_tape")
--local mat_sparkle = Material( "models/props_combine/stasisshield_sheet" )
local top = 80
local mid = 32
local final_height = top

local loopsound = Sound("ambient/levels/labs/teleport_mechanism_windup1.wav")

function EFFECT:Init(data)
   self.Owner = data:GetEntity()

   self:SetPos(self.Owner:GetPos())
   self:SetAngles(self.Owner:GetAngles())

   self.StartPos = self:GetPos()

   self.EndTime = CurTime() + data:GetMagnitude()

   self.DrawTop = true

   WorldSound(loopsound, self:GetPos(), 50, 100)
end


function EFFECT:Think()
   if self.EndTime < CurTime() then
      return
   end

   local pos = self:GetPos()
   if pos.z - self.StartPos.z < final_height then
      pos.z = pos.z + (90 * FrameTime())
      self:SetPos(pos)
   else
      self.DrawTop = false
   end

   return true
end

local vector_up = Vector(0,0,1)
function EFFECT:Render()
   local norm = vector_up * -1
   local pos = self:GetPos()
   local dist = norm:Dot(pos)

   SetMaterialOverride(mat_rising)

   render.EnableClipping(true)
   render.PushCustomClipPlane(norm, dist)
   do
      self.Owner:DrawModel()
   end
   render.PopCustomClipPlane()
   render.EnableClipping(false)

   SetMaterialOverride()

   if self.DrawTop then
      render.SetMaterial(mat_rising)
      render.DrawQuadEasy(pos, vector_up, 30, 30, COLOR_RED, 0)
   end
end
