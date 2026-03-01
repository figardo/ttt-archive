
-- serverside extensions to player table

local plymeta = FindMetaTable( "Player" )
if not plymeta then return end

function plymeta:SetRagdollSpec(s)
   if s then
      self.spec_ragdoll_start = CurTime()
   end
   self.spec_ragdoll = s
end
function plymeta:GetRagdollSpec() return self.spec_ragdoll end

AccessorFunc(plymeta, "force_spec", "ForceSpec", FORCE_BOOL)


function plymeta:GetEquipmentItem() return self.equipment_item end
function plymeta:SetEquipmentItem(id)
   self.equipment_item = tonumber(id)

   umsg.Start("equipment", self)
   umsg.Short(self.equipment_item or EQUIP_NONE)
   umsg.End()
end

function plymeta:ResetEquipment()
   self:SetEquipmentItem(EQUIP_NONE)
end

-- Strips player of all equipment
function plymeta:StripAll()
   -- standard stuff
   self:StripAmmo()
   self:StripWeapons()
   
   -- our stuff 
   self:ResetEquipment()
end

-- Sets all flags (is_traitor, force_spec, etc) to their default
function plymeta:ResetStatus()
   self:SetTraitor(false)
   self:SetRagdollSpec(false)
   self:SetForceSpec(false)

   self:ResetRoundFlags()
end

-- Sets round-based misc flags to default position
function plymeta:ResetRoundFlags()
   -- equipment
   self:ResetEquipment()
   self.has_ordered = false

   self.bomb_code = nil
   self.radar_charge = 0

   -- corpse
   self:SetNWBool("body_found", false)

   self.kills = {}

   -- communication
   self.mute_living = false
   self.traitor_gvoice = false

   self.was_headshot = false
end

-- Given an equipment id, returns if player owns this. Given nil, returns if
-- player has any equipment item.
function plymeta:HasEquipmentItem(id)
   if not id then
      return self:GetEquipmentItem() != EQUIP_NONE
   else
      return self:GetEquipmentItem() == id
   end
end

function plymeta:HasEquipmentWeapon()
   for _, wep in pairs(self:GetWeapons()) do
      if ValidEntity(wep) and wep.IsEquipment then
         return true
      end
   end

   return false
end

function plymeta:HasEquipment()
   return self:HasEquipmentItem() or self:HasEquipmentWeapon()
end

function plymeta:GiveEquipmentItem(id)
   if self:GetEquipmentItem() == nil then
      self:SetEquipmentItem(EQUIP_NONE)
   end

   if self:HasEquipmentItem() or self:HasEquipmentWeapon() then
      return false
   elseif id and id > EQUIP_NONE and id < EQUIP_MAX then
      self:SetEquipmentItem(id)
      return true
   end

   return false
end

-- Forced specs and latejoin specs should not get points
function plymeta:ShouldScore()
   if self:GetForceSpec() then 
      return false 
   elseif self:IsSpec() and self:Alive() then
      return false
   else
      return true
   end
end

function plymeta:RecordKill(victim)
   if not ValidEntity(victim) then return end

   if not self.kills then
      self.kills = {}
   end

   table.insert(self.kills, victim:UniqueID())

   -- send entidx to client, probably won't have to bother with consistency as
   -- long as we don't show the colouring for specs. If a player leaves and a
   -- new one joins on the same eidx, he'll be a spec so no problem.
   if DetectiveMode() then
      umsg.Start("record_kill", self)
      umsg.Short(victim:EntIndex())
      umsg.End()
   end
end

