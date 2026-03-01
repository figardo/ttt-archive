-- Custom weapon base deriving from the CS one

if (SERVER) then
   AddCSLuaFile( "shared.lua" )
end

SWEP.Base = "weapon_cs_base"

SWEP.Category			= "TTT"
SWEP.Spawnable			= true
SWEP.AdminSpawnable		= true

SWEP.Weight				= 5
SWEP.AutoSwitchTo		= false
SWEP.AutoSwitchFrom		= false

SWEP.Secondary.ClipSize = 1
SWEP.Secondary.DefaultClip = 1

function SWEP:DrawHUD()
--	if ( self.Weapon:GetNetworkedBool( "Ironsights" ) ) then return end

	local x = ScrW() / 2.0
	local y = ScrH() / 2.0
	local scale = math.max(0.2,  10 * self.Primary.Cone)
	
	local LastShootTime = self.Weapon:GetNetworkedFloat( "LastShootTime", 0 )
	scale = scale * (2 - math.Clamp( (CurTime() - LastShootTime) * 5, 0.0, 1.0 ))
	
	local alpha = self.Weapon:GetNWBool("Ironsights") and 100 or 255
	
    if self.Owner.is_traitor then
       surface.SetDrawColor( 255, 50, 50, alpha )
    else
       surface.SetDrawColor( 0, 255, 0, alpha )
    end
	
	local gap = 20 * scale
	local length = gap + 20 * scale
	surface.DrawLine( x - length, y, x - gap, y )
	surface.DrawLine( x + length, y, x + gap, y )
	surface.DrawLine( x, y - length, x, y - gap )
	surface.DrawLine( x, y + length, x, y + gap )

end

-- Moved into here to fix a bug
function SWEP:CSShootBullet( dmg, recoil, numbul, cone )

	numbul 	= numbul 	or 1
	cone 	= cone 		or 0.01

	local bullet = {}
	bullet.Num 		= numbul
	bullet.Src 		= self.Owner:GetShootPos()			// Source
	bullet.Dir 		= self.Owner:GetAimVector()			// Dir of bullet
	bullet.Spread 	= Vector( cone, cone, 0 )			// Aim Cone
	bullet.Tracer	= 4									// Show a tracer on every x bullets 
	bullet.Force	= 5									// Amount of force to give to phys objects
	bullet.Damage	= dmg
	
	self.Owner:FireBullets( bullet )
	self.Weapon:SendWeaponAnim( ACT_VM_PRIMARYATTACK ) 		// View model animation
	
	-- Owner can die after firebullets, giving an error at muzzleflash
	if not ValidEntity(self.Owner) or not self.Owner:Alive() then return end
	
	self.Owner:MuzzleFlash()								// Crappy muzzle light
	self.Owner:SetAnimation( PLAYER_ATTACK1 )				// 3rd Person Animation
	
	if ( self.Owner:IsNPC() ) then return end
	
	// CUSTOM RECOIL !
	if ( (SinglePlayer() && SERVER) || ( !SinglePlayer() && CLIENT && IsFirstTimePredicted() ) ) then
	
		local eyeang = self.Owner:EyeAngles()
		eyeang.pitch = eyeang.pitch - recoil
		self.Owner:SetEyeAngles( eyeang )
	
	end

end

-- Ammo1() and Think() are only here to fix a weird problem with updating the ammo values on the client

function SWEP:Ammo1()
	return ValidEntity(self.Owner) and self.Owner:GetAmmoCount(self.Primary.Ammo) or false
end

-- Initialize is probably a better place
/*
function SWEP:Think()
	if CLIENT and self.Weapon:Clip1() == -1 then
		self.Weapon:SetClip1(self.Primary.DefaultClip)
	end
end
*/

function SWEP:Initialize()
	if CLIENT and self.Weapon:Clip1() == -1 then
		self.Weapon:SetClip1(self.Primary.DefaultClip)
	elseif SERVER then
	    self:SetWeaponHoldType( self.HoldType )
	end
	
	self.Weapon:SetNetworkedBool( "Ironsights", false )
end

