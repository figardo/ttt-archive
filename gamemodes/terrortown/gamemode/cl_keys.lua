-- Key overrides for TTT specific keyboard functions

local function SendWeaponDrop()
   RunConsoleCommand("ttt_dropweapon")

   -- Turn off weapon switch display if you had it open while dropping, to avoid
   -- inconsistencies.
   WSWITCH:Disable()
end
hook.Add("OnSpawnMenuOpen", "TTTSendWeaponDrop", SendWeaponDrop) 

local function TTTWeaponSwitchCmds(ply, bind, pressed)
   if bind == "invnext" and pressed then
      WSWITCH:SelectNext()
      return true
   elseif bind == "invprev" and pressed then
      WSWITCH:SelectPrev()
      return true
   elseif bind == "+attack" then
      if WSWITCH.Show then
         WSWITCH:ConfirmSelection()
         return true
      end
   elseif string.find(bind, "slot") and pressed then
      local idx = tonumber(string.sub(bind, 5, -1))

      -- if radiomenu is open, override weapon select
      if RADIO.Show then
         RADIO:SendCommand(idx)
      else
         WSWITCH:SelectSlot(idx)
      end
      return true
   elseif string.find(bind, "zoom") and pressed then
      -- open or close radio
      RADIO:ShowRadioCommands(not RADIO.Show)
      return true
   end
end
hook.Add("PlayerBindPress", "TTTWeaponSwitchCmds", TTTWeaponSwitchCmds)


