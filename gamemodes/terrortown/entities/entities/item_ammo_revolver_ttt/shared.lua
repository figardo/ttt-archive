-- Deagle ammo override

ENT.Type = "anim"
ENT.Base = "base_ammo_ttt"
ENT.AmmoForWeapon = "weapon_zm_revolver"
ENT.AmmoType = "AlyxGun"
ENT.AmmoAmount = 6
ENT.AmmoMax = 36
ENT.Model = Model("models/items/357ammo.mdl")


function ENT:Initialize()
	-- Differentiate from rifle ammo
	self.Entity:SetColor(255, 100, 100, 255)

	self:RealInit()
end
