-- Key overrides for TTT specific keyboard functions

local function SendWeaponDrop()
   RunConsoleCommand("ttt_dropweapon")

   -- Turn off weapon switch display if you had it open while dropping, to avoid
   -- inconsistencies.
   WSWITCH:Disable()
end
hook.Add("OnSpawnMenuOpen", "TTTSendWeaponDrop", SendWeaponDrop) 

local function TTTWeaponSwitchCmds(ply, bind, pressed)
   if bind == "invnext" then
      WSWITCH:SelectNext()
      return true
   elseif bind == "invprev" then
      WSWITCH:SelectPrev()
      return true
   elseif bind == "+attack" then
      if WSWITCH.Show then
         WSWITCH:ConfirmSelection()
         return true
      end
   elseif string.find(bind, "slot") then
      local idx = tonumber(string.sub(bind, 5, -1))
      WSWITCH:SelectSlot(idx)
      return true
   end
end
hook.Add("PlayerBindPress", "TTTWeaponSwitchCmds", TTTWeaponSwitchCmds)


