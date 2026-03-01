---- Help screen

--include("cl_help_text.lua")

local help = {}

help.main = file.Read("../help/ttt/full.txt")
help.quick = {}

for i=1,5 do
   help.quick[i] = file.Read("../help/ttt/quick" .. i .. ".txt")
end

HELPSCRN = {}

function HELPSCRN:Show()
   local margin = 15
   
   local dframe = vgui.Create("DFrame")
   local w, h = 620, 470
   dframe:SetSize(w, h)
   dframe:Center()
   dframe:SetTitle("Help and Settings")
   dframe:ShowCloseButton(true)

   local dbut = vgui.Create("DButton", dframe)
   local bw, bh = 50, 25
   dbut:SetSize(bw, bh)
   dbut:SetPos(w - bw - margin, h - bh - margin/2)
   dbut:SetText("Close")
   dbut.DoClick = function() dframe:Close() end


   local dtabs = vgui.Create("DPropertySheet", dframe)
   dtabs:SetPos(margin, margin * 2)
   dtabs:SetSize(w - margin*2, h - margin*3 - bh)

   local padding = dtabs:GetPadding()

   local dstart = vgui.Create("DPanel", dtabs)
   dstart:StretchToParent(padding,padding,padding,padding)
   dstart:SetPaintBackground(false)
   
   dtabs:AddSheet("Start", dstart, "gui/silkicons/page", false, false, "Pick what to do")

   padding = padding * 2

   local tutparent = vgui.Create("DPanel", dtabs)
   tutparent:SetPaintBackground(false)
   tutparent:StretchToParent(0, 0, 0, 0)

   CreateTutorial(tutparent)

   dtabs:AddSheet("Tutorial", tutparent, "gui/silkicons/add", false, false, "How TTT works, in 5 steps")

   local html = vgui.Create("HTML", dframe)
   html:StretchToParent(padding,padding,padding,padding)
   html:SetHTML(help.main or "Help not found")

   dtabs:AddSheet("Help", html, "gui/silkicons/plugin", false, false, "Full help")

   local dsettings = vgui.Create("Panel", dtabs)
   dsettings:StretchToParent(0,0,padding,0)   

   local dgui = vgui.Create("DForm", dsettings)
   dgui:StretchToParent(padding,padding,padding,padding)
   dgui:SetName("Interface settings")

   dgui:CheckBox("Show voicechat indicators in the top-left", "ttt_voicechat_topleft")

   dgui:NumSlider("Start of round popup duration", "ttt_startpopup_duration", 0, 60, 0)

   dgui:PerformLayout()

   local gw, gh = dgui:GetSize()

   local dplay = vgui.Create("DForm", dsettings)
   dplay:SetPos(padding, gh + padding)
   dplay:SetName("Gameplay settings")

   dplay:CheckBox("Spectate-only mode (always stay spectator)", "ttt_spectator_mode")
   
   dplay:CopyWidth(dgui)

   dtabs:AddSheet("Settings", dsettings, "gui/silkicons/wrench", false, false, "Client-side settings")

   local dform_ttt = vgui.Create("DForm", dstart)
   dform_ttt:StretchToParent(padding,padding,padding,padding)
   dform_ttt:SetName("Trouble in Terrorist Town")

   local dtohelp = vgui.Create("DButton", dform_ttt)
   dtohelp:SetFont("Trebuchet22")
   dtohelp:SetText("Show the quick guide")
   dtohelp:SizeToContents()
   dtohelp:SetSize(dtohelp:GetWide() + margin * 2, dtohelp:GetTall() + margin * 2)
   dtohelp:SetPos(margin, 100)
   dtohelp:CenterHorizontal()

   -- The derma button that wasn't, because it wanted a bigger font.
   dtohelp.ApplySchemeSettings = function() end

   -- aargh why doesn't AddSheet return a reference to the sheet
   local helpsheet = nil
   if dtabs.Items then
      for k,v in pairs(dtabs.Items) do
         if v.Panel == tutparent then helpsheet = v.Tab end
      end
   end

   if helpsheet then
      dtohelp.DoClick = function(s) dtabs:SetActiveTab(helpsheet) end
   else
      dtohelp:SetEnabled(false)
   end

   dform_ttt:AddItem(dtohelp)

   dform_ttt:PerformLayout()

   local top = dform_ttt:GetTall() + padding * 2

   local dform_fretta = vgui.Create("DForm", dstart)
   dform_fretta:SetName("Fretta")
   dform_fretta:StretchToParent(padding,padding,padding,padding)
   dform_fretta:SetPos(padding, top)

   local dmodevote = vgui.Create("DButton", dform_fretta)
   dmodevote:SetFont("Trebuchet22")
   dmodevote:SetText("Vote to change the Fretta gamemode")
   dmodevote:SizeToContents()
   dmodevote:SetSize(dmodevote:GetWide() + margin * 2, dmodevote:GetTall() + margin*2)
   dmodevote.ApplySchemeSettings = function() end

   dmodevote.DoClick = function(s)
                          RunConsoleCommand("voteforchange")
                          dframe:Close()
                       end


   local voting = not IsFretta() or LocalPlayer():GetNWBool("WantsVote", false) or GetConVarNumber( "fretta_voting" ) == 0
   dmodevote:SetDisabled(voting)

   if not IsFretta() then dmodevote:SetEnabled(false) end

   dform_fretta:AddItem(dmodevote)
   
   dframe:MakePopup()
