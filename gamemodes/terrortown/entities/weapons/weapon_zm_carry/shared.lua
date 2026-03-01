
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
   self.EntHolding = nil
   self.CarryHack = nil
   self.Constr = nil
end

function SWEP:Think()
   if self.EntHolding == nil or self.CarryHack == nil then return end

   if not self.EntHolding:IsValid() or not self.CarryHack:IsValid() then
      self:reset()
      return
   end

   if SERVER then
      self.CarryHack:SetPos(self.Owner:EyePos() + self.Owner:GetAimVector() * 70)
      self.CarryHack:PointAtEntity(self.Owner)
   end
end

-- Throw what we're holding or push things
function SWEP:PrimaryAttack()
   self.Weapon:SetNextPrimaryFire( CurTime() + self.Primary.Delay )
   self.Weapon:SetNextSecondaryFire( CurTime() + self.Secondary.Delay )
   
   if SERVER then
      if self.EntHolding != nil and self.EntHolding:IsValid() then
         self:Launch()
         self.Secondary.Automatic = true
         return
      end

      local trace = self.Owner:GetEyeTrace()
      if trace.Entity and trace.Entity:IsValid() then
         local phys = trace.Entity:GetPhysicsObject()
         phys:ApplyForceCenter(self.Owner:GetAimVector() * 3000)
      end
   end
   
   self.Weapon:SendWeaponAnim( ACT_VM_MISSCENTER )
end

-- Drop what we're holding or see if we can pick stuff up
function SWEP:SecondaryAttack()
   self.Weapon:SetNextSecondaryFire( CurTime() + self.Secondary.Delay )
   
   if self.EntHolding != nil then
      self.Weapon:SendWeaponAnim( ACT_VM_MISSCENTER )
      self:Drop()
      return
   end

   local trace = self.Owner:GetEyeTrace()
   if trace.Entity and trace.Entity:IsValid() then
      if not trace.Entity:GetPhysicsObject():IsValid() then
         self.Weapon:SendWeaponAnim( ACT_VM_MISSCENTER )
		 return
      end

      if (self.Owner:EyePos() - trace.Entity:GetPos()):Length() < 100 and trace.Entity:GetPhysicsObject():GetMass() < 45 then
         self:Pickup()
		 self.Weapon:SendWeaponAnim( ACT_VM_HITCENTER )
	     return
      end
   end
   self.Weapon:SendWeaponAnim( ACT_VM_MISSCENTER )
end

-- Perform a pickup
function SWEP:Pickup()
   if self.EntHolding != nil then return end

   local trace = self.Owner:GetEyeTrace()
   self.EntHolding = trace.Entity
   self.CarryHack = ents.Create("prop_physics")
   self.CarryHack:SetPos(trace.Entity:GetPos())
   self.CarryHack:SetModel("models/props/cs_italy/orange.mdl")
   self.CarryHack:SetHealth(999)
   self.CarryHack:Spawn()
   self.CarryHack:SetCollisionGroup(COLLISION_GROUP_NONE)
   self.CarryHack:SetNoDraw(true)
   if self.CarryHack:GetPhysicsObject() then
      self.CarryHack:GetPhysicsObject():SetMass(9999)
   end

   local bone = math.Clamp(trace.PhysicsBone, 0, 1)
--   self.Constr = constraint.Ballsocket(self.CarryHack, trace.Entity, 0, bone, trace.HitNormal, 0, 0, 1)
   self.Constr = constraint.Weld(self.CarryHack, trace.Entity, 0, bone, 0, true)
   
   self.EntHolding:SetOwner(self.Owner)
end

-- Drop it
function SWEP:Drop()
   if not ValidEntity(self.EntHolding) or not ValidEntity(self.Constr) or not ValidEntity(self.CarryHack) then
      self:reset()
      return
   end

   if SERVER then
      self.Constr:Remove()
      self.CarryHack:Remove()
      
      self.EntHolding:SetCollisionGroup(COLLISION_GROUP_INTERACTIVE)
      local phys = self.EntHolding:GetPhysicsObject()
      phys:EnableCollisions(true)
      phys:EnableGravity(true)
      phys:EnableDrag(true)
      phys:EnableMotion(true)
      phys:Wake()
      phys:ApplyForceCenter(self.Owner:GetAimVector() * 500)
      
	  self.EntHolding:SetOwner(nil)
   end

   self:reset()
end

-- Throw it
function SWEP:Launch()
   if not ValidEntity(self.EntHolding) or not ValidEntity(self.Constr) or not ValidEntity(self.CarryHack) then
      self:reset()
      return
   end

   if SERVER then
      self.Constr:Remove()
      self.CarryHack:Remove()

      self.EntHolding:SetCollisionGroup(COLLISION_GROUP_INTERACTIVE)
      local phys = self.EntHolding:GetPhysicsObject()
      phys:EnableCollisions(true)
      phys:EnableGravity(true)
      phys:EnableDrag(true)
      phys:EnableMotion(true)
      phys:Wake()
      phys:ApplyForceCenter(self.Owner:GetAimVector() * 5000)
   end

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
