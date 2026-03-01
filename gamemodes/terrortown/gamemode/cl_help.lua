---- Help screen

HELPSCRN = {}

function HELPSCRN:Show()
   
   local dframe = vgui.Create("DFrame")
   local w, h = 600, 500
   dframe:SetSize(w, h)
   dframe:Center()
   dframe:SetTitle("TTT Help")
   dframe:SetVisible(true)
   dframe:ShowCloseButton(true)
   dframe:SetMouseInputEnabled(true)

   local margin = 20
--   local bg = vgui.Create("DColouredBox", dframe)
--   bg:SetColor(Color(50, 50, 50, 255))
--   bg:SetPos(margin, margin)
--   bg:SetSize(w - margin*2, h - margin*2)

   local dbut = vgui.Create("DButton", dframe)
   local bw, bh = 50, 25
   dbut:SetSize(bw, bh)
   dbut:SetPos(w - bw - margin, h - bh - margin/2)
   dbut:SetText("Close")
   dbut.DoClick = function() dframe:Close() end

   local html = vgui.Create("HTML", dframe)
   html:SetPos(margin, margin + 10)
   html:SetSize(w - margin*2, h - margin*2 - 10 - bh)
   html:SetHTML(file.Read("../gamemodes/terrortown/help/index.html"))

   dframe:MakePopup()
end


function ShowTTTHelp(ply, cmd, args)
   if ply == LocalPlayer() then -- should always be the case, but hey
      HELPSCRN:Show()
   end
end
concommand.Add("ttt_helpscreen", ShowTTTHelp)