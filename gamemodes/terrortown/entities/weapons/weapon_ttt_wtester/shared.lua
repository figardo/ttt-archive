
if SERVER then
   AddCSLuaFile( "shared.lua" )
   
   SWEP.HoldType			= "slam"
end

if CLIENT then
   SWEP.PrintName			= "Weapon examiner"
   SWEP.Instructions		= ""
   SWEP.Slot				= 6

   SWEP.ViewModelFOV = 10
end

SWEP.Base				= "weapon_tttbase"
SWEP.Spawnable			= true
SWEP.AdminSpawnable		= true
SWEP.ViewModel			= "models/weapons/v_crowbar.mdl"
SWEP.WorldModel			= "models/weapons/w_crowbar.mdl"
SWEP.Weight			= 5
SWEP.AutoSwitchTo		= false
SWEP.AutoSwitchFrom		= false
SWEP.DrawCrosshair		= false
SWEP.Primary.ClipSize		= -1
SWEP.Primary.DefaultClip	= -1
SWEP.Primary.Automatic		= true
SWEP.Primary.Delay = 1
SWEP.Primary.Ammo		= "none"
SWEP.Secondary.ClipSize		= -1
SWEP.Secondary.DefaultClip	= -1
SWEP.Secondary.Automatic	= true
SWEP.Secondary.Ammo		= "none"
SWEP.Secondary.Delay = 2

SWEP.IsEquipment = true
SWEP.AllowDrop = true

SWEP.Range = 200

function SWEP:PrimaryAttack()
   self.Weapon:SetNextPrimaryFire( CurTime() + self.Primary.Delay )

   if CLIENT then return end

   local spos = self.Owner:GetShootPos()
   local sdest = spos + (self.Owner:GetAimVector() * self.Range)

   local tr = util.TraceLine({start=spos, endpos=sdest, filter=self.Owner, mask=MASK_SHOT})

   if IsValid(tr.Entity) and tr.Entity:IsWeapon() then
      util.SendTable("showprints", self.Owner, tr.Entity.fingerprints or {}, "Entity")
   end
end

function SWEP:SecondaryAttack()
   self.Weapon:SetNextPrimaryFire( CurTime() + self.Primary.Delay )
   self.Weapon:SetNextSecondaryFire( CurTime() + 0.1 )
end


if CLIENT then
   local hudtxt = {text="Click to examine targeted weapon", font="TabLarge", xalign=TEXT_ALIGN_RIGHT}
   function SWEP:DrawHUD()
      hudtxt.pos = {ScrW() - 80, ScrH() - 80}
      draw.Text(hudtxt)
      draw.TextShadow(hudtxt, 2)

      local spos = self.Owner:GetShootPos()
      local sdest = spos + (self.Owner:GetAimVector() * self.Range)

      local tr = util.TraceLine({start=spos, endpos=sdest, filter=self.Owner, mask=MASK_SHOT})

      local length = 20
      local gap = 5

      if IsValid(tr.Entity) and tr.Entity:IsWeapon() then
         surface.SetDrawColor(100, 150, 255, 255)

         gap = 0
      else
         surface.SetDrawColor(255, 255, 255, 200)
      end

      local x = ScrW() / 2.0
      local y = ScrH() / 2.0

      surface.DrawLine( x - length, y, x - gap, y )
      surface.DrawLine( x + length, y, x + gap, y )
      surface.DrawLine( x, y - length, x, y - gap )
      surface.DrawLine( x, y + length, x, y + gap )
   end

   local function ShowPrintsPopup(prints)
      local m = 10

      local dpanel = vgui.Create("DFrame")
      local w, h = 300, 250
      dpanel:SetSize(w, h)
      dpanel:Center()
      dpanel:SetTitle("Fingerprints found on weapon")
      dpanel:SetVisible(true)
      dpanel:ShowCloseButton(true)
      dpanel:SetMouseInputEnabled(true)

      local dbut = vgui.Create("DButton", dpanel)
      local bw, bh = 100, 25
      dbut:SetSize(bw, bh)
      dbut:SetPos(m, h - bh - m/2)
      dbut:CenterHorizontal()
      dbut:SetText("Close")
      dbut.DoClick = function() dpanel:Close() end

      local dhelp = vgui.Create("DLabel", dpanel)
      dhelp:SetText("The following people left fingerprints on this weapon:")
      dhelp:SizeToContents()
      dhelp:SetPos(m, m + 20)
      dhelp:SetWrap(true)

      local dlist = vgui.Create("DListView", dpanel)
      dlist:StretchToParent(m, 60, m, m + bh)
      dlist:SetSortable(false)
      dlist:SetMultiSelect(false)
      dlist:SetDataHeight(32)
      dlist:SetHeaderHeight(0)

      local c = dlist:AddColumn("")
      c:SetFixedWidth(32)

      dlist:AddColumn("Name")
      
      for k, v in pairs(prints) do
         local av = vgui.Create("AvatarImage", dlist)
         av:SetSize(32, 32)
         av:SetPlayer(v)

         local name = IsValid(v) and v:Nick() or "<Disconnected>"

         dlist:AddLine(av, name)
      end

      dpanel:MakePopup()
      dpanel:SetKeyboardInputEnabled(false)
   end

   local function RecvPrints(um)
      local num = um:ReadChar()

      local prints = {}
      for i=1, num do
         table.insert(prints, um:ReadEntity())
      end

      table.Shuffle(prints)

      ShowPrintsPopup(prints)

--      local owners = {}
--      for k, v in pairs(prints) do
--         table.insert(owners, IsValid(v) and v:Nick() or "(A disconnected player)")
--      end
--
--      local txt = ""
--      local spacing = 4
--      if #owners > 1 then
--         txt = "You find fingerprints of the following people (random order):\n"
--         for k, v in pairs(owners) do
--            txt = txt .. string.rep(" ", spacing) .. v .. "\n"
--         end
--      elseif #owners == 1 then
--         txt = "On the weapon you find the fingerprints of " .. owners[1] .. "."
--      else
--         txt = "There are no fingerprints on this weapon."
--      end
--
--      gui.EnableScreenClicker(true)
--      Derma_Message(txt, "Fingerprint search", "OK")
--      gui.EnableScreenClicker(false)
   end
   usermessage.Hook("showprints", RecvPrints)
end


function SWEP:OnDrop()
   self:Remove()
end

function SWEP:Reload()
   return false
end

local hidden = false
function SWEP:Deploy()
   hidden = false
   return true
end

function SWEP:DrawWorldModel()
end

function SWEP:DrawWorldModelTranslucent()
end

-- not able to do DrawModel stuff in Deploy, so here's a hack
function SWEP:Think()
   if SERVER and not hidden and ValidEntity(self.Owner) and self.Owner:GetActiveWeapon() == self.Weapon then
      self.Owner:DrawViewModel(false)
      self.Owner:DrawWorldModel(false)
      hidden = true
   end
end
