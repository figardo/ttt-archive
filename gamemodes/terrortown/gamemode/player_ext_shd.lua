-- shaed extensions to player table

local plymeta = FindMetaTable( "Player" )
if not plymeta then return end

function plymeta:IsTerror() return self:Team() == TEAM_TERROR end
function plymeta:IsSpec() return self:Team() == TEAM_SPEC end

AccessorFunc(plymeta, "is_traitor", "Traitor", FORCE_BOOL)
AccessorFunc(plymeta, "is_detective", "Detective", FORCE_BOOL)

-- only works for the localplayer on the client right now
function plymeta:IsActiveTraitor() 
   return self:GetTraitor() and self:IsTerror() and GAMEMODE.round_state == ROUND_ACTIVE
end

function plymeta:IsActiveDetective()
   return self:GetDetective() and self:IsTerror() and GAMEMODE.round_state == ROUND_ACTIVE
end

function plymeta:GetBaseKarma() return self:GetNWFloat("karma", 1000) end

function plymeta:HasEquipmentWeapon()
   for _, wep in pairs(self:GetWeapons()) do
      if ValidEntity(wep) and wep.IsEquipment then
         return true
      end
   end

   return false
end


function plymeta:IsDeadTerror()
   return (self:IsSpec() and not self:Alive())
end

if CLIENT then
   -- Server has this, but isn't shared for some reason
   function plymeta:HasWeapon(cls)
      for _, wep in pairs(self:GetWeapons()) do
         if IsValid(wep) and wep:GetClass() == cls then
            return true
         end
      end

      return false
   end
end


