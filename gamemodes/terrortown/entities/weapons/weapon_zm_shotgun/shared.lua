
if ( SERVER ) then

   AddCSLuaFile( "shared.lua" )
   
   SWEP.HoldType			= "shotgun"
   
end

if ( CLIENT ) then

   SWEP.PrintName			= "Shotgun"			
   SWEP.Author				= "TTT"
   SWEP.Slot				= 2
   SWEP.SlotPos			= 1
   SWEP.IconLetter			= "k"
   
   killicon.AddFont( "weapon_pumpshotgun", "CSKillIcons", SWEP.IconLetter, Color( 255, 80, 0, 255 ) )
   
end


SWEP.Base				= "weapon_tttbase"

SWEP.Primary.Ammo = "Buckshot"
SWEP.Primary.Damage = 9
SWEP.Primary.Cone = 0.08
SWEP.Primary.Delay = 0.8
SWEP.Primary.ClipSize = 8
SWEP.Primary.ClipMax = 24
SWEP.Primary.DefaultClip = 8
SWEP.Primary.Automatic = true
SWEP.Primary.NumShots = 8
SWEP.AutoSpawnable      = true
SWEP.AmmoEnt = "item_box_buckshot_ttt"
SWEP.ViewModel			= "models/weapons/v_shot_xm1014.mdl"
SWEP.WorldModel			= "models/weapons/w_shot_xm1014.mdl"
SWEP.Primary.Sound			= Sound( "Weapon_XM1014.Single" )
SWEP.Primary.Recoil			= 7
--SWEP.IronSightsPos 		= Vector( 5.7, -3, 3 )

SWEP.IronSightsPos = Vector( 5.14, -5, 2.14 )
SWEP.IronSightsAng = Vector(0, 0.8, 0)

-- Replaced gmod's reload for the weapon_pumpshotgun to mirror the ZM one more
-- closely, and hopefully remove some animation bugs in the process.

-- Annoyingly a bug remains where the client refuses to play the reload anim
-- every now and then. Have not found a solution, so switched to different model
-- with less "in your face" reloading.


function SWEP:Reload()
   
   self:SetIronsights( false )
   
   if self.Weapon:GetNetworkedBool( "reloading", false ) then return end
	
   if self.Weapon:Clip1() < self.Primary.ClipSize and self.Owner:GetAmmoCount( self.Primary.Ammo ) > 0 then
		
      if self:StartReload() then
         return
      end
   end

 end


function SWEP:StartReload()
   if self.Weapon:GetNWBool( "reloading", false ) then
      return false
   end

   self.Weapon:SetNextPrimaryFire( CurTime() + self.Primary.Delay )
   
   local ply = self.Owner
	
   if not ply or ply:GetAmmoCount(self.Primary.Ammo) <= 0 then 
      return false
   end

   local wep = self.Weapon
	
   if wep:Clip1() >= self.Primary.ClipSize then 
      return false 
   end

   wep:SendWeaponAnim(ACT_SHOTGUN_RELOAD_START)

   wep:SetVar("reloadtimer", CurTime() + wep:SequenceDuration())

   wep:SetNWBool("reloading", true)
   return true
 end

function SWEP:PerformReload()
   local ply = self.Owner
   
   -- prevent normal shooting in between reloads
   self.Weapon:SetNextPrimaryFire( CurTime() + self.Primary.Delay )

   if not ply or ply:GetAmmoCount(self.Primary.Ammo) <= 0 then return end

   local wep = self.Weapon

   if wep:Clip1() >= self.Primary.ClipSize then return end

   self.Owner:RemoveAmmo( 1, self.Primary.Ammo, false )
   self.Weapon:SetClip1( self.Weapon:Clip1() + 1 )

   wep:SendWeaponAnim(ACT_VM_RELOAD)
   wep:SetVar("reloadtimer", CurTime() + wep:SequenceDuration())
end

function SWEP:FinishReload()
   self.Weapon:SetNWBool("reloading", false)
   self.Weapon:SendWeaponAnim(ACT_SHOTGUN_RELOAD_FINISH)
   
   self.Weapon:SetVar("reloadtimer", CurTime() + self.Weapon:SequenceDuration())
end

function SWEP:CanPrimaryAttack()
   if self.Weapon:Clip1() <= 0 then
      self:EmitSound( "Weapon_Shotgun.Empty" )
      self:SetNextPrimaryFire( CurTime() + self.Primary.Delay )
      return false
   end
   return true
end

function SWEP:Think()
   local wep = self.Weapon
   if wep:GetNWBool("reloading", false) then
   
      if self.Owner:KeyDown(IN_ATTACK) then
         self:FinishReload()
         return
      end
   
      if  self.Weapon:GetVar( "reloadtimer", 0 ) <= CurTime() then

         if self.Owner:GetAmmoCount(self.Primary.Ammo) <= 0 then
            self:FinishReload()
         elseif wep:Clip1() < self.Primary.ClipSize then
            self:PerformReload()
         else
            self:FinishReload()
         end
         return            
      end
   end
end


/*
function SWEP:OldReload()
   
   self:SetIronsights( false )
   
   // Already reloading
   if ( self.Weapon:GetNetworkedBool( "reloading", false ) ) then return end
	
	// Start reloading if we can
	if ( self.Weapon:Clip1() < self.Primary.ClipSize && self.Owner:GetAmmoCount( self.Primary.Ammo ) > 0 ) then
		
		self.Weapon:SetNetworkedBool( "reloading", true )
		self.Weapon:SetVar( "reloadtimer", CurTime() + 0.3 )
		self.Weapon:SendWeaponAnim( ACT_VM_RELOAD )
		
	end

 end



function SWEP:OldThink()

   if ( self.Weapon:GetNetworkedBool( "reloading", false ) ) then
      
      if ( self.Weapon:GetVar( "reloadtimer", 0 ) < CurTime() ) then
         
         // Finsished reload -
			if ( self.Weapon:Clip1() >= self.Primary.ClipSize || self.Owner:GetAmmoCount( self.Primary.Ammo ) <= 0 ) then
            self.Weapon:SetNetworkedBool( "reloading", false )
            return
         end
         
         // Next cycle
         self.Weapon:SetVar( "reloadtimer", CurTime() + 0.3 )
         self.Weapon:SendWeaponAnim( ACT_VM_RELOAD )
         
         // Add ammo
         self.Owner:RemoveAmmo( 1, self.Primary.Ammo, false )
         self.Weapon:SetClip1(  self.Weapon:Clip1() + 1 )
         
         // Finish filling, final pump
         if ( self.Weapon:Clip1() >= self.Primary.ClipSize || self.Owner:GetAmmoCount( self.Primary.Ammo ) <= 0 ) then
            self.Weapon:SendWeaponAnim( ACT_SHOTGUN_RELOAD_FINISH )
         else
			
         end
         
      end
      
   end

end
*/
