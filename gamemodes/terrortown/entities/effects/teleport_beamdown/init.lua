
local loopsound = Sound("ambient/levels/labs/teleport_mechanism_windup1.wav")

local mat_rising = Material( "models/props_combine/stasisshield_sheet")
local mat_sparkle = Material("models/effects/comball_tape")
local top = 80
local mid = 32
local final_height = top

function EFFECT:Init(data)
   self.Owner = data:GetEntity()

   self:SetAngles(data:GetAngle())

   self.StartPos = data:GetOrigin() + Vector(0, 0, final_height)

   self:SetPos(self.StartPos)

   self.DrawTop = true

   self.StartTime = CurTime() + data:GetMagnitude()
   self.EndTime = self.StartTime + data:GetRadius()

   self.Active = false

   WorldSound(loopsound, self:GetPos(), 50, 100)
end

function EFFECT:Think()
   if self.EndTime < CurTime() then
      return
   end

   if self.StartTime < CurTime() then
      local pos = self:GetPos()
      if pos.z > self.StartPos.z - final_height then
         pos.z = pos.z - (90 * FrameTime())
         self:SetPos(pos)
      else
         self.DrawTop = false
      end

      self.Active = true
   end

   return true
end

local vector_up = Vector(0,0,1)
function EFFECT:Render()
   if not self.Active then return end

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
