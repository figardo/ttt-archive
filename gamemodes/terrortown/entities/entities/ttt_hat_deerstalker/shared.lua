
if SERVER then
   AddCSLuaFile("shared.lua")
end

ENT.Type = "anim"
ENT.Base = "base_anim"

ENT.Model = Model("models/ttt/deerstalker.mdl")

AccessorFuncDT(ENT, "worn", "BeingWorn")

function ENT:SetupDataTables()
   self:DTVar("Bool", 0, "worn")
end

function ENT:Initialize()
   self:SetBeingWorn(true)

   self:SetModel(self.Model)

   self:SetNoDraw(true)
   self:DrawShadow(false)

   self:PhysicsInit(SOLID_VPHYSICS)
   self:SetMoveType(MOVETYPE_VPHYSICS)
   self:SetSolid(SOLID_VPHYSICS)
   self:SetCollisionGroup(COLLISION_GROUP_DEBRIS)

   if SERVER then
      local phys = self:GetPhysicsObject()
      if IsValid(phys) then
         phys:SetMass(10)
      end
   end

   if CLIENT then
      self.Wearer = self:GetParent()

      self.HatObj = ents.Create("prop_physics")
      if not IsValid(self.HatObj) then return end
      self.HatObj:SetModel(self.Model)
      self.HatObj:SetParent(self:GetParent())
      self.HatObj:Spawn()
      
      self.HatObj:AddEffects(EF_BONEMERGE | EF_BONEMERGE_FASTCULL | EF_PARENT_ANIMATES)

   end
end

if CLIENT then
   function ENT:Think()
      if (not self:GetBeingWorn()) or (not IsValid(self.Wearer)) or (not self.Wearer:IsTerror()) then
         if IsValid(self.HatObj) then
            self.HatObj:Remove()

            self.HatObj = nil
         end
      end
   end

   function ENT:OnRemove()
      if IsValid(self.HatObj) then
         self.HatObj:Remove()
      end
   end
end

if SERVER then
   function ENT:OnRemove()
      self:SetBeingWorn(false)
   end
   
   function ENT:Drop()
      local ply = self:GetParent()

      ply.hat = nil
      self:SetParent(nil)

      self:SetBeingWorn(false)

      self:SetNoDraw(false)
      self:SetSolid(SOLID_VPHYSICS)

      -- position at head
      if IsValid(ply) then
         local bone = ply:LookupBone("ValveBiped.Bip01_Head1")
         if bone then
            local pos, ang = ply:GetBonePosition(bone)
            self:SetPos(pos)
            self:SetAngles(ang)
         else
            local pos = ply:GetPos()
            pos.z = pos.z + 68

            self:SetPos(pos)            
         end
      end

      -- physics push
      local phys = self:GetPhysicsObject()
      if IsValid(phys) then
         if IsValid(ply) then
            phys:SetVelocityInstantaneous(ply:GetVelocity())
         end

         phys:ApplyForceCenter(Vector(0, 0, 1200))
         phys:Wake()
      end
   end

   local function TestHat(ply, cmd, args)
      if server_settings.Bool("sv_cheats", 0) then
         local hat = ents.Create("ttt_hat_deerstalker")

         hat:SetPos(ply:GetPos() + Vector(0,0,70))
         hat:SetAngles(ply:GetAngles())

         hat:SetParent(ply)

         ply.hat = hat

         hat:Spawn()
      end
   end
   concommand.Add("ttt_debug_testhat", TestHat)
end
