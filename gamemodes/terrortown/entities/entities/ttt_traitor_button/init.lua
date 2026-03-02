
AddCSLuaFile("shared.lua")
include("shared.lua")

-- serverside only
ENT.RemoveOnPress = false

ENT.Model = Model("models/weapons/w_bugbait.mdl")                  

function ENT:Initialize()
   self:SetModel(self.Model)

   self:SetNoDraw(true)
   self:DrawShadow(false)
   self:SetSolid(SOLID_NONE)
   self:SetMoveType(MOVETYPE_NONE)

   self:SetDelay(self.RawDelay or 1)

   if self:GetDelay() < 0 then
      -- func_button can be made single use by setting delay to be negative, so
      -- mimic that here
      self.RemoveOnPress = true
   end
   
   if self.RemoveOnPress then
      self:SetDelay(-1) -- tells client we're single use
   end

   self:SetNextUseTime(0)
   self:SetLocked(self:HasSpawnFlags(2048))

   self:SetDescription(self.RawDescription or "Function unknown")
   
   self.RawDelay = nil
   self.RawDescription = nil
end

function ENT:KeyValue(key, value)
   if key == "OnPressed" then
      self:StoreOutput(key, value)
   elseif key == "wait" then -- as Delay Before Reset in func_button
      self.RawDelay = tonumber(value)
   elseif key == "description" then
      self.RawDescription = tostring(value)

      if self.RawDescription and string.len(self.RawDescription) < 1 then
         self.RawDescription = nil
      end
   elseif key == "RemoveOnPress" then
      self[key] = tobool(value)
   end 
end


function ENT:AcceptInput(name, activator)
   if name == "Toggle" then
      self:SetLocked(not self:GetLocked())
      return true
   elseif name == "Hide" or name == "Lock" then
      self:SetLocked(true)
      return true
   elseif name == "Unhide" or name == "Unlock" then
      self:SetLocked(false)
      return true
   end
end

local range = 1024 -- mirror to client
function ENT:TraitorUse(ply)
   if not (IsValid(ply) and ply:IsActiveTraitor()) then return false end
   if not self:IsUsable() then return false end

   if self:GetPos():Distance(ply:GetPos()) > 1024 then return false end

   -- confirm with an empty packet
   SendUserMessage("ttt_confirm_use_tbutton", ply)

   -- send output to all entities linked to us
   self:TriggerOutput("OnPressed", ply)

   --self:SetLocked(true)

   if self.RemoveOnPress then
      self:SetLocked(true)
      self:Remove()
   else
      -- lock ourselves until we should be usable again
      self:SetNextUseTime(CurTime() + self:GetDelay())
   end

   return true
end

local function TraitorUseCmd(ply, cmd, args)
   if #args != 1 then return end

   if IsValid(ply) and ply:IsActiveTraitor() then
      local idx = tonumber(args[1])
      if idx then
         local ent = Entity(idx)
         if IsValid(ent) then
            ent:TraitorUse(ply)
         end
      end
   end
end
concommand.Add("ttt_use_tbutton", TraitorUseCmd)

-- Temporary override of base_entity output stuff to fix some bugs until they
-- are fixed upstream.

local function FireSingleOutput(output, this, activator)
   if (output.times == 0) then return false end

   local entitiesToFire = {};

   if (output.entities == "!activator") then
      entitiesToFire = { activator }
   elseif (output.entities == "!self") then
      entitiesToFire = { this }
   elseif (output.entities == "!player") then
      entitiesToFire = player.GetAll()
   else
      entitiesToFire = ents.FindByName( output.entities );
   end
   
   for _,ent in pairs(entitiesToFire) do
      if (output.delay == 0) then
         ent:Input(output.input, activator, this, output.param)
      else
         timer.Simple(output.delay,
                      function()
                         if IsValid(ent) then
                            ent:Input(output.input, activator, this, output.param)
                         end
                      end)
      end
   end
   
   if (output.times != -1) then
      output.times = output.times - 1;
   end

   return (output.times > 0) || (output.times == -1)
end

function ENT:TriggerOutput(name, activator)
   if (!self.Outputs) then return end
   if (!self.Outputs[name]) then return end
   
   for idx, op in pairs(self.Outputs[name]) do
      if ( !FireSingleOutput(op, self.Entity, activator) ) then
         self.Outputs[name][idx] = nil
      end
   end
end
