
if ( SERVER ) then

	AddCSLuaFile( "shared.lua" )
	SWEP.HoldType			= "ar2"
	
end

if ( CLIENT ) then

	SWEP.PrintName			= "Carbine"			
	SWEP.Author				= "TTT"
	SWEP.Slot				= 2
	SWEP.SlotPos			= 1
	SWEP.IconLetter			= "w"
	
	killicon.AddFont( "weapon_m16", "CSKillIcons", SWEP.IconLetter, Color( 255, 80, 0, 255 ) )
	
end


SWEP.Base				= "weapon_tttbase"

SWEP.Primary.Delay			= 1.15
SWEP.Primary.Recoil			= 8
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "357"
SWEP.Primary.Damage = 35 -- not an accurate reflection of in-game damage, sadly
SWEP.Primary.Cone = 0.005
SWEP.Primary.ClipSize = 10
SWEP.Primary.ClipMax = 20
SWEP.Primary.DefaultClip = 10

SWEP.ViewModel			= "models/weapons/v_rif_m4a1.mdl"
SWEP.WorldModel			= "models/weapons/w_rif_m4a1.mdl"

SWEP.Primary.Sound			= Sound( "Weapon_M4A1.Single" )

SWEP.IronSightsPos 		= Vector( 6, 0, 1 )
SWEP.IronSightsAng 		= Vector( 2.6, 1.37, 3.5 )


function SWEP:SetZoom(state)
	if CLIENT then return end
	if state then
		self.Owner:SetFOV(35, 0.5)
	else
		self.Owner:SetFOV(0, 0.2)
	end
end

-- Add some zoom to ironsights for this gun
function SWEP:SecondaryAttack()

	if ( !self.IronSightsPos ) then return end
	if ( self.NextSecondaryAttack > CurTime() ) then return end
	
	bIronsights = !self.Weapon:GetNetworkedBool( "Ironsights", false )
	
	self:SetIronsights( bIronsights )
	
	if SERVER then
		self:SetZoom(bIronsights)
	end
	
	self.NextSecondaryAttack = CurTime() + 0.3
	
end

function SWEP:PreDrop()
	self:SetZoom(false)
	self:SetIronsights(false)
	return self.BaseClass.PreDrop(self)
end

function SWEP:Reload()
	self.Weapon:DefaultReload( ACT_VM_RELOAD );
	self:SetIronsights( false )
	self:SetZoom(false)
end


function SWEP:Holster()
	self:SetIronsights(false)
	self:SetZoom(false)
	return true
end


