---- Shared corpsey stuff

CORPSE = CORPSE or {}

-- Manual datatable indexing
CORPSE.dti = {
   BOOL_FOUND = 0,
   
   ENT_PLAYER = 0,

   INT_CREDITS = 0
};

local dti = CORPSE.dti
--- networked data abstraction
function CORPSE.GetFound(rag, default)
   --return rag:GetNWBool("found", default)
   return rag:GetDTBool(dti.BOOL_FOUND)
end

function CORPSE.GetPlayerNick(rag, default)
   --return rag:GetNWString("nick", default)
   local ply = rag:GetDTEntity(dti.ENT_PLAYER)
   if IsValid(ply) then
      return ply:Nick()
   else
      return rag:GetNWString("nick", default)
   end
end

function CORPSE.GetCredits(rag, default)
   --return rag:GetNWInt("credits", default)
   return rag:GetDTInt(dti.INT_CREDITS)
end


