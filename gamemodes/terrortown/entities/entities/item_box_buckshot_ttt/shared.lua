-- Shottie ammo override

if ( SERVER ) then
	AddCSLuaFile( "shared.lua" )
end

ENT.Type = "anim"
ENT.Base = "base_ammo_ttt"
ENT.AmmoForWeapon = "weapon_zm_shotgun"
ENT.AmmoType = "Buckshot"
ENT.AmmoAmount = 8 -- Check if this is correct
ENT.AmmoMax = 24
ENT.Model = "models/items/boxbuckshot.mdl"
