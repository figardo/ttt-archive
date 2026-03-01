
---- Scoreboard player score row, based on sandbox version

SB_ROW_HEIGHT = 24 --16

local tags = {
   {txt=nil, color=nil},
   {txt="FRIEND", color=COLOR_GREEN},
   {txt="SUSPECT", color=COLOR_YELLOW},
   {txt="AVOID", color=Color(255, 150, 0, 255)},
   {txt="KILL", color=COLOR_RED},
   {txt="MISSING", color=Color(130, 190, 130, 255)}
}

local PANEL = {}

function PANEL:Init()
   self.cols = {}
   self.cols[1] = vgui.Create("Label", self)
   self.cols[1]:SetText("Ping")
   
   self.cols[2] = vgui.Create("Label", self)
   self.cols[2]:SetText("Deaths")
   
   self.cols[3] = vgui.Create("Label", self)
   self.cols[3]:SetText("Score")

   if KARMA.IsEnabled() then
      self.cols[4] = vgui.Create("Label", self)
      self.cols[4]:SetText("Karma")
   end

   for _, c in ipairs(self.cols) do
      c:SetMouseInputEnabled(false)
   end

   self.tag = vgui.Create("Label", self)
   self.tag:SetText("")
   self.tag:SetMouseInputEnabled(false)
   
   self.avatar = vgui.Create( "AvatarImage", self )
   self.avatar:SetSize(SB_ROW_HEIGHT, SB_ROW_HEIGHT)
   self.avatar:SetMouseInputEnabled(false)

   self.nick = vgui.Create("Label", self)
   self.nick:SetMouseInputEnabled(false)

   self:SetCursor( "hand" )
end


local namecolor = {
   default = COLOR_WHITE,
   admin = Color(220, 180, 0, 255),
   dev = Color(100, 240, 105, 255)
};

local function ColorForPlayer(ply)
   if IsValid(ply) then
      if ply:SteamID() == "STEAM_0:0:1963640" then
         return namecolor.dev
      elseif ply:IsAdmin() then
         return namecolor.admin
      end
   end
   return namecolor.default
end

function PANEL:Paint()
   if not ValidEntity(self.Player) then return end
   
--   if ( self.Player:GetFriendStatus() == "friend" ) then
--      color = Color( 236, 181, 113, 255 )	
--   end

   if table.HasValue(cl_traitor_ids, self.Player:EntIndex()) then
      surface.SetDrawColor(255, 0, 0, 30)
      surface.DrawRect(0, 0, self:GetWide(), SB_ROW_HEIGHT)
   end

   
   if self.Player == LocalPlayer() then
      surface.SetDrawColor( 200, 200, 200, math.Clamp(math.sin(RealTime() * 2) * 50, 0, 100))
      surface.DrawRect(0, 0, self:GetWide(), SB_ROW_HEIGHT ) 
   end

   return true
end

function PANEL:SetPlayer(ply)
   self.Player = ply
   self.avatar:SetPlayer(ply)

   self:UpdatePlayerData()
end

function PANEL:GetPlayer() return self.Player end



function PANEL:UpdatePlayerData()
   if not IsValid(self.Player) then return end

   local ply = self.Player
   self.cols[1]:SetText(ply:Ping())
   self.cols[2]:SetText(ply:Deaths())
   self.cols[3]:SetText(ply:Frags())

   if self.cols[4] then
      self.cols[4]:SetText(math.Round(ply:GetBaseKarma()))
   end

   self.nick:SetText(ply:Nick())

   self.nick:SetFGColor(ColorForPlayer(ply))

   local ptag = ply.sb_tag
   self.tag:SetText(ptag and ptag.txt or "")
   self.tag:SetFGColor(ptag and ptag.color or COLOR_WHITE)
   
   -- cols are likely to need re-centering
   self:LayoutColumns()
end

function PANEL:ApplySchemeSettings()
   for k,v in pairs(self.cols) do
      v:SetFont("treb_small")
      v:SetFGColor(COLOR_WHITE)
   end

   self.nick:SetFont("treb_small")
   self.nick:SetFGColor(ColorForPlayer(self.Player))

   local ptag = self.Player and self.Player.sb_tag
   self.tag:SetFGColor(ptag and ptag.color or COLOR_WHITE)
   self.tag:SetFont("treb_small")
end

function PANEL:LayoutColumns()
   for k,v in ipairs(self.cols) do
      v:SizeToContents()
      v:SetPos(self:GetWide() - (50*k) - v:GetWide()/2, (SB_ROW_HEIGHT - v:GetTall()) / 2)
   end

   self.tag:SizeToContents()
   self.tag:SetPos(self:GetWide() - (50 * 5) - self.tag:GetWide()/2, (SB_ROW_HEIGHT - self.tag:GetTall()) / 2)
end

function PANEL:PerformLayout()
   self.avatar:SetPos(0,0)
   self.avatar:SetSize(SB_ROW_HEIGHT,SB_ROW_HEIGHT)
   
   self:SetSize(self:GetWide(), SB_ROW_HEIGHT)

   self.nick:SizeToContents()

   self.nick:SetPos(SB_ROW_HEIGHT + 10, (SB_ROW_HEIGHT - self.nick:GetTall()) / 2)

   self:LayoutColumns()

end

function PANEL:DoClick()
   self:Cycle()
end

function PANEL:DoRightClick()
   self:Cycle(true)
end

function PANEL:Cycle(backwards)
   local ply = self.Player
   if IsValid(ply) and ply != LocalPlayer() then

      local idx_cur = ply.sb_tag and ply.sb_tag.idx or 1
      local idx_nxt = (not backwards) and idx_cur + 1 or idx_cur - 1

      -- Wrap index around if out of bounds
      idx_nxt = (idx_nxt < 1) and #tags or (idx_nxt > #tags) and 1 or idx_nxt

      local tag = tags[idx_nxt]
      tag.idx = idx_nxt

      -- Store on player so we can also show it on targetID
      ply.sb_tag = tag

      self.tag:SetText(tag and tag.txt or "")
      self.tag:SetFGColor(tag and tag.color or COLOR_WHITE)

      self:InvalidateLayout()

      surface.PlaySound("ui/buttonclick.wav")
   end
end

vgui.Register( "TTTScorePlayerRow", PANEL, "Button" )

