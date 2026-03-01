if ( SERVER ) then

	AddCSLuaFile( "shared.lua" )
	
	SWEP.HoldType			= "ar2"
	
end

if ( CLIENT ) then

	SWEP.PrintName			= "MAC10"			
	SWEP.Author				= "TTT"
	SWEP.Slot				= 2
	SWEP.SlotPos			= 1
	SWEP.IconLetter			= "l"
	
	killicon.AddFont( "weapon_mac10", "CSKillIcons", SWEP.IconLetter, Color( 255, 80, 0, 255 ) )
	
end


SWEP.Base				= "weapon_tttbase"
SWEP.Primary.Damage = 12
SWEP.Primary.Delay = 0.065
--SWEP.Primary.Cone = 0.06
SWEP.Primary.Cone = 0.02
SWEP.Primary.ClipSize = 30
SWEP.Primary.ClipMax = 60
SWEP.Primary.DefaultClip	= 30
SWEP.Primary.Automatic		= true
SWEP.Primary.Ammo			= "smg1"

SWEP.Primary.Recoil			= 2
SWEP.Primary.Sound			= Sound( "Weapon_mac10.Single" )
SWEP.ViewModel			= "models/weapons/v_smg_mac10.mdl"
SWEP.WorldModel			= "models/weapons/w_smg_mac10.mdl"

SWEP.IronSightsPos 		= Vector( 6.62, -3, 2.9 )
SWEP.IronSightsAng 		= Vector( 0.7, 5.3, 7 )
