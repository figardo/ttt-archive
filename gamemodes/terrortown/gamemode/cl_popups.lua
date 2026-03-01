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


---- Traitor equipment menu

-- stick to around 35 chars per description line
local equipicons = {
   -- body armor
   { id=EQUIP_ARMOR,
     type="Passive effect",
     model="models/player/t_phoenix.mdl",
     name="Body Armor",
     desc="Reduces bullet damage by 20% when\nhit in torso."
   },

   -- c4
   {  id="weapon_ttt_c4",
      type="Weapon",
      model="models/weapons/w_c4_planted.mdl",
      name="C4",
      desc="Powerful timed explosive. Use bomb\nafter planting to arm it."
   },

   -- flare
   {  id="weapon_ttt_flaregun",
      type="Weapon",
      model="models/weapons/w_357.mdl",
      name="Flare gun",
      desc="Can be used to burn corpses so that\nthey are never found. Limited ammo."
   },

   -- knife
   {  id="weapon_ttt_knife",
      type="Weapon",
      model="models/weapons/w_knife_t.mdl",
      name="Knife",
      desc="Kills instantly and without a sound, but\nonly once.\n"
   },


   -- Silenced pistol
   {  id="weapon_ttt_sipistol",
      type="Weapon",
      model="models/weapons/w_pist_usp.mdl",
      name="Silenced Pistol",
      desc="Low-noise handgun, uses normal pistol\nammo."
   }
};

function TraitorMenuPopup()
   local ply = LocalPlayer()
   if not ply or not ply.is_traitor or not GAMEMODE.round_state == ROUND_ACTIVE then
      return 
   end

   local has_ordered = ply.cl_has_ordered

   local dframe = vgui.Create("DFrame")
   local w, h = 450, 300
   dframe:SetSize(w, h)
   dframe:Center()
   dframe:SetTitle("Traitor Menu")
   dframe:SetVisible(true)
   dframe:ShowCloseButton(true)
   dframe:SetMouseInputEnabled(true)
   dframe:SetDeleteOnClose(true)

   local m = 5

   local dsheet = vgui.Create("DPropertySheet", dframe)
   dsheet:SetPos(0,0)
   dsheet:StretchToParent(m,m + 25,m,m)
   local padding = dsheet:GetPadding()

   local dequip = vgui.Create("DPanel", dsheet)
   dequip:SetPaintBackground(false)
   dequip:StretchToParent(padding,padding,padding,padding)
   
   -- Determine if we already have equipment
   local owned_id = nil
   if ply.cl_equipment_item and ply.cl_equipment_item != EQUIP_NONE then
      if tonumber(ply.cl_equipment_item) then
         -- Body armor etc
         owned_id = ply.cl_equipment_item
      end
   else
      -- Weapon
      for _, wep in pairs(ply:GetWeapons()) do
         if ValidEntity(wep) and wep.IsEquipment then
            owned_id = wep:GetClass()
         end
      end
   end

   -- Stick to one value for no equipment
   if owned_id == EQUIP_NONE then
      owned_id = nil
   end


   local dlist = vgui.Create("DPanelSelect", dequip)
   dlist:SetPos(0,0)
   dlist:SetSize(90, 230)
   dlist:EnableVerticalScrollbar(true)
   dlist:EnableHorizontal(false)
   dlist:SetPadding(5)
   
   local to_select = nil
   for k, item in pairs(equipicons) do
      local sicon = vgui.Create("SpawnIcon", dlist)
      sicon:SetModel(item.model)
      sicon.item = item

      local tip = string.upper(item.name) .. ": " .. item.type .. ". " .. item.desc

      sicon:SetTooltip(tip)
      
      if owned_id then
         if item.id != owned_id then
            sicon:SetAlpha(100)
         else
            to_select = sicon
         end
      elseif has_ordered then
         sicon:SetAlpha(100)
      end

      dlist:AddPanel(sicon)
   end

   local dih = 200
   local diw = w - 90 - m*5
   local dinfobg = vgui.Create("DPanel", dequip)
   dinfobg:SetPaintBackground(false)
