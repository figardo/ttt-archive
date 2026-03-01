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

SWEP.StoredAmmo = 0

SWEP.AllowDrop = true

SWEP.PrimaryAnim = ACT_VM_PRIMARYATTACK
SWEP.ReloadAnim = ACT_VM_RELOAD

function SWEP:DrawHUD()
   local x = ScrW() / 2.0
   local y = ScrH() / 2.0
   local scale = math.max(0.2,  10 * self.Primary.Cone)
   
   local LastShootTime = self.Weapon:GetNetworkedFloat( "LastShootTime", 0 )
   scale = scale * (2 - math.Clamp( (CurTime() - LastShootTime) * 5, 0.0, 1.0 ))
   
   if self.Weapon:GetNWBool("Ironsights", false) then
      surface.SetDrawColor(0,0,0, 150)
   elseif self.Owner.is_traitor then
      surface.SetDrawColor( 255, 50, 50, 255 )
   else
      surface.SetDrawColor( 0, 255, 0, 255 )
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
   local sights = self.Weapon:GetNWBool("Ironsights", false)

   numbul 	= numbul 	or 1
   cone 	= cone 		or 0.01
   
   -- 10% accuracy bonus when sighting
   cone = sights and (cone * 0.9) or cone

   local bullet = {}
   bullet.Num 		= numbul
   bullet.Src 		= self.Owner:GetShootPos()
   bullet.Dir 		= self.Owner:GetAimVector()
   bullet.Spread 	= Vector( cone, cone, 0 )
   bullet.Tracer	= 4
   bullet.Force	    = 5
   bullet.Damage	= dmg
   
   self.Owner:FireBullets( bullet )
   self.Weapon:SendWeaponAnim(self.PrimaryAnim)
   
   -- Owner can die after firebullets, giving an error at muzzleflash
   if not ValidEntity(self.Owner) or not self.Owner:Alive() then return end
   
   self.Owner:MuzzleFlash()
   self.Owner:SetAnimation( PLAYER_ATTACK1 )
   
   if self.Owner:IsNPC() then return end
   
   if ( (SinglePlayer() && SERVER) || ( !SinglePlayer() && CLIENT && IsFirstTimePredicted() ) ) then
      
      -- reduce recoil if ironsighting
      recoil = sights and (recoil * 0.75) or recoil

      local eyeang = self.Owner:EyeAngles()
      eyeang.pitch = eyeang.pitch - recoil
      self.Owner:SetEyeAngles( eyeang )
      
   end

end

function SWEP:SetIronsights( b )
   self.Weapon:SetNetworkedBool( "Ironsights", b )

   -- Obsessive optimization: cache ironsight state so server can get at it
   -- without doing string stuff like it would need to do when using the NW var
   self.sighting = b
end

function SWEP:GetIronsights()
   if SERVER then
      return self.sighting
   else
      return self.Weapon:GetNWBool("Ironsights", false)
   end
end

function SWEP:Deploy()
   self:SetIronsights(false)
   return true
end

function SWEP:Reload()
   self.Weapon:DefaultReload(self.ReloadAnim)
   self:SetIronsights( false )
end

-- Ammo1() is only here to fix a weird problem with updating the ammo values on the client
function SWEP:Ammo1()
   return ValidEntity(self.Owner) and self.Owner:GetAmmoCount(self.Primary.Ammo) or false
end

-- The OnDrop() hook is useless as it happens AFTER the drop. OwnerChange does
-- not occur when a drop happens for some reason. Hence this thing.
function SWEP:PreDrop()
   if SERVER and ValidEntity(self.Owner) and self.Primary.Ammo != "none" then
      local ammo = self:Ammo1()

      -- Do not drop ammo if we have another gun that uses this type
      for _, w in pairs(self.Owner:GetWeapons()) do
         if ValidEntity(w) and w != self and w:GetPrimaryAmmoType() == self:GetPrimaryAmmoType() then
            ammo = 0
         end
      end
      
      self.StoredAmmo = ammo

      if ammo > 0 then
         self.Owner:RemoveAmmo(ammo, self.Primary.Ammo)
      end
   end
end

function SWEP:Equip(newowner)
   if SERVER and ValidEntity(newowner) and self.StoredAmmo > 0 and self.Primary.Ammo != "none" then
      local total = self.StoredAmmo + newowner:GetAmmoCount(self.Primary.Ammo)
      local ammo = math.Clamp(total, 0, self.Primary.ClipMax)
      newowner:GiveAmmo(ammo, self.Primary.Ammo)
   end
end

function SWEP:Initialize()
   if CLIENT and self.Weapon:Clip1() == -1 then
      self.Weapon:SetClip1(self.Primary.DefaultClip)
   elseif SERVER then
      self:SetWeaponHoldType( self.HoldType )
   end
   
   self.Weapon:SetNetworkedBool( "Ironsights", false )
end

function SWEP:DyingShot()
   if self.Weapon:GetNWBool("Ironsights", false) then
      self:PrimaryAttack()
   end
end