end


function ShowTTTHelp(ply, cmd, args)
   if ply == LocalPlayer() then -- should always be the case, but hey
      HELPSCRN:Show()
   end
end
concommand.Add("ttt_helpscreen", ShowTTTHelp)

-- Some spectator mode bookkeeping
CreateConVar("ttt_spectator_mode", "0")

local function SpectateCallback(cv, old, new)
   local num = tonumber(new)
   if num and (num == 0 or num == 1) then
      RunConsoleCommand("ttt_spectate", num)
   end
end
cvars.AddChangeCallback("ttt_spectator_mode", SpectateCallback)


--- Tutorial
include("menu/ProgressBar.lua")

function CreateTutorial(parent)
   local w, h = parent:GetSize()
   local m = 5

   local tut = vgui.Create("HTML", parent)
   tut:StretchToParent(0, 0, 0, 0)
   tut:SetTall(330)
   tut:SetHTML(help.quick[1] or "Not found")
   tut:SetVerticalScrollbarEnabled(false)

   tut.current = 1


   local bw, bh = 100, 30

   local bar = vgui.Create("DProgressBar", parent)
   bar:SetSize(200, bh)
   bar:SetPos(0, 330)
   bar:CenterHorizontal()
   bar:SetMin(1)
   bar:SetMax(5)
   bar:SetValue(1)
   bar:SetColor(Color(0,200,0))

   -- fixing your panels...
   bar.UpdateText = function(s)
                       s.Label:SetText(Format("%i / %i", s.m_iValue, s.m_iMax))
                    end

   bar:UpdateText()


   local bnext = vgui.Create("DButton", parent)
   bnext:SetFont("Trebuchet22")
   bnext:SetSize(bw, bh)
   bnext:SetText("Next")
   bnext:SetPos(w - bw - 10, 330)

   local bprev = vgui.Create("DButton", parent)
   bprev:SetFont("Trebuchet22")
   bprev:SetSize(bw, bh)
   bprev:SetText("Previous")
   bprev:SetPos(0, 330)

   bnext.DoClick = function()
                      if tut.current < 5 then
                         tut.current = tut.current + 1
                         tut:SetHTML(help.quick[tut.current] or "Not found")
                         bar:SetValue(tut.current)
                      end
                   end

   bprev.DoClick = function()
                      if tut.current > 1 then
                         tut.current = tut.current - 1
                         tut:SetHTML(help.quick[tut.current] or "Not found")
                         bar:SetValue(tut.current)
                      end
                   end

   bnext.ApplySchemeSettings = function() end
   bprev.ApplySchemeSettings = function() end
end