-- Pistol ammo override

if ( SERVER ) then
	AddCSLuaFile( "shared.lua" )
end

ENT.Type = "anim"
ENT.Base = "base_ammo_ttt"
ENT.AmmoForWeapon = {"weapon_zm_pistol", "weapon_ttt_sipistol", "weapon_ttt_m16"}
ENT.AmmoType = "Pistol"
ENT.AmmoAmount = 20
ENT.AmmoMax = 60
ENT.Model = Model("models/items/boxsrounds.mdl")
