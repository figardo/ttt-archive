
if ( SERVER ) then

	AddCSLuaFile( "shared.lua" )
	
	SWEP.HoldType			= "pistol"
	
end

if ( CLIENT ) then

	SWEP.PrintName			= "Silenced Pistol"
	SWEP.Author				= "TTT"
	SWEP.Slot				= 6
	SWEP.SlotPos			= 0
	SWEP.IconLetter			= "u"
	
--	killicon.AddFont( "weapon_fiveseven", "CSKillIcons", SWEP.IconLetter, Color( 255, 80, 0, 255 ) )
	
end

SWEP.Base = "weapon_tttbase"
SWEP.Primary.Recoil	= 1.7
SWEP.Primary.Damage = 22
SWEP.Primary.Delay = 0.33
SWEP.Primary.Cone = 0.015
SWEP.Primary.ClipSize = 16
SWEP.Primary.Automatic = true
SWEP.Primary.DefaultClip = 16
SWEP.Primary.ClipMax = 80
SWEP.Primary.Ammo = "Pistol"

SWEP.IsEquipment = true

SWEP.ViewModel			= "models/weapons/v_pist_usp.mdl"
SWEP.WorldModel			= "models/weapons/w_pist_usp.mdl"

SWEP.Primary.Sound = Sound( "Weapon_USP.SilencedShot" )
SWEP.IronSightsPos = Vector( 4.48, -4.34, 2.75)
SWEP.IronSightsAng = Vector(-0.5, 0, 0)

SWEP.PrimaryAnim = ACT_VM_PRIMARYATTACK_SILENCED
SWEP.ReloadAnim = ACT_VM_RELOAD_SILENCED

function SWEP:Deploy()
   self.Weapon:SendWeaponAnim(ACT_VM_DRAW_SILENCED)
   return true
end

