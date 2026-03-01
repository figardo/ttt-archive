
---- voicechat popup and radio commands

RADIO = {}
RADIO.Show = false

RADIO.StoredTarget = {nick="", t=0}

-- [key] -> command
RADIO.Commands = {
   {cmd="yes", text="Yes.", format=false},
   {cmd="no", text="No.", format=false},
   {cmd="help", text="Help!", format=false},
   {cmd="imwith", text="I'm with %s.", format=true},
   {cmd="see", text="I see %s.", format=true},
   {cmd="traitor", text="%s is the traitor!", format=true}
   -- watch commas when adding more
};

local radioframe = nil

function RADIO:ShowRadioCommands(state)
   if not state then
      if radioframe and radioframe:IsValid() then
         radioframe:Remove()
         radioframe = nil

         -- don't capture keys
         self.Show = false
      end
   else
      local client = LocalPlayer()
      if not ValidEntity(client) then return end

      if not radioframe then
         
         local w, h = 200, 300

         radioframe = vgui.Create("DForm")
         radioframe:SetName("Quickchat keys")
         radioframe:SetSize(w, h)
         radioframe:SetMouseInputEnabled(false)
         radioframe:SetKeyboardInputEnabled(false)

         radioframe:CenterVertical()

         -- ASS
         radioframe.ForceResize = function(s)
                                     local w = 0
                                     for k,v in pairs(s.Items) do
                                        if v.Left:GetWide() > w then
                                           w = v.Left:GetWide()
                                        end
                                     end
                                     s:SetWide(w + 20)
                                  end

         for key, command in pairs(self.Commands) do
            local dlabel = vgui.Create("DLabel", radioframe)
            local txt = key  .. ": " .. command.text
            if command.format then
               dlabel:SetText(string.format(txt, "nobody"))
            else
               dlabel:SetText(txt)
            end
            dlabel:SetFont("TabLarge")
            dlabel:SizeToContents()

            if command.format then
               dlabel.nick = "nobody"
               dlabel.txt = txt
               dlabel.Think = function(s)
                                 if s.nick != RADIO:GetTarget() then
                                    s:SetText(string.format(s.txt, RADIO:GetTarget()))
                                    s:SizeToContents()
                                    radioframe:ForceResize()
                                 end
                              end
            end

            radioframe:AddItem(dlabel)
         end

         radioframe:ForceResize()
      end

      radioframe:MakePopup()

      -- grabs input on init(), which happens in makepopup
      radioframe:SetMouseInputEnabled(false)
      radioframe:SetKeyboardInputEnabled(false)

      -- capture slot keys while we're open
      self.Show = true

      timer.Create("radiocmdshow", 3, 1, RADIO.ShowRadioCommands, self, false)
   end
end

function RADIO:SendCommand(slotidx)
   local c = self.Commands[slotidx]
   if c then
      RunConsoleCommand("ttt_radio", c.cmd)

      self:ShowRadioCommands(false)
   end
end

function RADIO:GetTarget()
   local client = LocalPlayer()
   if ValidEntity(client) then

      local trace = client:GetEyeTraceNoCursor()
      if trace.Hit and trace.HitNonWorld then
         if ValidEntity(trace.Entity) and trace.Entity:IsPlayer() then
            return trace.Entity:Nick()
         end
      end

      local stored = self.StoredTarget
      if stored.nick != "" and stored.t > (CurTime() - 3) then
         return stored.nick
      end
   end
   return "nobody"
end

local function StoreTarget()
   if not ValidEntity(LocalPlayer()) then return end
   local trace = LocalPlayer():GetEyeTraceNoCursor()
  
   if not trace or (not trace.Hit) or (not trace.HitNonWorld) then return end

   if trace.Entity:IsPlayer() then
      RADIO.StoredTarget.nick = trace.Entity:Nick()
   elseif trace.Entity:GetClass() == "prop_ragdoll" and trace.Entity:GetNWString("nick") != "" then

      if DetectiveMode() and not trace.Entity:GetNWBool("found", false) then
         RADIO.StoredTarget.nick = "an unidentified corpse"
      else
         RADIO.StoredTarget.nick = trace.Entity:GetNWString("nick") .. "'s corpse"
      end
   else
      -- store nothing and leave time alone
      return
   end

   RADIO.StoredTarget.t = CurTime()
end
hook.Add("Tick", "TTTStoreTarget", StoreTarget)

