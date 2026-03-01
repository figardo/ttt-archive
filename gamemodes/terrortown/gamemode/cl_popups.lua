-- Some popup windows

local function GetTraitorText()
   local numtraitors = table.Count(cl_traitor_ids)
   local text = "You are a TRAITOR!"

   if numtraitors > 1 then
      text = text .. " Work with fellow traitors to kill all others to win.\n"
      local w = string.len(text)

      text = text .. "But take care, or your treason may be discovered...\n\n"
      text = text .. "These are your comrades:\n"
      
      for k, i in pairs(cl_traitor_ids) do
         local ply = player.GetByID(cl_traitor_ids[i])
         if ValidEntity(ply) and ply != LocalPlayer() then
            local nick = ply:Nick()
            local nw = string.len(nick)

--            local spacing = math.Round((w - nw) / 2) + 10
            local spacing = 42

            text = text .. string.rep(" ", spacing) .. nick  .. "\n"
         end
      end
   else
      text = text .. " You have no fellow traitors this round.\n\nKill all others to win!"
   end

   return text
end

local function GetInnocentText()
   local text = "You are an innocent Terrorist! But there are traitors around...\n"
   text = text .. "Who can you trust, and who is out to fill you with bullets?\n\n"

   text = text .. "Watch your back and work with your comrades to get out of this alive!"

   return text
end

-- shows info about goal and fellow traitors (if any)
function RoundStartPopup()
   -- based on Derma_Message

   if not LocalPlayer() then return end

   local Window = vgui.Create( "DFrame" )
   Window:SetTitle( "A New Round Begins!" )
   Window:SetDraggable( false )
   Window:ShowCloseButton( false )
   Window:SetBackgroundBlur( false )
   Window:SetDrawOnTop( true )
   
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
     

   local ButtonPanel = vgui.Create( "DPanel", Window )
   ButtonPanel:SetTall( 30 )
   
   local Button = vgui.Create( "DButton", ButtonPanel )
   Button:SetText( "OK" )
   Button:SizeToContents()
   Button:SetTall( 20 )
   Button:SetWide( Button:GetWide() + 50 )
   Button:SetPos( 5, 5 )
   Button.DoClick = function() 
                       Window:Close() 
                       gui.EnableScreenClicker(false)
                    end
   
   ButtonPanel:SetWide( Button:GetWide() + 10 )
   
   local w, h = Text:GetSize()
   
   Window:SetSize( w + 50, h + 25 + 45 + 10 )
   Window:Center()
   
   InnerPanel:StretchToParent( 5, 25, 5, 45 )
   bg:StretchToParent(0,0,0,0)
   
   Text:StretchToParent( 5, 5, 5, 5 )	
   
   ButtonPanel:CenterHorizontal()
   ButtonPanel:AlignBottom( 8 )
   
   Window:MakePopup()
   Window:DoModal()

   gui.EnableScreenClicker(true)
end

concommand.Add("ttt_cl_startpopup", RoundStartPopup)
