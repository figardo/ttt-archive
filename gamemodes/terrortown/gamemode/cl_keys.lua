-- Key overrides for TTT specific keyboard functions

local function SendWeaponDrop()
   RunConsoleCommand("ttt_dropweapon")

   -- Turn off weapon switch display if you had it open while dropping, to avoid
   -- inconsistencies.
   WSWITCH:Disable()
end
hook.Add("OnSpawnMenuOpen", "TTTSendWeaponDrop", SendWeaponDrop) 

local function TTTWeaponSwitchCmds(ply, bind, pressed)
   if not ValidEntity(ply) then return end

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
   elseif bind == "+use" and pressed and ply:IsSpec() then
      RunConsoleCommand("ttt_spec_use")
      return true
   elseif bind == "+walk" and pressed and ply:IsSpec() then
      local m = CycleMuteState()
      RunConsoleCommand("ttt_mute_team", m)
      return true
   elseif bind == "messagemode" and pressed and ply:IsSpec() then
      if GAMEMODE.round_state == ROUND_ACTIVE and DetectiveMode() then
         ply:ChatPrint("HINT: As spectator, use team chat to talk during an active round!")
         return true
      end
   end
end
hook.Add("PlayerBindPress", "TTTWeaponSwitchCmds", TTTWeaponSwitchCmds)

local function Pressed(ply, key)
   if not ValidEntity(ply) or ply != LocalPlayer() then return end

   if key == IN_SPEED and ply:IsActiveTraitor() then
      RunConsoleCommand("tvog", 0) -- just to make sure
      timer.Simple(0.05, RunConsoleCommand, "+voicerecord")
   end
end
hook.Add("KeyPress", "TTTClientKeyPress", Pressed)

local function Released(ply, key)
   if not ValidEntity(ply) or ply != LocalPlayer() then return end

   if key == IN_SPEED and ply:IsActiveTraitor() then
      RunConsoleCommand("-voicerecord")
   end
end
hook.Add("KeyRelease", "TTTClientKeyRelease", Released)

local function StartVoice(ply)
   local client = LocalPlayer()
   if client == ply and client:IsActiveTraitor() then
      if not client:KeyDown(IN_SPEED) and not client:KeyDownLast(IN_SPEED) then
         client.traitor_gvoice = true
         RunConsoleCommand("tvog", 1)
      end
   end
end
hook.Add("PlayerStartVoice", "TTTStartVoice", StartVoice)

local function EndVoice(ply)
   local client = LocalPlayer()
   if client == ply and client:IsActiveTraitor() then
      if not client:KeyDown(IN_SPEED) and not client:KeyDownLast(IN_SPEED) then
         client.traitor_gvoice = false
         RunConsoleCommand("tvog", 0)
--         print("Sending tvog 0")
      end
   end
end
hook.Add("PlayerEndVoice", "TTTEndVoice", EndVoice)


