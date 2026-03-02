
if SERVER then
   AddCSLuaFile("shared.lua")
end

ENT.Type = "anim"
ENT.Base = "base_anim"

ENT.Model = Model("models/ttt/deerstalker.mdl")

function ENT:Initialize()
   self:SetModel(self.Model)

   self:SetNoDraw(false)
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

   -- broken
   --if SERVER and IsValid(self:GetParent()) then
      -- eyes attachment differs in position for eg the arctic model
      --self:Fire("SetParentAttachment", "eyes", 0)

      -- plain broken in gmod
      --self:AddEffects(EF_BONEMERGE | EF_BONEMERGE_FASTCULL | EF_PARENT_ANIMATES)

   --end

   if CLIENT and IsValid(self:GetParent()) then
      self:InitAdjustments(self:GetParent())
   end
end

if CLIENT then

   -- adjustment is a nice word for "horrible hack", needed because some models
   -- have big hair or weird heads
   local adjustments = {
      ["leet.mdl"]  = {pos= Vector(1.5,0,1), ang= Angle(-15,0,0)},
      ["guerilla.mdl"] = {pos = Vector(0,0,0), ang = Angle(-5,0,0)},
      
      -- no one uses these but they all have similar helmets anyway
      ["riot.mdl"]    = {pos = Vector(0,0,2.5), ang = Angle(0,0,0)},
      ["urban.mdl"]   = {pos = Vector(0,0,2.5), ang = Angle(0,0,0)},
      ["gasmask.mdl"] = {pos = Vector(0,0,2.5), ang = Angle(0,0,0)},
      ["swat.mdl"]    = {pos = Vector(0,0,2.5), ang = Angle(0,0,0)},

      ["hostage"]     = {pos = Vector(0,0,-1.5), ang = Angle(-5,0,0)},

      -- hl2 models seem to have smaller heads
      ["monk.mdl"]    = {pos = Vector(0,0,-1), ang = Angle(-5,0,0)},
      ["group01"]     = {pos = Vector(0,0,-1.5), ang = Angle(-5,0,0)},
      -- doing these even though no map uses them, my perfectionism enjoys it
      ["kleiner.mdl"] = {pos = Vector(0,0,-2), ang = Angle(-10,0,0)},
      ["eli.mdl"]     = {pos = Vector(0,0,-2), ang = Angle(-10,0,0)},
      ["breen.mdl"]   = {pos = Vector(0,0,-2.5), ang = Angle(-10,0,0)},

      -- okay now it's getting silly
      ["combine_soldier.mdl"]      = {pos = Vector(-1,0,0), ang = Angle(-10,0,0)},
      ["combine_super_soldier.mdl"]= {pos = Vector(-1,0,-1), ang = Angle(-20,0,0)},
   };
   
   function ENT:InitAdjustments(ply)
      -- matching on part of the model path will be sufficient for matching big
      -- groups that need a common adjustment such as hl2 npcs
      local path = string.Explode("/", ply:GetModel())
      if #path == 1 then path = string.Explode("\\", path) end

      local adj = nil
      if path[3] then
         adj = adjustments[string.lower(path[3])]
      end
      
      if adj then
         self.PosAdjust = adj.pos
         self.AngAdjust = adj.ang
      else
         self.PosAdjust = Vector(0,0,0)
         self.AngAdjust = Angle(0,0,0)
      end
   end

   function ENT:Draw()
      -- because bonemerge is broken, we essentially do it manually here using
      -- plain SetPos stuff, made possible by positioning the hat model such
      -- that the head1 bone is at its origin
      local ply = self:GetParent()
      if IsValid(ply) then
         local bone = ply:LookupBone("ValveBiped.Bip01_Head1")
         if bone then
            local pos, ang = ply:GetBonePosition(bone)
            self:SetPos(pos + self.PosAdjust)
            self:SetAngles(ang + self.AngAdjust)
         end
      end

      if ply != LocalPlayer() then
         self:DrawModel()
      end
   end
end

if SERVER then
   function ENT:Drop()
      local ply = self:GetParent()

      ply.hat = nil
      self:SetParent(nil)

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
