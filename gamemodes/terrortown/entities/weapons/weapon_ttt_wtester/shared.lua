
if SERVER then
   AddCSLuaFile( "shared.lua" )
   
   SWEP.HoldType			= "normal"
end

if CLIENT then
   SWEP.PrintName			= "DNA sampler"
   SWEP.Instructions		= ""
   SWEP.Slot				= 6

   SWEP.ViewModelFOV = 10

   SWEP.EquipMenuData = {
      type="Weapon",
      model="models/props_lab/eyescanner.mdl",
      desc="Collect DNA samples from people\nand items. Match them to find who\nhas used the item."
   };

   SWEP.Icon = "VGUI/ttt/icon_wtester"
end

SWEP.Base				= "weapon_tttbase"
SWEP.Spawnable			= true
SWEP.AdminSpawnable		= true
SWEP.ViewModel			= "models/weapons/v_crowbar.mdl"
SWEP.WorldModel			= "models/props_lab/huladoll.mdl"
SWEP.Weight			= 5
SWEP.AutoSwitchTo		= false
SWEP.AutoSwitchFrom		= false
SWEP.DrawCrosshair		= false
SWEP.Primary.ClipSize		= -1
SWEP.Primary.DefaultClip	= -1
SWEP.Primary.Automatic		= false
SWEP.Primary.Delay = 1
SWEP.Primary.Ammo		= "none"
SWEP.Secondary.ClipSize		= -1
SWEP.Secondary.DefaultClip	= -1
SWEP.Secondary.Automatic	= false
SWEP.Secondary.Ammo		= "none"
SWEP.Secondary.Delay = 2

SWEP.Kind = WEAPON_EQUIP
SWEP.CanBuy = {ROLE_DETECTIVE} -- only detectives can buy
SWEP.WeaponID = AMMO_WTESTER


SWEP.AllowDrop = true

SWEP.Range = 175
SWEP.RangePlayer = 55

SWEP.PlayerSamples = {}
SWEP.ItemSamples = {}
--SWEP.Matches = {}

local MAX_ITEM = 20
local MAX_PLAYER = 5

SWEP.MaxPlayerSamples = MAX_PLAYER
SWEP.MaxItemSamples = MAX_ITEM

SWEP.Scheduled = nil

TEST_MATCH_DELAY = 3

local beep_miss = Sound("player/suit_denydevice.wav")
function SWEP:PrimaryAttack()
   self.Weapon:SetNextPrimaryFire( CurTime() + self.Primary.Delay )

   if SERVER and IsValid(self.Owner) and (not self.Owner:IsActiveDetective()) then
      self.Owner:ChatPrint("You lack the Detective training required to use this device!")
      return
   end

   -- will be tracing against players
   self.Owner:LagCompensation(true)

   local spos = self.Owner:GetShootPos()
   local sdest = spos + (self.Owner:GetAimVector() * self.Range)

   local tr = util.TraceLine({start=spos, endpos=sdest, filter=self.Owner, mask=MASK_SHOT})
   local ent = tr.Entity
   if IsValid(ent) and (not (ent:IsPlayer() and ((tr.Fraction * self.Range) > self.RangePlayer))) then
      if SERVER then
         if ent:IsPlayer() then
            local added = self:AddPlayerSample(ent)
            
            if not added then
               self:Report("Storage limit for human samples reached. Remove old human samples to add new ones.")
            else
               self:Report("Collected DNA sample from " .. ent:Nick() .. ".")
            end

         elseif ent:GetClass() == "prop_ragdoll" and ent.uqid then
            local ply = player.GetByUniqueID(ent.uqid)
            
            if IsValid(ply) then
               local added = self:AddPlayerSample(ply)
               
               if not added then
                  self:Report("Storage limit for human samples reached. Remove old human samples to add new ones.")
               else
                  self:Report("Collected human DNA sample of " .. ply:Nick() .. " from his corpse.")
               end 
            else
               self:Report("DNA has been damaged. (Disconnected player.)")
            end

         elseif ent.fingerprints and #ent.fingerprints > 0 then
            if ent:GetClass() == "ttt_c4" and ent:GetArmed() then
               self:Report("This bomb is live! Disarm it first!")
            else
               local collected = self:AddItemSample(ent)

               if collected == -1 then
                  self:Report("Storage limit for collected item samples reached. Remove old item samples to add new ones.")
               else
                  local txt = "Collected " .. collected .. " new DNA sample" .. (collected == 1 and "" or "s") .. " from the object."
                  local old = #ent.fingerprints - collected
                  if old > 0 then
                     txt = txt .. " Ignored " .. old .. " sample".. (old == 1 and "" or "s") ..": already in memory, not new."
                  end

                  self:Report(txt)
               end
            end
         else
            self:Report("No DNA sample found on target.")
         end
      end
   else
      if CLIENT then
         self.Owner:EmitSound(beep_miss)
      end
   end

   self.Owner:LagCompensation(false)
