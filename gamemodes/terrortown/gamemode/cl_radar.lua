-- Traitor radar rendering

RADAR = {}
RADAR.targets = {}
RADAR.enable = false
RADAR.duration = 45
RADAR.endtime = 0

function RADAR:Clear()
   self.enable = false
   self.endtime = CurTime()
end

local indicator = surface.GetTextureID("effects/select_ring")
-- Some radar testing
local function Radar()
   if not RADAR.enable then return end

   surface.SetTexture(indicator)
   surface.SetFont("HudSelectionText")

   local scrpos = Vector(0,0)
   local sz = 32

   local scrw = ScrW()
   local scrh = ScrH()

   local alpha = 200 * ((RADAR.endtime - CurTime()) / RADAR.duration)

   for k, tgt in pairs(RADAR.targets) do
      scrpos = tgt.pos:ToScreen() -- sweet

      -- scrpos.visible does not appear to be strictly about the screen
      if not scrpos.visible or scrpos.x < 0 or scrpos.y < 0 or scrpos.x > scrw or scrpos.y > scrh then
         sz = 16
      else
         sz = 32
      end

      scrpos.x = math.Clamp(scrpos.x, sz, ScrW() - sz)
      scrpos.y = math.Clamp(scrpos.y, sz, ScrH() - sz)

      if false or table.HasValue(cl_traitor_ids, tgt.idx) then
         surface.SetDrawColor(0, 255, 0, alpha)
         surface.SetTextColor(0, 255, 0, alpha)
      else
         surface.SetDrawColor(255, 0, 0, alpha)
         surface.SetTextColor(255, 0, 0, alpha)
      end

      surface.DrawTexturedRect(scrpos.x - sz, scrpos.y - sz, sz * 2, sz * 2)

      if sz == 32 then
         local text = math.ceil(LocalPlayer():GetPos():Distance(tgt.pos))
         local w, h = surface.GetTextSize(text)

         surface.SetTextPos(scrpos.x - w/2, scrpos.y - h/2)
         surface.DrawText(text)
      end
   end
end
hook.Add("HUDPaint", "TTTRadar", Radar)


local function ReceiveRadarScan(um)
   local num_targets = um:ReadChar()

   RADAR.targets = {}
   for i=1, num_targets do
      local idx = um:ReadShort()

      local pos = Vector()
      pos.x = um:ReadShort()
      pos.y = um:ReadShort()
      pos.z = um:ReadShort()

      table.insert(RADAR.targets, {idx=idx, pos=pos})
   end

   RADAR.enable = true
   RADAR.endtime = CurTime() + RADAR.duration

   timer.Create("radartimeout", RADAR.duration, 1, RADAR.Clear, RADAR)
end
usermessage.Hook("radar", ReceiveRadarScan)

function CreateRadarMenu(parent, frame)
   local w, h = parent:GetSize()

   local dform = vgui.Create("DForm", parent)
   dform:SetName("Scan control")
   dform:StretchToParent(0,0,0,0)
   dform:SetAutoSize(false)

   if LocalPlayer().cl_equipment_item != EQUIP_RADAR then
      dform:Help("You are not carrying a radar!")
      return dform
   end

   local bw, bh = 100, 25
   local dscan = vgui.Create("DButton", dform)
   dscan:SetSize(bw, bh)
   dscan:SetText("Perform scan")
   dscan.DoClick = function(s)
                      s:SetDisabled(true)
                      RunConsoleCommand("ttt_radar_scan")
                      frame:Close()
                   end
   dform:AddItem(dscan)

   local dlabel = vgui.Create("DLabel", dform)
   dlabel:SetText("Scan results show for " .. RADAR.duration .. "s, after which the radar will have recharged and can be used again.")
   dlabel:SetWrap(true)
   dform:AddItem(dlabel)

   dform.Think = function(s)
                    if RADAR.enable or LocalPlayer().cl_equipment_item != EQUIP_RADAR then
                       dscan:SetDisabled(true)
                    else
                       dscan:SetDisabled(false)
                    end
                 end

   dform:SetVisible(true)

   return dform
end