--   dinfobg:SetColor(Color(50, 50, 50, 255))
   dinfobg:SetSize(diw, dih)
   dinfobg:SetPos(90 + m, 0)

   local dinfo = vgui.Create("DForm", dinfobg)
   dinfo:SetName("Item specifications")
   dinfo:SetPos(0,0)
   dinfo:SetSize(diw, 100)
--   dinfo:StretchToParent(0,0,0,m)

   local di_name = vgui.Create("DLabel", dinfo)
   di_name:SetText("Name:")

   local di_type = vgui.Create("DLabel", dinfo)
   di_type:SetText("Type:")

   local di_desc = vgui.Create("DLabel", dinfo)
   di_desc:SetText("Description:")

   local dfields = {}
   for _, k in pairs({"name", "type", "desc"}) do
      dfields[k] = vgui.Create("DLabel", dinfo)
      dfields[k]:SetFont("TabLarge")
      dfields[k]:SetContentAlignment( 7 )
   end
   
   dinfo:AddItem(di_name, dfields.name)
   dinfo:AddItem(di_type, dfields.type)
   dinfo:AddItem(di_desc, dfields.desc)

   dinfo:SizeToContents()

   local iw, ih = dinfo:GetSize()

   local dhelp = vgui.Create("DForm", dinfobg)
   dhelp:SetName("WARNING")
   dhelp:SetPos(0, ih + m)
   dhelp:SetSize(diw, dih - ih - m*2)

   local dhelptext = vgui.Create("DLabel", dhelp)
   dhelptext:SetPos(0,0)
   dhelptext:SetText("You can only spawn one piece of equipment per round!\nYou can only carry a single piece of special equipment at any\ntime, whether you spawned it or found it.\nTo get rid of your carried equipment, press Destroy Carried.")
   dhelptext:SizeToContents()

   dhelp:AddItem(dhelptext)
   dhelp:SizeToContents()

   local bw, bh = 100, 25
   local dconfirm = vgui.Create("DButton", dequip)
   dconfirm:SetPos(90 + m, dih + m)
   dconfirm:SetSize(bw, bh)
   dconfirm:SetDisabled(true)
   dconfirm:SetText("Give Equipment")
--   dconfirm:SetTooltip("Gives you the equipment you selected. Can only be used ONCE!")

   local bw, bh = 100, 25
   local ddestroy = vgui.Create("DButton", dequip)
   ddestroy:SetPos(212, dih + m)
   ddestroy:SetSize(bw, bh)
   ddestroy:SetDisabled(owned_id == nil)
   ddestroy:SetText("Destroy Carried")
--   ddestroy:SetTooltip("PERMANENTLY destroys any special equipment you are currently carrying.")
   

   local dcancel = vgui.Create("DButton", dequip)
   dcancel:SetPos(w - m*4 - bw, dih + m)
   dcancel:SetSize(bw, bh)
   dcancel:SetDisabled(false)
   dcancel:SetText("Cancel")
   dcancel.DoClick = function() dframe:Close() end

   dsheet:AddSheet("Special Equipment", dequip, "gui/silkicons/bomb", false, false, "Traitor equipment menu")


   -- couple panelselect with info
   dlist.OnActivePanelChanged = function(self, _, new)
                                   for k,v in pairs(new.item) do
                                      if dfields[k] then
                                         dfields[k]:SetText(v)
                                         dfields[k]:SizeToContents()
                                      end
                                   end

                                   local cfd = (owned_id != nil or has_ordered)
                                   dconfirm:SetDisabled(cfd)
                                end

   -- select first
   dlist:SelectPanel(to_select or dlist:GetItems()[1])

   -- prep confirm action
   dconfirm.DoClick = function()
                         local pnl = dlist.SelectedPanel
                         if not pnl or not pnl.item then return end
                         local choice = pnl.item
                         RunConsoleCommand("ttt_order_equipment", choice.id)
                         dframe:Close()
                      end

   ddestroy.DoClick = function()
                         RunConsoleCommand("ttt_destroy_equipment")
                         dframe:Close()
                      end

   dframe:MakePopup()
