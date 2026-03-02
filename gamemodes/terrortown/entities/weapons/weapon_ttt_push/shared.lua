if SERVER then
   AddCSLuaFile("shared.lua")
end
   
SWEP.HoldType = "rpg"

if CLIENT then
   SWEP.PrintName	= "Newton launcher"
   SWEP.Author		= "TTT"

   SWEP.Slot		= 6
   SWEP.SlotPos		= 0

   SWEP.EquipMenuData = {
      type="Weapon",
      desc="Push people from a safe distance.\n\nInfinite ammo, but slow to fire."
   };

   SWEP.Icon = "VGUI/ttt/icon_rpg"

   SWEP.ViewModelFlip = false
   SWEP.ViewModelFOV = 54
end

SWEP.Base				= "weapon_tttbase"

SWEP.Primary.Ammo   = "none"
SWEP.Primary.ClipSize		= -1
SWEP.Primary.DefaultClip	= -1
SWEP.Primary.Automatic		= true
SWEP.Primary.Delay = 3
SWEP.Primary.Ammo  = "none"
SWEP.Primary.Cone  = 0.02
SWEP.Secondary.ClipSize		= -1
SWEP.Secondary.DefaultClip	= -1
SWEP.Secondary.Automatic	= false
SWEP.Secondary.Ammo  = "none"
SWEP.Secondary.Delay = 1

SWEP.AutoSpawnable = false
SWEP.NoSights = true

SWEP.Kind = WEAPON_EQUIP
SWEP.CanBuy = {ROLE_TRAITOR}

SWEP.WeaponID = AMMO_PUSH

SWEP.Primary.Sound = Sound( "Weapon_AR2.Double" )
SWEP.ViewModel  = "models/weapons/v_rpg.mdl"
SWEP.WorldModel	= "models/weapons/w_rocket_launcher.mdl"

function SWEP:PrimaryAttack()
   self.Weapon:SetNextPrimaryFire( CurTime() + self.Primary.Delay )

   local cone = self.Primary.Cone or 0.1
   local num = 6

   local bullet = {}
   bullet.Num    = num
   bullet.Src    = self.Owner:GetShootPos()
   bullet.Dir    = self.Owner:GetAimVector()
   bullet.Spread = Vector( cone, cone, 0 )
   bullet.Tracer = 1
   bullet.Force  = 50
   bullet.Damage = 1
   bullet.TracerName = "AirboatGunHeavyTracer"
   bullet.Callback = function(att, tr, dmginfo)
                        local ply = tr.Entity
                        if SERVER and IsValid(ply) and ply:IsPlayer() and (not ply:IsFrozen()) then
                           local pushvel = tr.Normal * (600 / num) -- TODO: convar

                           pushvel.z = math.max(pushvel.z, (300 / num))

                           ply:SetGroundEntity(nil)
                           ply:SetLocalVelocity(ply:GetVelocity() + pushvel)

                           ply.was_pushed = {att=self.Owner, t=CurTime()}

                        end
                     end

   self.Owner:FireBullets( bullet )

   if SERVER then
      self.Owner:SetAnimation( PLAYER_ATTACK1 )
   end

   self.Weapon:EmitSound(self.Primary.Sound)
   self.Weapon:SendWeaponAnim(ACT_VM_PRIMARYATTACK)
end

if CLIENT then
   local surface = surface
   local math = math
   function SWEP:DrawHUD()
      local x = ScrW() / 2.0
      local y = ScrH() / 2.0

      local nxt = self.Weapon:GetNextPrimaryFire()

      if self.Owner:IsTraitor() then
         surface.SetDrawColor(255, 0, 0, 255)
      else
         surface.SetDrawColor(0, 255, 0, 255)
      end

      if nxt < CurTime() or CurTime() % 0.5 < 0.2 then
         local length = 20
         local gap = 10

         surface.DrawLine( x - length, y, x - gap, y )
         surface.DrawLine( x + length, y, x + gap, y )
         surface.DrawLine( x, y - length, x, y - gap )
         surface.DrawLine( x, y + length, x, y + gap )
      end

      if nxt > CurTime() then
         local w = 40

         w = (w * ( math.max(0, nxt - CurTime()) /  self.Primary.Delay )) / 2

         local bx = x + 30
         surface.DrawLine(bx, y - w, bx, y + w)

         bx = x - 30
         surface.DrawLine(bx, y - w, bx, y + w) 
      end

   end
end
