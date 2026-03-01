if ( SERVER ) then

	AddCSLuaFile( "shared.lua" )
	SWEP.HoldType			= "normal"
	
end

if ( CLIENT ) then

	SWEP.PrintName			= "Holstered"
	SWEP.Instructions		= "I got nothin', see?"
	SWEP.Slot				= 5
	SWEP.SlotPos			= 0
	SWEP.IconLetter			= "u"
	
end

SWEP.Base				= "weapon_tttbase"
SWEP.ViewModel			= "models/weapons/v_crowbar.mdl"
SWEP.WorldModel			= "models/weapons/w_crowbar.mdl"

SWEP.Primary.ClipSize		= -1
SWEP.Primary.DefaultClip	= -1
SWEP.Primary.Automatic		= false
SWEP.Primary.Ammo		= "none"
SWEP.Secondary.ClipSize		= -1
SWEP.Secondary.DefaultClip	= -1
SWEP.Secondary.Automatic	= false
SWEP.Secondary.Ammo		= "none"

SWEP.AllowDelete = false
SWEP.AllowDrop = false

function SWEP:GetClass()
   return "weapon_ttt_unarmed"
end

function SWEP:OnDrop()
   self:Remove()
end

function SWEP:ShouldDropOnDie()
   return false
end

function SWEP:PrimaryAttack()
end

function SWEP:SecondaryAttack()
end

function SWEP:Reload()
end

function SWEP:Draw()
end

function SWEP:Deploy()
   if ValidEntity(self.Owner) and SERVER then
      self.Owner:DrawViewModel(false)
      self.Owner:DrawWorldModel(false)
   end
end

--function SWEP:Holster()
--   if ValidEntity(self.Owner) then
--      self.Owner:DrawViewModel(true)
--   end
--end
--
--function SWEP:OnRemove()
--   if ValidEntity(self.Owner) then
--      self.Owner:DrawViewModel(true)
--   end
--end

function SWEP:DrawWorldModel()
end

function SWEP:DrawWorldModelTranslucent()
end