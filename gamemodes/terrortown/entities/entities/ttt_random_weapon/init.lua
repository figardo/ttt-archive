---- Dummy ent that just spawns a random TTT weapon and kills itself

ENT.Type = "point"
ENT.Base = "base_point"

function ENT:Initialize()
   local weps = GetSpawnableSWEPS()
   if weps then
      local w = table.Random(weps)
      local ent = ents.Create(w.Classname)
      if IsValid(ent) then
         ent:SetPos(self:GetPos())
         ent:SetAngles(self:GetAngles())
         ent:Spawn()
         ent:PhysWake()
      end

      self:Remove()
   end
end