-- Radio commands are a console cmd instead of directly sent from RADIO, because
-- this way players can bind keys to them
local lastradio = 0
local function RadioCommand(ply, cmd, arg)
   if not ValidEntity(ply) or #arg != 1 then 
      print("ttt_radio failed, too many arguments?")
      return
   end

   if lastradio > (CurTime() - 0.5) then return end

   local type = arg[1]
   local text = ""
   local target = RADIO:GetTarget()

   if type == "yes" then
      text = "Yes."
   elseif type == "no" then
      text = "No."
   elseif type == "help" then
      text = "Help!"
   elseif type == "imwith" then
      text = "I'm with " .. target .. "."
   elseif type == "see" then
      text = "I see " .. target .. "."
   elseif type == "traitor" then
      if target == "nobody" then target = "Nobody" end
      text = target .. " is the traitor!"
   else
      print("ttt_radio failed, argument not valid radiocommand")
      return
   end

   lastradio = CurTime()

   RunConsoleCommand("say", text)
end

local function RadioComplete(cmd, arg)
   local c = {}
   for k, cmd in pairs(RADIO.Commands) do
      table.insert(c, cmd.cmd)
   end
   return c
end
concommand.Add("ttt_radio", RadioCommand, RadioComplete)

local MutedState = nil

-- voice popups, copied from base gamemode and modified

local PlayerVoicePanels = {}

function GM:PlayerStartVoice( ply )
    if (!IsValid( g_VoicePanelList ) ) then return end
    
    -- There'd be an exta one if voice_loopback is on, so remove it.
    GAMEMODE:PlayerEndVoice( ply )

    local pnl = vgui.Create( "VoiceNotify" )
    pnl:Setup( ply )

    local client = LocalPlayer()
    if not ValidEntity(client) then return end

    if client:IsActiveTraitor() then
       if ply == client and not client.traitor_gvoice and client:IsActiveTraitor() then
          pnl.Color = Color(210, 0, 0, 255)
       elseif ply.traitorvoice then
          pnl.Color = Color(200, 0, 0, 255)
       end
    end
    
    g_VoicePanelList:AddItem( pnl )
    
    PlayerVoicePanels[ ply ] = pnl
end

local function ReceiveVoiceState(um)
   local idx = um:ReadShort()
   local state = um:ReadBool()

   -- prevent glitching due to chat starting/ending across round boundary
   if GAMEMODE.round_state != ROUND_ACTIVE then return end
   if not ValidEntity(LocalPlayer()) or not LocalPlayer():IsActiveTraitor() then return end

   local ply = player.GetByID(idx)
   if ValidEntity(ply) then
      ply.traitorvoice = state
   end
end
usermessage.Hook("tvo", ReceiveVoiceState)

local function VoiceClean()
    for k, v in pairs( PlayerVoicePanels ) do
        if ( !IsValid( v ) ) then
            GAMEMODE:PlayerEndVoice( v )
        end
    end
end
timer.Create( "VoiceClean", 10, 0, VoiceClean )


function GM:PlayerEndVoice( ply )
    if ( IsValid( PlayerVoicePanels[ ply ] ) ) then
        g_VoicePanelList:RemoveItem( PlayerVoicePanels[ ply ] )
        PlayerVoicePanels[ ply ]:Remove()
        PlayerVoicePanels[ ply ] = nil
    end
end


local function CreateVoiceVGUI()
    g_VoicePanelList = vgui.Create( "DPanelList" )

    g_VoicePanelList:ParentToHUD()
    
    g_VoicePanelList:SetPos( ScrW() - 250, 100 )
    g_VoicePanelList:SetSize( 200, ScrH() - 200 )
    
    g_VoicePanelList:SetDrawBackground( false )
    g_VoicePanelList:SetSpacing( 8 )
    g_VoicePanelList:SetBottomUp( true )

    MutedState = vgui.Create("DLabel")
    MutedState:SetPos(ScrW() - 200, ScrH() - 50)
    MutedState:SetSize(200, 50)
    MutedState:SetFont("Trebuchet19")
    MutedState:SetText("")
    MutedState:SetTextColor(Color(240, 240, 240, 250))
    MutedState:SetVisible(false)
end
hook.Add( "InitPostEntity", "CreateVoiceVGUI", CreateVoiceVGUI )

MUTE_NONE = 0
MUTE_TERROR = TEAM_TERROR
MUTE_SPEC = TEAM_SPEC

local MuteStates = {MUTE_NONE, MUTE_TERROR, MUTE_SPEC}

local MuteText = {
   [MUTE_NONE] = "",
   [MUTE_TERROR] = "LIVING PLAYERS MUTED",
   [MUTE_SPEC] = "SPECTATORS MUTED"
};

function SetMuteState(state)
   if MutedState then
      MutedState:SetText(MuteText[state])
      MutedState:SetVisible(state != MUTE_NONE)
   end
end

local mute_state = MUTE_NONE
function CycleMuteState(force_state)
   mute_state = force_state or next(MuteText, mute_state)

   if not mute_state then mute_state = MUTE_NONE end

   SetMuteState(mute_state)

   return mute_state
end
