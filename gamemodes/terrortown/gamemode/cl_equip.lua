---- Traitor equipment menu

-- stick to around 35 chars per description line
local equipicons = {
   -- body armor
   { id=EQUIP_ARMOR,
     type="Passive effect item",
     model="models/player/t_phoenix.mdl",
     name="Body Armor",
     desc="Reduces bullet damage by 20% when\nhit in torso."
   },

   -- radar
   { id=EQUIP_RADAR,
     type="Active use item",
     model="models/props_lab/eyescanner.mdl",
     name="Radar",
     desc="Allows user to scan for life signs.\nUse Radar tab in this menu to scan."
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

   -- phammer
   {  id="weapon_ttt_phammer",
      type="Weapon",
      model="models/Items/combine_rifle_ammo01.mdl",
      name="Poltergeist",
      desc="Plants thumpers on objects to shove\nthem around violently."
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
   },

   -- Identity hider
   {  id=EQUIP_DISGUISE,
      type="Active use item",
      model="models/props/cs_office/projector_remote.mdl",
      name="Disguiser",
      desc="Hides your ID info while on. Toggle in\nDisguise tab or press Numpad Enter."
   },

   -- Teleport
   {  id="weapon_ttt_teleport",
      type="Weapon",
      model="models/props_lab/miniteleport.mdl",
      name="Teleporter",
      desc="Teleport to a previously marked spot.\nLimited use."
   },

   -- Distraction radio
   {  id="weapon_ttt_radio",
      type="Weapon + Active use item",
      model="models/props/cs_office/radio.mdl",
      name="Radio",
      desc="Plays sounds to distract or deceive.\nPlace like C4, then use from Radio tab."
   }
};

local color_bad = Color(220, 60, 60, 255)
local color_good = Color(0, 200, 0, 255)

-- Creates tabel of labels showing the status of ordering prerequisites
local function PreqLabels(form)
   local tbl = {}

   tbl.credits = vgui.Create("DLabel", form)
   tbl.credits:SetToolTip("Every piece of equipment you buy costs 1 credit.")
   tbl.credits.Check = function(s, sel)
                          local credits = (LocalPlayer().cl_credits or 0)
                          return credits > 0, "You have " .. credits .. " credit(s) remaining."
                       end

   tbl.owned = vgui.Create("DLabel", form)
   tbl.owned:SetToolTip("You can only buy things you do not already have.")
   tbl.owned.Check = function(s, sel)
                        local eq = LocalPlayer().cl_equipment_items or {}
                        local item = tonumber(sel.id)
                        if not item and LocalPlayer():HasEquipmentWeapon() then
                           return false, "You are already carrying a special weapon."
                        elseif table.HasValue(eq, item) then
                           return false, "You are already carrying this item."
                        else
                           return true, "You can carry this equipment."
                        end
                     end

   tbl.bought = vgui.Create("DLabel", form)
   tbl.bought:SetToolTip("You can only buy one of each item per round.")
   tbl.bought.Check = function(s, sel)
                         local bought = LocalPlayer().cl_bought or {}
                         if table.HasValue(bought, tostring(sel.id)) then
                            return false, "You have already bought this item this round."
                         else
                            return true, "You have not bought this item yet this round."
                         end
                      end

   for k, pnl in pairs(tbl) do
      pnl:SetFont("TabLarge")
      form:AddItem(pnl)
   end

   return function(selected)
             local allow = true
             for k, pnl in pairs(tbl) do
                local result, text = pnl:Check(selected)
                pnl:SetTextColor(result and color_good or color_bad)
                pnl:SetText(text)

                allow = allow and result
             end
             return allow
          end
end

local eqframe = nil
function TraitorMenuPopup()
   local ply = LocalPlayer()
   if not ply or not ply.is_traitor or not GAMEMODE.round_state == ROUND_ACTIVE then
      return 
   end

   -- Close any existing traitor menu
   if eqframe and ValidPanel(eqframe) then eqframe:Close() end

   local credits = ply.cl_credits or 0
   local can_order = credits > 0

   local dframe = vgui.Create("DFrame")
   local w, h = 500, 300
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
   local owned_ids = table.Copy(ply.cl_equipment_items) or {}

   for _, wep in pairs(ply:GetWeapons()) do
      if ValidEntity(wep) and wep.IsEquipment then
         table.insert(owned_ids, wep:GetClass())
      end
   end

   -- Stick to one value for no equipment
   if #owned_ids == 0 then
      owned_ids = nil
   end


   local dlist = vgui.Create("DPanelSelect", dequip)
   dlist:SetPos(0,0)
   dlist:SetSize(154, 230)
   dlist:EnableVerticalScrollbar(true)
   dlist:EnableHorizontal(true)
   dlist:SetPadding(4)
   
   local to_select = nil
   for k, item in pairs(equipicons) do
      local sicon = vgui.Create("SpawnIcon", dlist)
      sicon:SetModel(item.model)
      sicon.item = item

      local tip = string.upper(item.name) .. ": " .. item.type .. ". " .. item.desc

      sicon:SetTooltip(tip)
      
      if owned_ids then
         -- if we own stuff but it isn't this, darken it
         if table.HasValue(owned_ids, item.id) then
            sicon:SetAlpha(150)

            to_select = sicon
         elseif not can_order then
            sicon:SetAlpha(100)
         end
      end

      dlist:AddPanel(sicon)
   end

   local dlistw = 154

   local dih = 200
   local diw = w - dlistw - m*5
   local dinfobg = vgui.Create("DPanel", dequip)
   dinfobg:SetPaintBackground(false)
--   dinfobg:SetColor(Color(50, 50, 50, 255))
   dinfobg:SetSize(diw, dih)
   dinfobg:SetPos(dlistw + m, 0)

   local dinfo = vgui.Create("DForm", dinfobg)
   dinfo:SetName("Item specifications")
   dinfo:SetPos(0,0)
   dinfo:SetSize(diw, 100)
   dinfo:SetPadding(9)
   dinfo:SetSpacing(3)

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
   dhelp:SetName("Ordering Status")
   dhelp:SetPos(0, ih + m)
   dhelp:SetSize(diw, dih - ih - m*2)
   dhelp:SetSpacing(0)
   dinfo:SetPadding(8)

   local update_preqs = PreqLabels(dhelp)

   dhelp:SizeToContents()

   local bw, bh = 100, 25
   local dconfirm = vgui.Create("DButton", dequip)
   dconfirm:SetPos(dlistw + m, dih + m)
   dconfirm:SetSize(bw, bh)
   dconfirm:SetDisabled(true)
   dconfirm:SetText("Buy Equipment")


   dsheet:AddSheet("Order Equipment", dequip, "gui/silkicons/bomb", false, false, "Traitor equipment menu")

   -- Item control
   if owned_ids then
      if table.HasValue(owned_ids, EQUIP_RADAR) then
         local dradar = CreateRadarMenu(dsheet, dframe)
         dsheet:AddSheet("Radar", dradar, "gui/silkicons/magnifier", false,false, "Radar control")
      end

      if table.HasValue(owned_ids, EQUIP_DISGUISE) then
         local ddisguise = CreateDisguiseMenu(dsheet)
         dsheet:AddSheet("Disguise", ddisguise, "gui/silkicons/user", false,false, "Disguise control")
      end
   end
   
   -- Weapon/item control
   if IsValid(ply.radio) or ply:HasWeapon("weapon_ttt_radio") then
      local dradio = CreateRadioMenu(dsheet)
      dsheet:AddSheet("Radio", dradio, "gui/silkicons/sound", false,false, "Radio control")
   end


   -- couple panelselect with info
   dlist.OnActivePanelChanged = function(self, _, new)
                                   for k,v in pairs(new.item) do
                                      if dfields[k] then
                                         dfields[k]:SetText(v)
                                         dfields[k]:SizeToContents()
                                      end
                                   end

                                   can_order = update_preqs(new.item)

                                   dconfirm:SetDisabled(not can_order)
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

   local dcancel = vgui.Create("DButton", dframe)
   dcancel:SetPos(w - 10 - bw, h - bh - 14)
   dcancel:SetSize(bw, bh)
   dcancel:SetDisabled(false)
   dcancel:SetText("Close")
   dcancel.DoClick = function() dframe:Close() end

   dframe:MakePopup()
   dframe:SetKeyboardInputEnabled(false)

   eqframe = dframe
end

concommand.Add("ttt_cl_traitorpopup", TraitorMenuPopup)

function GM:OnContextMenuOpen()
   local r = GetRoundState()
   if r == ROUND_ACTIVE and not LocalPlayer().is_traitor then 
      return
   elseif r == ROUND_POST or r == ROUND_PREP then
      CLSCORE:Reopen()
      return
   end

   RunConsoleCommand("ttt_cl_traitorpopup")
end

local function ReceiveEquipment(um)
   local ply = LocalPlayer()
   if not ValidEntity(ply) then return end

   ply.cl_equipment_items = {}
   local num = um:ReadChar()
   for i=1,num do
      table.insert(ply.cl_equipment_items, um:ReadChar())
   end
end
usermessage.Hook("equipment", ReceiveEquipment)

local function ReceiveCredits(um)
   local ply = LocalPlayer()
   if not ValidEntity(ply) then return end

   ply.cl_credits = um:ReadChar()
end
usermessage.Hook("credits", ReceiveCredits)

local function ReceiveBought(um)
   local ply = LocalPlayer()
   if not ValidEntity(ply) then return end

   ply.cl_bought = {}
   local num = um:ReadChar()
   for i=1,num do
      table.insert(ply.cl_bought, um:ReadString())
   end   
end
usermessage.Hook("bought", ReceiveBought)

