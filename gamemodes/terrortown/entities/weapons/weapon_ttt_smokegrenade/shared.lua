
if ( SERVER ) then
   AddCSLuaFile( "shared.lua" )
   
   SWEP.HoldType			= "grenade"
end

if ( CLIENT ) then
   SWEP.PrintName			= "Smoke grenade"
   SWEP.Instructions		= "Smoke."
   SWEP.Slot				= 3
   SWEP.SlotPos			= 0
   SWEP.IconLetter			= "u"
end

SWEP.Base				= "weapon_tttbasegrenade"

SWEP.Spawnable = true
SWEP.AdminSpawnable = true


SWEP.ViewModel			= "models/weapons/v_eq_smokegrenade.mdl"
SWEP.WorldModel			= "models/weapons/w_eq_smokegrenade.mdl"
SWEP.Weight			= 5
SWEP.AutoSpawnable      = true
-- really the only difference between grenade weapons: the model and the thrown
-- ent.

function SWEP:GetGrenadeName()
   return "ttt_smokegrenade_proj"
end

