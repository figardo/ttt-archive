-- Rifle ammo override

if ( SERVER ) then
	AddCSLuaFile( "shared.lua" )
end

ENT.Type = "anim"
ENT.Base = "base_ammo_ttt"
ENT.AmmoForWeapon = "weapon_zm_rifle"
ENT.AmmoType = "357"
ENT.AmmoAmount = 8
ENT.AmmoMax = 24
ENT.Model = Model("models/items/357ammo.mdl")
