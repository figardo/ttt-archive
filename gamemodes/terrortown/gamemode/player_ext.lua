
-- extensions to player table

local plymeta = FindMetaTable( "Player" )
if not plymeta then return end

function plymeta:IsTerror() return self:Team() == TEAM_TERROR end
function plymeta:IsSpec() return self:Team() == TEAM_SPEC end

function plymeta:IsActiveTraitor() 
   return self.is_traitor and self:IsTerror() and GetRoundState() == ROUND_ACTIVE
end

function plymeta:SetRagdollSpec(s)
   if s then
      self.spec_ragdoll_start = CurTime()
   end
   self.spec_ragdoll = s
end
function plymeta:GetRagdollSpec() return self.spec_ragdoll end

AccessorFunc(plymeta, "is_traitor", "Traitor", FORCE_BOOL)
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

   -- c4
   self.bomb_code = nil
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

