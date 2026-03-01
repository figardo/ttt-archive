
---- Scoreboard player score row, based on sandbox version

SB_ROW_HEIGHT = 24 --16

local PANEL = {}

function PANEL:Init()
   self.cols = {}
   self.cols[1] = vgui.Create( "Label", self )
   self.cols[1]:SetText( "Ping" )
   
   self.cols[2] = vgui.Create( "Label", self )
   self.cols[2]:SetText( "Deaths" )
   
   self.cols[3] = vgui.Create( "Label", self )
   self.cols[3]:SetText( "Score" )
   
   self.avatar = vgui.Create( "AvatarImage", self )
   self.avatar:SetSize(SB_ROW_HEIGHT, SB_ROW_HEIGHT)

   self.nick = vgui.Create("Label", self)
end


local namecolor = {
   default = COLOR_WHITE,
   admin = Color(220, 180, 0, 255)
};

function PANEL:Paint()
   if not ValidEntity( self.Player ) then return end
   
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

   self.nick:SetText(ply:Nick())

   if IsValid(ply) and ply:IsAdmin() then
      self.nick:SetFGColor(namecolor.admin)
   end

   -- cols are likely to need re-centering
   self:LayoutColumns()
end

function PANEL:ApplySchemeSettings()
   for k,v in pairs(self.cols) do
      v:SetFont("treb_small")
      v:SetFGColor(COLOR_WHITE)
   end

   self.nick:SetFont("treb_small")
   if IsValid(self.Player) and self.Player:IsAdmin() then
      self.nick:SetFGColor(namecolor.admin)
   else
      self.nick:SetFGColor(namecolor.default)
   end
end

function PANEL:LayoutColumns()
   for k,v in ipairs(self.cols) do
      v:SizeToContents()
      v:SetPos(self:GetWide() - (50*k) - v:GetWide()/2, (SB_ROW_HEIGHT - v:GetTall()) / 2)
   end
end

function PANEL:PerformLayout()
   self.avatar:SetPos(0,0)
   self.avatar:SetSize(SB_ROW_HEIGHT,SB_ROW_HEIGHT)
   
   self:SetSize(self:GetWide(), SB_ROW_HEIGHT)

   self.nick:SizeToContents()

   self.nick:SetPos(SB_ROW_HEIGHT + 10, (SB_ROW_HEIGHT - self.nick:GetTall()) / 2)

   self:LayoutColumns()
end

vgui.Register( "TTTScorePlayerRow", PANEL, "Panel" )

