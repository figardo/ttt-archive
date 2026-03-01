
ENT.Type = "point"
ENT.Base = "base_point"

function ENT:KeyValue(k, v)
   if k == "cbar_doors" then
      MsgN("ttt_map_settings: crowbar door unlocking = " .. v)
      local opens = v == "1"
      GAMEMODE.crowbar_unlocks[OPEN_DOOR] = opens
      GAMEMODE.crowbar_unlocks[OPEN_ROT] = opens
   elseif k == "cbar_buttons" then
      MsgN("ttt_map_settings: crowbar button unlocking = " .. v)
      GAMEMODE.crowbar_unlocks[OPEN_BUT] = v == "1"
   elseif k == "cbar_other" then 
      MsgN("ttt_map_settings: crowbar movelinear unlocking = " .. v)
      GAMEMODE.crowbar_unlocks[OPEN_NOTOGGLE] = v == "1"
   elseif k == "plymodel" and v != "" then -- can ignore if empty
      if util.IsValidModel(v) then
         util.PrecacheModel(v)
         GAMEMODE.force_plymodel = v

         MsgN("ttt_map_settings: set player model to be " .. v)
      else
         MsgN("ttt_map_settings: FAILED to set player model due to invalid path: " .. v)
      end
   end
end

function ENT:AcceptInput(name, activator, caller, data)
   if name == "SetPlayerModels" then
      local mdlname = tostring(data)

      if not mdlname then
         ErrorNoHalt("ttt_map_settings: Invalid parameter to SetPlayerModels input!\n")
         return false
      elseif not util.IsValidModel(mdlname) then
         ErrorNoHalt("ttt_map_settings: Invalid model given: " .. mdlname .. "\n")
         return false
      end

      GAMEMODE.force_plymodel = Model(mdlname)

      MsgN("ttt_map_settings: input set player model to be " .. mdlname)

      return true
   end
end

