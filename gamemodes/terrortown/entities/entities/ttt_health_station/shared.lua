---- Health dispenser

if SERVER then AddCSLuaFile("shared.lua") end

ENT.Type = "anim"
ENT.Model = Model("models/props/cs_office/microwave.mdl")

ENT.CanUseKey = true
ENT.CanHavePrints = true
ENT.MaxHeal = 25

AccessorFuncDT(ENT, "StoredHealth", "StoredHealth")

function ENT:SetupDataTables()
   self:DTVar("Int", 0, "StoredHealth")
end

function ENT:Initialize()
   self.Entity:SetModel(self.Model)

   self.Entity:PhysicsInit(SOLID_VPHYSICS)
   self.Entity:SetMoveType(MOVETYPE_VPHYSICS)
   self.Entity:SetSolid(SOLID_VPHYSICS)
   self.Entity:SetCollisionGroup(COLLISION_GROUP_NONE)
   if SERVER then
      self.Entity:SetMaxHealth(200)

      local phys = self.Entity:GetPhysicsObject()
      if IsValid(phys) then
         phys:SetMass(40)
      end
   end
   self.Entity:SetHealth(200)

   self.Entity:SetColor(180, 180, 255, 255)

   self:SetStoredHealth(200)

   self.fingerprints = {}
end

function ENT:UseOverride(activator)
   if ValidEntity(activator) and activator:IsPlayer() and activator:IsActive() then
      self:GiveHealth(activator)
   end
end

function ENT:TakeFromStorage(amount)
   self:SetStoredHealth(math.max(0, self:GetStoredHealth() - amount))
   return amount
end

local healsound = Sound("items/medshot4.wav")
local failsound = Sound("items/medshotno1.wav")
function ENT:GiveHealth(ply)
   if self:GetStoredHealth() > 0 then
      local dmg = ply:GetMaxHealth() - ply:Health()
      if dmg > 0 then
         -- constant clamping, no risks
         local healed = self:TakeFromStorage(math.min(self.MaxHeal, dmg))
         local new = math.min(ply:GetMaxHealth(), ply:Health() + healed)
         
         ply:SetHealth(new)

         self:EmitSound(healsound)

         if not table.HasValue(self.fingerprints, ply) then
            table.insert(self.fingerprints, ply)
         end
      else
         ply:ChatPrint("Your health is full.")
         self:EmitSound(failsound)
      end
   else
      ply:ChatPrint("The health station is empty!")
      self:EmitSound(failsound)
   end
end

-- traditional equipment destruction effects
local zapsound = Sound("npc/assassin/ball_zap1.wav")
function ENT:OnTakeDamage(dmginfo)
   self:TakePhysicsDamage(dmginfo)

   self:SetHealth(self:Health() - dmginfo:GetDamage())
   if self:Health() < 0 then
      self:Remove()

      local effect = EffectData()
      effect:SetOrigin(self:GetPos())
      util.Effect("cball_explode", effect)
      WorldSound(zapsound, self:GetPos())

      if IsValid(self:GetOwner()) then
         TraitorMsg(self:GetOwner(), "YOUR HEALTH STATION HAS BEEN DESTROYED!")
      end
   end
end

if CLIENT then
   local nextflash = 0
   function ENT:Think()
      if nextflash < CurTime() then
         local dlight = CLIENT and DynamicLight(self:EntIndex())
         if dlight then
            dlight.Pos = self:GetPos()
            dlight.r = 0
            dlight.g = 0
            dlight.b = 255
            dlight.Brightness = 1
            dlight.Size = 100
            dlight.Decay = 120
            dlight.DieTime = CurTime() + 0.3
         end

         nextflash = CurTime() + 3
      end
   end
end