end

concommand.Add("ttt_cl_traitorpopup", TraitorMenuPopup)

local function OpenTraitorMenu()
   if GAMEMODE.round_state == ROUND_ACTIVE and not LocalPlayer().is_traitor then 
      return
   elseif GAMEMODE.round_state == ROUND_POST then
      CLSCORE:Reopen()
      return
   end

   -- could call directly but this is a bit more futureproof
   RunConsoleCommand("ttt_cl_traitorpopup")

   return true
end
hook.Add("OnContextMenuOpen", "TTTOpenTraitorMenu", OpenTraitorMenu)

local function ReceiveEquipment(um)
   local ply = LocalPlayer()
   if not ValidEntity(ply) then return end

   ply.cl_equipment_item = um:ReadShort()
end
usermessage.Hook("equipment", ReceiveEquipment)

local function BasicKeyHandler(pnl, kc)
   -- passthrough F5
   if kc == KEY_F5 then
      RunConsoleCommand("jpeg")
   elseif kc == KEY_SPACE or kc == KEY_ENTER then
      pnl:Close()
   end
end

-- "From his body you can tell XXX"
local function DmgToText(d)
   if util.HasDamageBit(d, DMG_CRUSH) then
      return "the impact of a heavy object killed him"
   elseif util.HasDamageBit(d, DMG_BULLET) then
      return "he was shot to death"
   elseif util.HasDamageBit(d, DMG_FALL) then
      return "he fell to his death"
   elseif util.HasDamageBit(d, DMG_BLAST) then
      return "an explosion caused his end"
   elseif util.HasDamageBit(d, DMG_CLUB) then
      return "he was clubbed to death like a baby seal"
   elseif util.HasDamageBit(d, DMG_DROWN) then
      return "he drowned"
   elseif util.HasDamageBit(d, DMG_SLASH) then
      return "he was stabbed"
   elseif util.HasDamageBit(d, DMG_BURN) or util.HasDamageBit(d, DMG_DIRECT) then
      return "he burned to death"
--   elseif util.HasDamageBit(d, DMG_SHOCK) then
--      return "he was electrocuted"
--   elseif util.HasDamageBit(d, DMG_VEHICLE) then
--      return "he was run over"
   else
      return "he was hurt, but not what killed him"
   end
end

-- Info type to icon mapping

-- Some icons have different appearances based on the data value. These have a
-- separate table inside the TypeToMat table.

-- Those that have a lot of possible data values are defined separately, either
-- as a function or a table.

local function DmgToMat(d)
   if util.HasDamageBit(d, DMG_BULLET) then
      return "bullet"
   elseif util.HasDamageBit(d, DMG_CRUSH) then
      return "rock"
   elseif util.HasDamageBit(d, DMG_BLAST) then
      return "splode"
   elseif util.HasDamageBit(d, DMG_FALL) then
      return "fall"
   else
      return "skull"
   end
end

local WepToMat = {
   [AMMO_PISTOL]="pistol",
   [AMMO_MAC10]="mac",
   [AMMO_SHOTGUN]="shotgun",
   [AMMO_RIFLE]="scout",
   [AMMO_DEAGLE]="deagle",
   [AMMO_CROWBAR]="cbar",
   [AMMO_SIPISTOL]="silenced",
   [AMMO_C4]="c4",
   [AMMO_KNIFE]="knife",
   [AMMO_FLARE]="flare"
}

local TypeToMat = {
   nick="id",
   words="halp",
   eq= {[EQUIP_ARMOR]="armor"},
   traitor={[true]="traitor", [false]="inno"},
   code="code",
   dmg=DmgToMat,
   wep=WepToMat,
   head="head",
   dtime="time",
   kills="list"
};