end

function SWEP:Report(msg)
   TraitorMsg(self.Owner, string.upper(msg))
end

function SWEP:AddPlayerSample(ent)
   if #self.PlayerSamples < self.MaxPlayerSamples then
      local prnt = {source=ent, ply=ent}
      if not table.HasTable(self.PlayerSamples, prnt) then
         table.insert(self.PlayerSamples, prnt)
      end
      return true
   end
   return false
end

function SWEP:AddItemSample(ent)
   if #self.ItemSamples < self.MaxItemSamples then
      table.Shuffle(ent.fingerprints)
      local source_id = WepToEnum(ent)

      local new = 0
      for _, p in pairs(ent.fingerprints) do
         local prnt = {source=ent, ply=p, id=source_id, match=false}

         if p == self.Owner then
            prnt.match = true
         end

         if not table.HasTable(self.ItemSamples, prnt) then
            table.insert(self.ItemSamples, prnt)

            new = new + 1
         end
      end
      return new
   end
   return -1
end

function SWEP:RemovePlayerSample(idx)
   if self.PlayerSamples[idx] then
      table.remove(self.PlayerSamples, idx)
      
      self:SendPrints(false)
   end
end

function SWEP:RemoveItemSample(idx)
   if self.ItemSamples[idx] then
      table.remove(self.ItemSamples, idx)
      
      self:SendPrints(false)
   end   
end

function SWEP:SecondaryAttack()
   self.Weapon:SetNextSecondaryFire( CurTime() + 0.05 )

   if SERVER and IsValid(self.Owner) and (not self.Owner:IsActiveDetective()) then
      self.Owner:ChatPrint("You lack the Detective training required to use this device!")
      return
   end

   if CLIENT then return end

   self:SendPrints(true)
end

