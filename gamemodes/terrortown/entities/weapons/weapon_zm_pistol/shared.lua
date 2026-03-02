
if SERVER then

   AddCSLuaFile( "shared.lua" )
   
   SWEP.HoldType			= "pistol"
   
end

if CLIENT then
   SWEP.PrintName			= "Pistol"
   SWEP.Author				= "TTT"
   SWEP.Slot				= 1
   SWEP.SlotPos			= 1

   SWEP.Icon = "VGUI/ttt/icon_pistol"
end

SWEP.Spawnable = true
SWEP.AdminSpawnable = true

SWEP.Kind = WEAPON_PISTOL
SWEP.WeaponID = AMMO_PISTOL

SWEP.Base = "weapon_tttbase"
SWEP.Primary.Recoil	= 1.9
SWEP.Primary.Damage = 20
SWEP.Primary.Delay = 0.4
SWEP.Primary.Cone = 0.02
SWEP.Primary.ClipSize = 20
SWEP.Primary.Automatic = true
SWEP.Primary.DefaultClip = 20
SWEP.Primary.ClipMax = 60
SWEP.Primary.Ammo = "Pistol"
SWEP.AutoSpawnable      = true
SWEP.AmmoEnt = "item_ammo_pistol_ttt"

SWEP.ViewModel			= "models/weapons/v_pist_fiveseven.mdl"
SWEP.WorldModel			= "models/weapons/w_pist_fiveseven.mdl"

SWEP.Primary.Sound			= Sound( "Weapon_FiveSeven.Single" )
SWEP.IronSightsPos 		= Vector( 4.53, -4, 3.2 )

