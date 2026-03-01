
if SERVER then
   
   AddCSLuaFile( "shared.lua" )
	
   SWEP.HoldType			= "melee"
end

if CLIENT then

   SWEP.PrintName			= "Knife"
   SWEP.Instructions		= "Cut and tear"
   SWEP.Slot				= 6
   SWEP.SlotPos			= 0
   SWEP.IconLetter			= "u"
  
   SWEP.ViewModelFlip = false
--   SWEP.ViewModelFOV = 54
end

SWEP.Base				= "weapon_tttbase"
SWEP.Spawnable			= true
SWEP.AdminSpawnable		= true
SWEP.ViewModel			= "models/weapons/v_knife_t.mdl"
SWEP.WorldModel			= "models/weapons/w_knife_t.mdl"
SWEP.Weight			= 5
SWEP.AutoSwitchTo		= false
SWEP.AutoSwitchFrom		= false
SWEP.DrawCrosshair		= false
SWEP.Primary.ClipSize		= -1
SWEP.Primary.DefaultClip	= -1
SWEP.Primary.Automatic		= true
SWEP.Primary.Delay = 1.25
SWEP.Primary.Ammo		= "none"
SWEP.Secondary.ClipSize		= -1
SWEP.Secondary.DefaultClip	= -1
SWEP.Secondary.Automatic	= true
SWEP.Secondary.Ammo		= "none"
SWEP.Secondary.Delay = 5

SWEP.IsEquipment = true

function SWEP:PrimaryAttack()
   self.Weapon:SetNextPrimaryFire( CurTime() + self.Primary.Delay )

   self.Owner:LagCompensation(true)

   local spos = self.Owner:GetShootPos() - Vector(0,0, 5)
   local sdest = spos + (self.Owner:GetAimVector() * 55)

   local tr = util.TraceLine({start=spos, endpos=sdest, filter=self.Owner, mask=MASK_SHOT_HULL})

   local hitEnt = tr.Entity

   -- effects
   if ValidEntity(hitEnt) then
      self.Weapon:SendWeaponAnim( ACT_VM_HITCENTER )

      local edata = EffectData()
      edata:SetStart(spos)
      edata:SetOrigin(tr.HitPos)
      edata:SetNormal(tr.Normal)
--      edata:SetDamageType(DMG_SLASH)
      edata:SetEntity(hitEnt)

      if hitEnt:IsPlayer() or hitEnt:GetClass() == "prop_ragdoll" then
         util.Effect("BloodImpact", edata)

         --self.Owner:FireBullets({Num=1, Src=spos, Dir=self.Owner:GetAimVector(), Spread=Vector(0,0,0), Tracer=0, Force=1, Damage=0})
      end
   else
      self.Weapon:SendWeaponAnim( ACT_VM_MISSCENTER )
   end

   if SERVER then
      self.Owner:SetAnimation( PLAYER_ATTACK1 )
   end


   if SERVER and tr.Hit and tr.HitNonWorld and ValidEntity(hitEnt) then

      if hitEnt:IsPlayer() then

         local dmg = DamageInfo()
         dmg:SetDamage(200)
         dmg:SetAttacker(self.Owner)
         dmg:SetInflictor(self.Weapon)
         dmg:SetDamageForce(self.Owner:GetAimVector() * 1500)
         dmg:SetDamagePosition(self.Owner:GetPos())
         dmg:SetDamageType(DMG_SLASH)


         -- create knife effect creation fn
         local bone = tr.PhysicsBone
         local pos = tr.HitPos
         local norm = tr.Normal
         local ang = Angle(-28,0,0) + norm:Angle()
         ang:RotateAroundAxis(ang:Right(), -90)
         pos = pos - (ang:Forward() * 7)

         local ignore = self.Owner

         hitEnt.effect_fn = function(rag)

                               -- we might find a better location
                               local rtr = util.TraceLine({start=pos, endpos=pos + norm * 40, filter=ignore, mask=MASK_SHOT_HULL})

                               if ValidEntity(rtr.Entity) and rtr.Entity == rag then
                                  bone = rtr.PhysicsBone
                                  pos = rtr.HitPos
                                  ang = Angle(-28,0,0) + rtr.Normal:Angle()
                                  ang:RotateAroundAxis(ang:Right(), -90)
                                  pos = pos - (ang:Forward() * 10)
                               end

                               local knife = ents.Create("prop_physics")
                               knife:SetModel("models/weapons/w_knife_t.mdl")
                               knife:SetPos(pos)
                               knife:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
                               knife:SetAngles(ang)
                               knife:Spawn()

                               knife:SetSolid(SOLID_NONE)

                               constraint.Weld(rag, knife, bone, 0, 0, true)
                            end


         hitEnt:DispatchTraceAttack(dmg, spos + (self.Owner:GetAimVector() * 3), sdest)

         -- hitEnt appears to die right there, so we could theoretically get to
         -- the ragdoll in here...

         self:Remove()      
      end
   end

   self.Owner:LagCompensation(false)
end

function SWEP:SecondaryAttack()
   -- throw?
end