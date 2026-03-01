
---- Carry weapon SWEP
---- Loosely based on "Super Gravity Gun" SWEP by LuaPineapple

if (SERVER) then
	AddCSLuaFile("shared.lua")
	SWEP.HoldType			= "pistol"
end

if (CLIENT) then
   SWEP.PrintName	    = "Magneto-stick"
   SWEP.Instructions = "Pick things up with this."
   SWEP.Slot			= 4
   SWEP.SlotPos			= 1
   SWEP.IconLetter		= "k"
   
   --SWEP.ViewModelFOV = 54
end

SWEP.Base = "weapon_tttbase"
SWEP.Spawnable			= true
SWEP.AdminSpawnable		= true
SWEP.ViewModel			= "models/weapons/v_stunbaton.mdl"
SWEP.WorldModel			= "models/weapons/w_stunbaton.mdl"
SWEP.Weight			= 50
SWEP.AutoSwitchTo		= false
SWEP.AutoSwitchFrom		= false
SWEP.DrawCrosshair		= false
SWEP.ViewModelFlip		= false
SWEP.Primary.ClipSize		= -1
SWEP.Primary.DefaultClip	= -1
SWEP.Primary.Automatic		= false
SWEP.Primary.Ammo		= "none"
SWEP.Primary.Delay = 0.5

SWEP.Secondary.ClipSize		= -1
SWEP.Secondary.DefaultClip	= -1
SWEP.Secondary.Automatic	= true
SWEP.Secondary.Ammo		= "none"
SWEP.Secondary.Delay = 0.5

SWEP.AllowDelete = false

SWEP.EntHolding = nil
SWEP.CarryHack = nil
SWEP.Constr = nil

function SWEP:reset()
   if ValidEntity(self.CarryHack) then
      self.CarryHack:Remove()
   end

   if ValidEntity(self.Constr) then
      self.Constr:Remove()
   end

   self.EntHolding = nil
   self.CarryHack = nil
   self.Constr = nil
end

function SWEP:CheckValidity()
   if not ValidEntity(self.EntHolding) or not ValidEntity(self.CarryHack) or not ValidEntity(self.Constr) then
      self:reset()
      return false
   else
      return true
   end   
end

function SWEP:Think()
   if SERVER then
      if not self:CheckValidity() then return end

      self.CarryHack:SetPos(self.Owner:EyePos() + self.Owner:GetAimVector() * 70)
      self.CarryHack:SetAngles(self.Owner:GetAngles())
--      self.CarryHack:PointAtEntity(self.Owner)
   end
end

function SWEP:PrimaryAttack()
   self:DoAttack(false)
end

function SWEP:SecondaryAttack()
   self:DoAttack(true)
end

function SWEP:DoAttack(pickup)
   self.Weapon:SetNextPrimaryFire( CurTime() + self.Primary.Delay )
   self.Weapon:SetNextSecondaryFire( CurTime() + self.Secondary.Delay )
   
   if ValidEntity(self.EntHolding) then
      self.Weapon:SendWeaponAnim( ACT_VM_MISSCENTER )
      self:Drop()
      return
   end

   local trace = self.Owner:GetEyeTrace()
   if ValidEntity(trace.Entity) then
      if not ValidEntity(trace.Entity:GetPhysicsObject()) then
         self.Weapon:SendWeaponAnim( ACT_VM_MISSCENTER )
		 return
      end

      if pickup then
         if (self.Owner:EyePos() - trace.Entity:GetPos()):Length() < 100 and trace.Entity:GetPhysicsObject():GetMass() < 45 then
            self:Pickup()
            self.Weapon:SendWeaponAnim( ACT_VM_HITCENTER )
            return
         end
      else
         local trace = self.Owner:GetEyeTrace()
         if trace.Entity and trace.Entity:IsValid() then
            local phys = trace.Entity:GetPhysicsObject()
            phys:ApplyForceCenter(self.Owner:GetAimVector() * 5000)
         end
      end
   end

   self.Weapon:SendWeaponAnim( ACT_VM_MISSCENTER )
end

-- Perform a pickup
function SWEP:Pickup()
   if CLIENT or ValidEntity(self.EntHolding) then return end


   local ply = self.Owner
   local trace = ply:GetEyeTrace()
   self.EntHolding = trace.Entity

   if ValidEntity(self.EntHolding) then

--      local entphys = self.EntHolding:GetPhysicsObject()
--      if ValidEntity(entphys) then

--         self.CarryHack = ents.Create("ttt_carry_handler")
         self.CarryHack = ents.Create("prop_physics")
         if ValidEntity(self.CarryHack) then
            self.CarryHack:SetPos(self.EntHolding:GetPos())
            self.CarryHack:SetModel("models/weapons/w_bugbait.mdl")
            self.CarryHack:SetHealth(999)
            self.CarryHack:SetOwner(ply)
            self.CarryHack:SetCollisionGroup(COLLISION_GROUP_NONE)
            self.CarryHack:SetNoDraw(true)
--         self.CarryHack:SetParent(ply)
--            self.CarryHack.Carried = self.EntHolding
            self.CarryHack:Spawn()
--            self.CarryHack:Activate()
--            self.CarryHack:StartMotionController()

            self.EntHolding:SetOwner(ply)

            local phys = self.CarryHack:GetPhysicsObject()
            if ValidEntity(phys) then
               phys:SetMass(9999)
               phys:SetDamping(0, 1000)
            end

            local bone = math.Clamp(trace.PhysicsBone, 0, 1)
            self.Constr = constraint.Weld(self.CarryHack, self.EntHolding, 0, bone, 0, true)
         end
--      end
   end

end

-- Drop it
function SWEP:Drop()
   if not self:CheckValidity() then return end

   if SERVER then
      self.Constr:Remove()
      self.CarryHack:Remove()
      
      local phys = self.EntHolding:GetPhysicsObject()
      if ValidEntity(phys) then
         phys:EnableCollisions(true)
         phys:EnableGravity(true)
         phys:EnableDrag(true)
         phys:EnableMotion(true)
         phys:Wake()
         phys:ApplyForceCenter(self.Owner:GetAimVector() * 500)
      end

      self.EntHolding:SetOwner(nil)
   end

   self:reset()
end

function SWEP:OnRemove()
   self:reset()
end

function SWEP:Deploy()
   self:reset()
   return self.BaseClass:Deploy()
end

function SWEP:Holster()
   self:Drop()
   return self.BaseClass:Holster()
end


function SWEP:ShouldDropOnDie()
	return false
end

function SWEP:OnDrop()
	self:Remove()
end

function SWEP:GetClass()
	return "weapon_zm_carry"
end