-- Accessor for better fail handling
local function IconForInfoType(t, data)
   local base = "VGUI/ttt/icon_"
   local mat = TypeToMat[t]

   if type(mat) == "table" then
      mat = mat[data]
   elseif type(mat) == "function" then
      mat = mat(data)
   end

   if not mat then
      mat = TypeToMat["nick"]
   end

   return base .. mat
end

local function PreprocSearch(raw)
   local search = {}
   for t, d in pairs(raw) do
      search[t] = {img=nil, text="", p=10}

      if t == "nick" then
         search[t].text = "This is the body of " .. d .. "."
         search[t].p = 1
         search[t].nick = d
      elseif t == "traitor" then
         if d then
            search[t].text = "This person was a traitor!"
         else
            search[t].text = "This person was an innocent terrorist."
         end

         search[t].p = 2
      elseif t == "words" then
         if d != "" then
            search[t].text = "Something tells you some of this person's last words were: \"" .. d .. "--.\""
         end
      elseif t == "eq" then
         if d == EQUIP_ARMOR then
            search[t].text = "He was wearing nonstandard body armor."
         end
      elseif t == "code" then
         if d != "" then
            search[t].text="In a pocket you find a note with the bomb code '".. d .. "' on it."
         end
      elseif t == "dmg" then
         search[t].text = "From his wounds you can tell " .. DmgToText(d) .. "."
      elseif t == "wep" then
         local wep = EnumToWep(d)
         if wep then
            search[t].text = "It appears a " .. wep .. " was used to kill him."
         end
      elseif t == "head" then
         if d then
            search[t].text = "The fatal wound was a headshot."
         end
      elseif t == "dtime" then
         if d != 0 then
            search[t].text = "He died roughly " .. string.FormattedTime(d, "%02i:%02i") .. " ago."
         end
      elseif t == "kills" then
         local num = table.Count(d)
         if num == 1 then
            local vic = Entity(d[1])
            if ValidEntity(vic) and vic:IsPlayer() then
               search[t].text = "You find a list of kills that confirms the death of " .. vic:Nick() .. "."
            end
         elseif num > 1 then
            local txt = "You find a list of kills that confirms the deaths of "

            local nicks = {}
            for k, idx in pairs(d) do
               local vic = Entity(idx)
               if ValidEntity(vic) and vic:IsPlayer() then
                  table.insert(nicks, vic:Nick())
               end
            end

            local last = #nicks
            txt = txt .. table.concat(nicks, ", ", 1, last - 1) .. " and " .. nicks[last]

            search[t].text = txt .. "."
         end
      else
         -- Not matching a type, so don't display
         search[t] = nil
         ErrorNoHalt("Body search preproc got unknown type: " .. t)
      end

      -- anything matching a type but not given a text should be removed
      if search[t] and search[t].text == "" then
         search[t] = nil
      end

      -- if there's still something here, we'll be showing it, so find an icon
      if search[t] then
         search[t].img = IconForInfoType(t, d)
      end
   end

   return search
end


-- Returns a function meant to override OnActivePanelChanged, which modifies
-- dactive and dtext based on the search information that is associated with the
-- newly selected panel
local function SearchInfoController(search, dactive, dtext)
   return function(s, pold, pnew)
             local t = pnew.info_type
             local data = search[t]
             if not data then 
                ErrorNoHalt("Search: data not found", t, data)
                return
             end

             dtext:SetText(data.text)
             dactive:SetImage(data.img)
          end
end

