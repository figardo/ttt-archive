-- Some popup windows

---- Round start

local function GetTraitorText()
   local numtraitors = table.Count(cl_traitor_ids)
   local text = "You are a TRAITOR!"

   if numtraitors > 1 then
      text = text .. " Work with fellow traitors to kill all others to win.\n"
      local w = string.len(text)

      text = text .. "But take care, or your treason may be discovered...\n\n"
      text = text .. "These are your comrades:\n"
      
      -- somehow, doing GetByID here did not always return a proper player
      -- probably something related to Lua tables being SHIT
      for k, ply in pairs(player.GetAll()) do
         local pidx = ply:EntIndex()
         if ply != LocalPlayer() and table.HasValue(cl_traitor_ids, pidx) then
            local nick = ply:Nick()
            local nw = string.len(nick)

            local spacing = 42
            
            text = text .. string.rep(" ", spacing) .. nick  .. "\n"
         end
      end
   else
      text = text .. " You have no fellow traitors this round.\n\nKill all others to win!"
   end

   text = text .. "\n\nPress the Context Menu key (default C) to receive special equipment!"

   return text
end

local function GetInnocentText()
   local text = "You are an innocent Terrorist! But there are traitors around...\n"
   text = text .. "Who can you trust, and who is out to fill you with bullets?\n\n"

   text = text .. "Watch your back and work with your comrades to get out of this alive!"

   return text
end

local startshowtime = CreateConVar("ttt_startpopup_duration", "15", FCVAR_ARCHIVE)
-- shows info about goal and fellow traitors (if any)
function RoundStartPopup()
   -- based on Derma_Message

   -- TODO: if traitor list is not in yet and we are
   -- traitor, then retry every second for a few times until it is?

   if not LocalPlayer() then return end

   local Window = vgui.Create( "DFrame" )
   Window:SetTitle( "A New Round Begins!" )
   Window:SetDraggable( false )
   Window:ShowCloseButton( false )
   Window:SetBackgroundBlur( false )
   Window:SetDrawOnTop( true )
   Window:SetMouseInputEnabled(false)
   
   local InnerPanel = vgui.Create( "DPanel", Window )
   InnerPanel:SetPaintBackground(false)

   local bg = vgui.Create("DColouredBox", InnerPanel)
   bg:SetColor(Color(50, 50, 50, 255))
   bg:SetPos(0,0)

   local text = nil
   if LocalPlayer().is_traitor then
      text = GetTraitorText()
   else
      text = GetInnocentText()
   end

   local Text = vgui.Create( "DLabel", InnerPanel )
   Text:SetText(text)
   Text:SizeToContents()
   Text:SetContentAlignment( 5 )
--   Text:SetTextColor( color_white )
     
   local w, h = Text:GetSize()
   
   Window:SetSize( w + 50, h + 50 )
   Window:Center()
   
   InnerPanel:StretchToParent( 5, 25, 5, 5 )
   bg:StretchToParent(0,0,0,0)
   
   Text:StretchToParent( 5, 5, 5, 5 )	
   
--   Window:MakePopup()

   Window:AlignBottom( 10 )

--   gui.EnableScreenClicker(false)

   timer.Simple(startshowtime:GetInt(), function() Window:Close() end)
end

concommand.Add("ttt_cl_startpopup", RoundStartPopup)