if SERVER then
   function SWEP:SendPrints(should_open)
      umsg.Start("showprints", self.Owner)
      umsg.Bool(should_open)
      umsg.Char(#self.PlayerSamples)
      for k,v in ipairs(self.PlayerSamples) do
         umsg.Entity(v.ply)
      end

      local matches = {}

      umsg.Char(#self.ItemSamples)
      for k,v in ipairs(self.ItemSamples) do
         umsg.Entity(v.source)

         -- cache which items have a match
         if v.match then
            matches[k] = v.ply
         end
      end

      umsg.Char(#matches)
      for k,v in pairs(matches) do
         umsg.Char(k)   -- item idx
         umsg.Entity(v) -- matched to ply
      end
      umsg.End()
   end


   function SWEP:ComputeMatch(ply_idx, item_idx)
      local psample = self.PlayerSamples[ply_idx]
      local isample = self.ItemSamples[item_idx]

      local matched = false
      if psample and isample then
         if psample.ply == isample.ply then
            isample.match = true
            matched = true
         end
      end

      -- even if match failed, update matches
      local matches = {}
      for k,v in ipairs(self.ItemSamples) do
         if v.match then
            matches[k] = v.ply
         end
      end      

      umsg.Start("matchresult", self.Owner)
      umsg.Bool(matched)
      umsg.Char(#matches)
      for k,v in pairs(matches) do
         umsg.Char(k)   -- item idx
         umsg.Entity(v) -- matched to ply
      end   
      umsg.End()
   end

   function SWEP:ScheduleMatch(pidx, iidx)
      -- overrides any previously scheduled match
      self.Scheduled = {t = CurTime() + TEST_MATCH_DELAY, p=pidx, i=iidx}
   end

   function SWEP:Think()
      if self.Scheduled then
         if self.Scheduled.t < CurTime() then
            self:ComputeMatch(self.Scheduled.p, self.Scheduled.i)
            self.Scheduled = nil
         end
      end      

      if not hidden and ValidEntity(self.Owner) and self.Owner:GetActiveWeapon() == self.Weapon then
         self.Owner:DrawViewModel(false)
         self.Owner:DrawWorldModel(false)
         hidden = true
      end
   end
end

if CLIENT then
   local hudtxt = {
      {text="Primary fire to collect a sample from target.", font="TabLarge", xalign=TEXT_ALIGN_RIGHT},
      {text="Secondary fire to match samples.", font="TabLarge", xalign=TEXT_ALIGN_RIGHT}
   };
   function SWEP:DrawHUD()
      local x = ScrW() - 80
      hudtxt[1].pos = {x, ScrH() - 80}
      draw.Text(hudtxt[1])
      draw.TextShadow(hudtxt[1], 2)

      hudtxt[2].pos = {x, ScrH() - 60}
      draw.Text(hudtxt[2])
      draw.TextShadow(hudtxt[2], 2)

      local spos = self.Owner:GetShootPos()
      local sdest = spos + (self.Owner:GetAimVector() * self.Range)

      local tr = util.TraceLine({start=spos, endpos=sdest, filter=self.Owner, mask=MASK_SHOT})

      local length = 20
      local gap = 5

      local can_sample = false

      local ent = tr.Entity
      if IsValid(ent) then
         -- weapon or dropped equipment
         if ((tr.Entity:IsWeapon() or tr.Entity.CanHavePrints) or
             -- player
             (ent:IsPlayer() and ((tr.Fraction * self.Range) <= self.RangePlayer)) or
             -- knife in corpse, or a ragdoll
             ent:GetNWBool("HasPrints", false) or ent:GetNWString("nick", false)) then

            surface.SetDrawColor(0, 255, 0, 255)
            gap = 0

            can_sample = true
         else
            surface.SetDrawColor(255, 0, 0, 200)
            gap = 0
         end
      else
         --if IsValid(ent) then print(ent, ent.CanHavePrints) end
         surface.SetDrawColor(255, 255, 255, 200)
      end

      local x = ScrW() / 2.0
      local y = ScrH() / 2.0

      surface.DrawLine( x - length, y, x - gap, y )
      surface.DrawLine( x + length, y, x + gap, y )
      surface.DrawLine( x, y - length, x, y - gap )
      surface.DrawLine( x, y + length, x, y + gap )

      if ent and can_sample then
         surface.SetFont("DefaultFixedDropShadow")
         surface.SetTextColor(0, 255, 0, 255)
         surface.SetTextPos( x + length*2, y - length*2 )
         surface.DrawText("TYPE: " .. ((ent:IsPlayer() or ent.player_ragdoll) and "HUMAN" or "ITEM"))
         surface.SetTextPos( x + length*2, y - length*2 + 15)
         surface.DrawText("ID:   #" .. ent:EntIndex())
      end
   end

   TEST_SELECT  = 1
   TEST_READY   = 2
   TEST_WAITING = 3
   TEST_MATCH   = 4
   TEST_NOMATCH = 5

   local basedir = "VGUI/ttt/icon_"
   local beep_success = Sound("buttons/blip2.wav")
   local beep_fail = Sound("buttons/button11.wav")
   local function ShowPrintsPopup(player_prints, item_prints, matches)
      local m = 10
      local bw, bh = 100, 25

      local dpanel = vgui.Create("DFrame")
      local w, h = 420, 420
      dpanel:SetSize(w, h)
      dpanel:Center()
      dpanel:SetTitle("DNA sample matching")
      dpanel:SetVisible(true)
      dpanel:ShowCloseButton(true)
      dpanel:SetMouseInputEnabled(true)

      local wrap = vgui.Create("DPanel", dpanel)
      wrap:StretchToParent(m/2, m + 18, m/2, m*1.5 + bh)

      local steps = {}

      -- STEP 1
      local df = vgui.Create("DForm", wrap)
      df:SetName("STEP 1: Select DNA sample taken from human")
      df:SetPos(m, 0)
      df:SetSize(390, 66)

      local plist = vgui.Create("DPanelSelect", df)
      plist:StretchToParent(0,0,0,0)
      plist:EnableHorizontal(true)
      plist:SetSpacing(12)
      plist:SetPadding(1)

      plist.LoadFrom = function(s, tbl, layout)
                          s:Clear(true)

                          s.SelectedPanel = nil -- deleted and invalid

                          for k, v in ipairs(tbl) do
                             local av = vgui.Create("SimpleIconAvatar", s)
                             local name = "<Disconnected>"
                             if IsValid(v) and v:IsPlayer() then
                                av:SetPlayer(v)
                                name = v:Nick()
                             end

                             av:SetTooltip("DNA sample of " .. name)
                             av:SetIconSize(64)
                             av:SetIcon(basedir .. "id")

                             av.key = k
                             av.val = v

                             if layout then
                                av:PerformLayout()
                             end

                             s:AddPanel(av)
                          end
                          s:InvalidateLayout()
                       end

      plist:LoadFrom(player_prints)

      df:AddItem(plist)

      -- DForm does crazy things to the size of the left item, so just wrap it
      local delwrap = vgui.Create("DPanel", df)
      delwrap:SetSize(370, bh)
      delwrap:SetPaintBackground(false)

      local delply = vgui.Create("DButton", delwrap)
      delply:SetPos(0,0)
      delply:SetSize(bw, bh)
      delply:SetText("Remove selected")

      delply.Think = function(s)
                        if IsValid(plist) and IsValid(plist.SelectedPanel) then
                           s:SetEnabled(true)
                        else
                           s:SetEnabled(false)
                        end
                     end

      delply.DoClick = function()
                          if IsValid(plist) and IsValid(plist.SelectedPanel) then
                             local idx = plist.SelectedPanel.key
                             RunConsoleCommand("ttt_wtester_remove", 1, idx)
                          end
                       end
      
      local delhlp = vgui.Create("DLabel", delwrap)
      delhlp:SetPos(bw + m, 0)
      delhlp:SetText("These are the samples collected from living humans.\nMax. ".. MAX_PLAYER .. " human samples can be stored at one time.")
      delhlp:SizeToContents()

      df:AddItem(delwrap)

      steps[1] = df

      -- STEP 2
      df = vgui.Create("DForm", wrap)
      df:SetName("STEP 2: Select DNA sample found on item")
      df:SetPos(m, 138)
      df:SetSize(390, 66)

      -- item sample listing
      local ilist = vgui.Create("DPanelSelect", df)
      ilist:StretchToParent(0,0,0,0)
      ilist:EnableHorizontal(true)
      ilist:SetSpacing(1)
      ilist:SetPadding(1)

      if ilist.VBar then 
         ilist.VBar:Remove()
         ilist.VBar = nil
      end

      local iscroll = vgui.Create("DHorizontalScroller", ilist)
      iscroll:SetPos(3,1)
      iscroll:SetSize(363, 66)
      iscroll:SetOverlap(1)

      iscroll.LoadFrom = function(s, tbl, match, layout)
                            ilist:Clear(true)
                            ilist.SelectedPanel = nil

                            -- Scroller has no Clear()
                            for k, pnl in pairs(s.Panels) do
                               if IsValid(pnl) then
                                  pnl:Remove()
                               end
                            end

                            s.Panels = {}

                            for k, v in ipairs(tbl) do
                               local ic = vgui.Create("SimpleIconAvatar", ilist)

                               local wtype = WepToEnum(v)

                               local ply = match[k]
                               ic:SetPlayer(ply)
                               ic:SetIconSize(64)
                               ic:SetAvatarSize(24)
                               ic:SetIcon(EnumToIcon(wtype) or (basedir .. "nades"))

                               local tip = "DNA sample found on " .. (v.PrintName or EnumToWep(wtype) or "???") .. " (ID #" .. v:EntIndex() .. ")."
                               if IsValid(ply) and ply:IsPlayer() then
                                  tip = tip .. " Matched DNA of " .. ply:Nick() .. "."
                               end
                               ic:SetTooltip(tip)

                               ic.key = k
                               ic.val = v

                               if layout then
                                  ic:PerformLayout()
                               end

                               ilist:AddPanel(ic)
                               s:AddPanel(ic)
                            end

                            iscroll:InvalidateLayout()
                         end

      iscroll:LoadFrom(item_prints, matches)

      df:AddItem(ilist)

      delwrap = vgui.Create("DPanel", df)
      delwrap:SetSize(370, bh)
      delwrap:SetPaintBackground(false)

      local delitem = vgui.Create("DButton", delwrap)
      delitem:SetPos(0,0)
      delitem:SetSize(bw, bh)
      delitem:SetText("Remove selected")
      delitem.DoClick = function()
                           if IsValid(ilist) and IsValid(ilist.SelectedPanel) then
                              local idx = ilist.SelectedPanel.key
                              RunConsoleCommand("ttt_wtester_remove", 2, idx)
                           end
                        end

      delitem.Think = function(s)
                         if IsValid(ilist) and IsValid(ilist.SelectedPanel) then
                            s:SetEnabled(true)
                         else
                            s:SetEnabled(false)
                         end
                      end

      delhlp = vgui.Create("DLabel", delwrap)
      delhlp:SetPos(bw + m, 0)
      delhlp:SetText("These are the samples collected from items.\nMax. " .. MAX_ITEM .. " item samples can be stored at one time.")
      delhlp:SizeToContents()

      df:AddItem(delwrap)

      -- hammer out layouts
      df:PerformLayout()
      -- scroller needs to sort itself out so it displays all icons it should
      iscroll:PerformLayout()

      steps[2] = df

      -- STEP 3
      df = vgui.Create("DForm", wrap)
      df:SetName("STEP 3: Check for a match")
      df:SetPos(m, 275)
      df:SetSize(390, 50)

      local mwrap = vgui.Create("DPanel", df)
      mwrap:SetPaintBackground(false)
      mwrap:SetPos(0,0)
      mwrap:SetSize(370, 30)

      mwrap.State = TEST_SELECT
      mwrap.MatchStart = 0

      local match = vgui.Create("DButton", mwrap)
      match:SetText("Match samples")
      match:SetSize(bw, bh)
      match:SetPos(0,0)
      match:SetEnabled(false)

      match.DoClick = function(s)
                         if IsValid(ilist) and IsValid(plist) then
                            local p = plist.SelectedPanel
                            local i = ilist.SelectedPanel
                            if IsValid(p) and IsValid(i) then
                               RunConsoleCommand("ttt_wtester_match", p.key, i.key)
                               mwrap.State = TEST_WAITING
                               mwrap.MatchStart = CurTime()
                            end
                         end
                      end

      local result = vgui.Create("DLabel", mwrap)
      result:SetText("SELECT SAMPLES")
      result:SetFont("HealthAmmo")
      result:SetPos(bw + 30, 0)
      result:SizeToContents()
      result:SetWide(250)


      mwrap.Think = function(s)
                       if IsValid(ilist) and IsValid(plist) then
                          if IsValid(ilist.SelectedPanel) and IsValid(plist.SelectedPanel) then
                             if mwrap.State == TEST_WAITING then
                                local p = 100 * (CurTime() - mwrap.MatchStart) / TEST_MATCH_DELAY
                                local txt = "WORKING"
                                if p > 90 then
                                   txt = "MATCHING"
                                elseif p > 70 then
                                   txt = "ENHANCING"
                                elseif p > 60 then
                                   txt = "ZOOMING"
                                elseif p > 40 then
                                   txt = "ENHANCING"
                                elseif p > 10 then
                                   txt = "ZOOMING"
                                end
                                result:SetText(Format(txt .. ": %06.2f%%", p))
                                match:SetEnabled(false)
                             elseif mwrap.State == TEST_MATCH then
                                result:SetText("MATCH CONFIRMED")
                                match:SetEnabled(true)
                             elseif mwrap.State == TEST_NOMATCH then
                                result:SetText("NO MATCH")
                                match:SetEnabled(true)
                             elseif mwrap.State != TEST_READY then
                                result:SetText("READY")
                                match:SetEnabled(true)
                             end
                          elseif mwrap.State != TEST_SELECT then
                             result:SetText("SELECT SAMPLES")
                             match:SetEnabled(false)
                          end
                       end
                    end

      df:AddItem(mwrap)

      steps[3] = df

      -- CLOSE

      local dbut = vgui.Create("DButton", dpanel)
      dbut:SetSize(bw, bh)
      dbut:SetPos(m, h - bh - m/1.5)
      dbut:CenterHorizontal()
      dbut:SetText("Close")
      dbut.DoClick = function() dpanel:Close() end

      dpanel:MakePopup()
      dpanel:SetKeyboardInputEnabled(false)

      -- Expose updating fns
      dpanel.MatchResult = function(result)
                              if IsValid(mwrap) then
                                 mwrap.State = result and TEST_MATCH or TEST_NOMATCH

                                 LocalPlayer():EmitSound(result and beep_success or beep_fail)
                              end
                           end

      dpanel.UpdateMatches = function(matches)
                                if IsValid(ilist) then
                                   for k,v in ipairs(ilist:GetItems()) do
                                      if IsValid(v) then
                                         v:SetPlayer(matches[v.key])
                                      end
                                   end
                                end
                             end

      dpanel.UpdatePrints = function(s, pls, its, matches)
                               if IsValid(plist) then
                                  plist:LoadFrom(pls, true)
                               end
                               if IsValid(iscroll) then
                                  iscroll:LoadFrom(its, matches) -- need matches for tooltips
                               end

                               s.UpdateMatches(matches)
                            end

      return dpanel
   end

   local printspanel = nil
   local function RecvPrints(um)
      local should_open = um:ReadBool()

      local num = um:ReadChar()
      local player_prints = {}
      for i=1, num do
         table.insert(player_prints, um:ReadEntity())
      end

      num = um:ReadChar()
      local item_prints = {}
      for i=1, num do
         table.insert(item_prints, um:ReadEntity())
         --table.insert(item_prints, um:ReadChar())
      end

      num = um:ReadChar()
      local matches = {}
      for i=1, num do
         local idx = um:ReadChar()
         local ply = um:ReadEntity()
         matches[idx] = ply
      end

      if should_open then
         if ValidPanel(printspanel) then
            printspanel:Remove()
         end

         printspanel = ShowPrintsPopup(player_prints, item_prints, matches)
      else
         if ValidPanel(printspanel) then
            printspanel:UpdatePrints(player_prints, item_prints, matches)
         end
      end
   end
   usermessage.Hook("showprints", RecvPrints)

   local function RecvMatch(um)
      local result = um:ReadBool()
      local num = um:ReadChar()

      local matches = {}
      for i=1, num do
         local idx = um:ReadChar()
         local ply = um:ReadEntity()
         matches[idx] = ply
      end

      if IsValid(printspanel) then
         printspanel.MatchResult(result)
         printspanel.UpdateMatches(matches)
      end
   end
   usermessage.Hook("matchresult", RecvMatch)

else -- SERVER
   local function GetTester(ply)
      if IsValid(ply) and ply:IsActiveDetective() then
         local tester = ply:GetActiveWeapon()
         if IsValid(tester) and tester:GetClass() == "weapon_ttt_wtester" then
            return tester
         end
      end
      return nil
   end

   local function MatchPrints(ply, cmd, args)
      if #args != 2 then return end

      local tester = GetTester(ply)
      if IsValid(tester) then
         local p = tonumber(args[1])
         local i = tonumber(args[2])

         if p and i then
            tester:ScheduleMatch(p, i)
         end
      end
   end
   concommand.Add("ttt_wtester_match", MatchPrints)

   local function RemoveSample(ply, cmd, args)
      if #args != 2 then return end

      local t = tonumber(args[1])
      local idx = tonumber(args[2])
      if not t or not idx then return end

      local tester = GetTester(ply)
      if IsValid(tester) then
         if t == 1 then
            tester:RemovePlayerSample(idx)
         else
            tester:RemoveItemSample(idx)
         end
      end
   end
   concommand.Add("ttt_wtester_remove", RemoveSample)
end


function SWEP:OnDrop()
   hidden = false
end

function SWEP:Reload()
   return false
end

local hidden = false
function SWEP:Deploy()
   hidden = false
   return true
end

