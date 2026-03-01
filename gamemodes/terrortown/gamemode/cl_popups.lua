-- Some popup window stuff

---- Round start

local function GetTraitorText()
   local cl_traitor_ids = LocalPlayer().traitor_ids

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

local function GetDetectiveText()
   return "You are a Loyalist! Terrorist HQ has given you extra resources to root out the traitors.\nUse them to help the innocent survive, but be careful: the traitors will be looking to take you down first!\n\nPress the Context Menu key (default C) to receive your equipment!"
end

local startshowtime = CreateConVar("ttt_startpopup_duration", "17", FCVAR_ARCHIVE)
-- shows info about goal and fellow traitors (if any)
function RoundStartPopup()
   -- based on Derma_Message

   if startshowtime:GetInt() <= 0 then return end

   if not LocalPlayer() then return end

   local dframe = vgui.Create( "Panel" )
   dframe:SetDrawOnTop( true )
   dframe:SetMouseInputEnabled(false)
   dframe:SetKeyboardInputEnabled(false)

   local color = Color(0,0,0, 200)
   dframe.Paint = function(s)
                     draw.RoundedBox(8, 0, 0, s:GetWide(), s:GetTall(), color)
                  end


   local text = nil
   if LocalPlayer():GetTraitor() then
      text = GetTraitorText()
   elseif LocalPlayer():GetDetective() then
      text = GetDetectiveText()
   else
      text = GetInnocentText()
   end

   local dtext = vgui.Create( "DLabel", dframe )
   dtext:SetFont("TabLarge")
   dtext:SetText(text)
   dtext:SizeToContents()
   dtext:SetContentAlignment( 5 )
   dtext:SetTextColor( color_white )
     
   local w, h = dtext:GetSize()
   local m = 10

   dtext:SetPos(m,m)

   dframe:SetSize( w + m*2, h + m*2 )
   dframe:Center()

   dframe:AlignBottom( 10 )

   timer.Simple(startshowtime:GetInt(), function() dframe:Remove() end)
end
concommand.Add("ttt_cl_startpopup", RoundStartPopup)


