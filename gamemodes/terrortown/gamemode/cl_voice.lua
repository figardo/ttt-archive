
---- voicechat popup and radio commands

RADIO = {}
RADIO.Show = false

-- [key] -> command
RADIO.Commands = {
   {cmd="yes", text="Yes."},
   {cmd="no", text="No."},
   {cmd="help", text="Help!"},
   {cmd="imwith", text="I'm with <aimed player>."},
   {cmd="see", text="I see <aimed player>."},
   {cmd="traitor", text="<aimed player> is the traitor!"}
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

         --         radioframe = vgui.Create("DFrame")

         radioframe = vgui.Create("DForm")
         radioframe:SetName("Quickchat keys")
         radioframe:StretchToParent(5,5,5,5)
         radioframe:SetSize(w, h)
         --         radioframe:SetDeleteOnClose(true)
         --         radioframe:SetDraggable(false)
         radioframe:SetMouseInputEnabled(false)
         radioframe:SetKeyboardInputEnabled(false)
         --         radioframe:ShowCloseButton(false)

         radioframe:CenterVertical()

         for key, command in pairs(self.Commands) do
            local dlabel = vgui.Create("DLabel", radioframe)
            dlabel:SetText(key .. ": " .. command.text)
            dlabel:SetFont("TabLarge")
            dlabel:SizeToContents()

            radioframe:AddItem(dlabel)
         end

         radioframe:SizeToContents()
         radioframe:SetWide(w)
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

local function GetTarget()
   local client = LocalPlayer()
   if ValidEntity(client) then

      local trace = client:GetEyeTraceNoCursor()
      if trace.Hit and trace.HitNonWorld then
         if ValidEntity(trace.Entity) and trace.Entity:IsPlayer() then
            return trace.Entity:Nick()
         end
      end

   end
   return "nobody"
end

-- Radio commands are a console cmd instead of directly sent from RADIO, because
-- this way players can bind keys to them
local function RadioCommand(ply, cmd, arg)
   if not ValidEntity(ply) or #arg != 1 then 
      print("ttt_radio failed, too many arguments?")
      return
   end

   local type = arg[1]
   local text = ""
   local target = GetTarget()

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
   end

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

-- voice popups, copied from base gamemode and modified

local PlayerVoicePanels = {}

function GM:PlayerStartVoice( ply )
    if (!IsValid( g_VoicePanelList ) ) then return end
    
    -- There'd be an exta one if voice_loopback is on, so remove it.
    GAMEMODE:PlayerEndVoice( ply )

    local pnl = vgui.Create( "VoiceNotify" )
    pnl:Setup( ply )

    if ply:KeyDown(IN_SPEED) and LocalPlayer().is_traitor and hud_round_state == ROUND_ACTIVE then
       pnl.Color = Color(200, 0, 0, 255)
    end
    
    g_VoicePanelList:AddItem( pnl )
    
    PlayerVoicePanels[ ply ] = pnl
end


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
end
hook.Add( "InitPostEntity", "CreateVoiceVGUI", CreateVoiceVGUI )