function ShowSearchScreen(search_raw)
   local client = LocalPlayer()
   if not ValidEntity(client) then return end

   local m = 8
   local bw, bh = 75, 25
   local w, h = 410, 260

   local rw, rh = (w - m*2), (h - 25 - m*2)
   local rx, ry = 0, 0

   local rows = 1
   local listw, listh = rw, (64 * rows + 6)
   local listx, listy = rx, ry

   ry = ry + listh + m
   rx = m

   local descw, desch = rw - m*2, 80
   local descx, descy = rx, ry

   ry = ry + desch + m

   local butx, buty = rx, ry

   local dframe = vgui.Create("DFrame")
   dframe:SetSize(w, h)
   dframe:Center()
   dframe:SetTitle("Body Search Results")
   dframe:SetVisible(true)
   dframe:ShowCloseButton(true)
   dframe:SetMouseInputEnabled(true)
   dframe:SetKeyboardInputEnabled(true)
   dframe:SetDeleteOnClose(true)

   dframe.OnKeyCodePressed = BasicKeyHandler

   local dcont = vgui.Create("DPanel", dframe)
   dcont:SetSize(rw, rh)
   dcont:SetPos(m, 25 + m)
   
   local dlist = vgui.Create("DPanelSelect", dcont)
   dlist:SetPos(listx, listy)
   dlist:SetSize(listw, listh)
   dlist:EnableHorizontal(true)
   dlist:SetSpacing(1)
   dlist:SetPadding(2)

   if dlist.VBar then 
      dlist.VBar:Remove()
      dlist.VBar = nil
   end

   local dscroll = vgui.Create("DHorizontalScroller", dlist)
   dscroll:StretchToParent(3,3,3,3)

--   local ddesc = vgui.Create("DColouredBox", dcont)
   local ddesc = vgui.Create("DForm", dcont)
   ddesc:SetName("Information")
   ddesc:SetPos(descx, descy)
   ddesc:SetSize(descw, desch)
   ddesc:SetPadding(10)

   local dactive = vgui.Create("DImage", ddesc)
--   dactive:SetKeepAspect(true)
   dactive:SetImage("VGUI/ttt/icon_id")


   local dtext = vgui.Create("DLabel", ddesc)
--   dtext:SetPos(m*2 + 64, m)
   dtext:SetSize(descw - 120, desch - m*2)
   dtext:SetContentAlignment(4)
   dtext:SetText("Placeholder")
   dtext:SetWrap(true)
   
   ddesc:AddItem(dactive, dtext)
   

   local dconfirm = vgui.Create("DButton", dcont)
   dconfirm:SetPos(m, rh - bh - (m/2))
   dconfirm:SetSize(bw, bh)
   dconfirm:SetText("Close")
   dconfirm:CenterHorizontal()
   dconfirm.DoClick = function() dframe:Close() end

   -- Finalize search data, prune stuff that won't be shown etc
   -- search is a table of tables that have an img and text key
   local search = PreprocSearch(search_raw)

   -- Install info controller that will link up the icons to the text etc
   dlist.OnActivePanelChanged = SearchInfoController(search, dactive, dtext)

   -- Create table of SimpleIcons, each standing for a piece of search
   -- information.
   local start_icon = nil
   for t, info in SortedPairsByMemberValue(search, "p") do
      local ic = nil
      if t == "nick" then
         local name = info.nick
         local avply = nil
         for k, ply in pairs(player.GetAll()) do
            if not avply and ValidEntity(ply) and ply:Nick() == name then
               avply = ply
            end
         end

         ic = vgui.Create("SimpleIconAvatar", dlist)
         ic:SetPlayer(avply)

         start_icon = ic
      else
         ic = vgui.Create("SimpleIcon", dlist)
      end

      ic:SetIconSize(64)
      ic:SetIcon(info.img)

      ic.info_type = t

      dlist:AddPanel(ic)
      dscroll:AddPanel(ic)
   end

   dlist:SelectPanel(start_icon)

   dframe:MakePopup()
end

local function ReceiveRagdollSearch(um)
   local search = {}
   search.nick = um:ReadString()
   search.eq = um:ReadChar()
   search.traitor = um:ReadBool()
   search.code = um:ReadString()
   search.dmg = um:ReadLong()
   search.wep = um:ReadChar()
   search.head = um:ReadBool()
   search.dtime = um:ReadShort()
   search.words = um:ReadString()

   local num_kills = um:ReadChar()
   if num_kills > 0 then
      search.kills = {}
      for i=1,num_kills do
         table.insert(search.kills, um:ReadShort())
      end
   else
      search.kills = nil
   end

   ShowSearchScreen(search)
   
end
usermessage.Hook("ragsearch", ReceiveRagdollSearch)