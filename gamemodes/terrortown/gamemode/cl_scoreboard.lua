-- a much requested darker scoreboard

-- server should replace these with its values
CreateConVar("ttt_round_limit", "10", FCVAR_ARCHIVE + FCVAR_NOTIFY + FCVAR_REPLICATED)
CreateConVar("ttt_time_limit_minutes", "90", FCVAR_ARCHIVE + FCVAR_NOTIFY + FCVAR_REPLICATED)

function HUDDrawScoreBoard()

   if (!GAMEMODE.ShowScoreboard) then return end
   
   if (GAMEMODE.ScoreDesign == nil) then
      
      GAMEMODE.ScoreDesign = {}
      GAMEMODE.ScoreDesign.HeaderY = 0
      GAMEMODE.ScoreDesign.Height = ScrH() / 2
      
   end
   
   local am_traitor = LocalPlayer().is_traitor

   local alpha = 255

   local ScoreboardInfo = GAMEMODE:GetTeamScoreInfo()

   local rounds_left = math.max(0, GetConVar("ttt_round_limit"):GetInt() - GetGlobalInt("rounds_played", 0))
   local time_left = math.floor(math.max(0, ((GetConVar("ttt_time_limit_minutes"):GetInt() or 60) * 60) - CurTime()))


   local xOffset = ScrW() / 10
   local yOffset = 32
   local scrWidth = ScrW()
   local scrHeight = ScrH() - 64
   local boardWidth = scrWidth - (2* xOffset)
   local boardHeight = scrHeight
   local colWidth = 75
   
   boardWidth = math.Clamp( boardWidth, 400, 600 )
   boardHeight = GAMEMODE.ScoreDesign.Height
   
   xOffset = (ScrW() - boardWidth) / 2.0
   yOffset = (ScrH() - boardHeight) / 2.0
   yOffset = yOffset - ScrH() / 4.0
   yOffset = math.Clamp( yOffset, 32, ScrH() )
   
   -- Background
--   surface.SetDrawColor( 100, 150, 250, 200 )
   surface.SetDrawColor(10, 55, 25, 240)
   surface.DrawRect( xOffset, yOffset, boardWidth, GAMEMODE.ScoreDesign.HeaderY)
   
--   surface.SetDrawColor( 150, 150, 150, 200 )
   surface.SetDrawColor(15, 15, 15, 240)
   surface.DrawRect( xOffset, yOffset+GAMEMODE.ScoreDesign.HeaderY, boardWidth, boardHeight-GAMEMODE.ScoreDesign.HeaderY)
   
   -- Outline
   surface.SetDrawColor( 0, 0, 0, 130 )
   surface.DrawOutlinedRect( xOffset, yOffset, boardWidth, boardHeight )
   surface.SetDrawColor( 0, 0, 0, 230 )
   surface.DrawOutlinedRect( xOffset-1, yOffset-1, boardWidth+2, boardHeight+2 )
   
   local hostname = GetHostName()
   local gamemodeName = GAMEMODE.Name .. " - " .. GAMEMODE.Author
   
   surface.SetTextColor( 255, 255, 255, 255 )
   
   if ( string.len(hostname) > 32 ) then
      surface.SetFont( "ScoreboardSub" )
   else
      surface.SetFont( "ScoreboardHead" )
   end
   
   local txWidth, txHeight = surface.GetTextSize( hostname )
   local y = yOffset + 15
   surface.SetTextPos(xOffset + (boardWidth / 2) - (txWidth/2), y)
   surface.DrawText( hostname )
   
   y = y + txHeight + 2
   
   surface.SetTextColor( 255, 255, 255, 255 )
   surface.SetFont( "ScoreboardSub" )
   local txWidth, txHeight = surface.GetTextSize( gamemodeName )
   surface.SetTextPos(xOffset + (boardWidth / 2) - (txWidth/2), y)
   surface.DrawText( gamemodeName )
   
   y = y + txHeight + 4
   GAMEMODE.ScoreDesign.HeaderY = y - yOffset
   
   surface.SetDrawColor( 0, 0, 0, 230 )
   surface.DrawRect( xOffset, y-1, boardWidth, 1)
   
   surface.SetDrawColor( 50, 50, 50, 230 )
   surface.DrawRect( xOffset + boardWidth - (colWidth*1), y, colWidth, boardHeight-y+yOffset )
   
   surface.SetDrawColor( 50, 50, 50, 230 )
   surface.DrawRect( xOffset + boardWidth - (colWidth*3), y, colWidth, boardHeight-y+yOffset )
   
   
   surface.SetFont( "ScoreboardText" )
   local txWidth, txHeight = surface.GetTextSize( "W" )
   
   surface.SetDrawColor( 0, 0, 0, 110 )
   surface.DrawRect( xOffset, y, boardWidth, txHeight + 6 )

   y = y + 2
   
   surface.SetTextPos( xOffset + 16, y)	surface.DrawText("#Name")
   surface.SetTextPos( xOffset + boardWidth - (colWidth*3) + 8,	y)	surface.DrawText("#Score")
   surface.SetTextPos( xOffset + boardWidth - (colWidth*2) + 8,	y)	surface.DrawText("#Deaths")
   surface.SetTextPos( xOffset + boardWidth - (colWidth*1) + 8,	y)	surface.DrawText("#Ping")
   
   y = y + txHeight + 4

   local yPosition = y
   for team,info in pairs(ScoreboardInfo) do
      
      local teamText = info.TeamName .. "  (" .. #info.Players .. " Players)"
      
      surface.SetFont( "ScoreboardText" )
      surface.SetTextColor( 0, 0, 0, 255 )
      
      txWidth, txHeight = surface.GetTextSize( teamText )
      surface.SetDrawColor( info.Color.r, info.Color.g, info.Color.b, 100 )
      surface.DrawRect( xOffset+1, yPosition, boardWidth-2, txHeight + 4)
      yPosition = yPosition + 2
      surface.SetTextPos( xOffset + boardWidth/2 - txWidth/2, yPosition )
      surface.SetTextColor( 255, 255, 255, 200 )
      surface.DrawText( teamText )
      yPosition = yPosition + 2
      

      
      yPosition = yPosition + txHeight + 2
      
      for index,plinfo in pairs(info.Players) do
         
         surface.SetFont( "ScoreboardText" )
         surface.SetTextColor( info.Color.r, info.Color.g, info.Color.b, 100 )
         surface.SetTextPos( xOffset + 16, yPosition )
         txWidth, txHeight = surface.GetTextSize( plinfo.Name )
         
         if (plinfo.PlayerObj == LocalPlayer()) then
            surface.SetDrawColor( info.Color.r, info.Color.g, info.Color.b, am_traitor and 10 or 30 )
            surface.DrawRect( xOffset+1, yPosition, boardWidth - 2, txHeight + 2)
            surface.SetTextColor( info.Color.r, info.Color.g, info.Color.b, 255 )
         end

         if table.HasValue(cl_traitor_ids, plinfo.PlayerObj:EntIndex()) then
            surface.SetDrawColor( 255, 0, 0, 30 )
            surface.DrawRect( xOffset+1, yPosition, boardWidth - 2, txHeight + 2)
         end
         
         
         local px, py = xOffset + 16, yPosition
         surface.SetTextColor( info.Color.r, info.Color.g, info.Color.b, alpha )

         surface.DrawText( plinfo.Name )
         
         px = xOffset + boardWidth - (colWidth*3) + 8			
         surface.SetTextPos(px, py)
         surface.DrawText( plinfo.Frags )
         
         px = xOffset + boardWidth - (colWidth*2) + 8			
         surface.SetTextPos(px, py)
         surface.DrawText( plinfo.Deaths )
         
         px = xOffset + boardWidth - (colWidth*1) + 8			
         surface.SetTextPos(px, py)
         surface.DrawText( plinfo.Ping )

         yPosition = yPosition + txHeight + 3
      end
   end
   
   yPosition = yPosition + 16

   local px, py = xOffset + 32, yPosition

   surface.SetTextColor( 255, 255, 255, 255 )
   surface.SetTextPos(px - 16, py)
   surface.DrawText("Until mapchange:")
   yPosition = yPosition + 16
   py = yPosition

   surface.SetTextPos(px, py)
   surface.DrawText( "Rounds left: " .. rounds_left )
   surface.SetTextPos(px + 120, py)

   -- string.FormattedTime does not like times over one hour
   local h = math.floor(time_left / 3600)
   time_left = time_left - math.floor(h * 3600)
   local m = math.floor(time_left / 60)
   time_left = time_left - math.floor(m * 60)
   local s = math.floor(time_left)
   surface.DrawText( "Time left: " .. string.format("%02i:%02i:%02i", h, m, s))


   yPosition = yPosition + 24
   
   GAMEMODE.ScoreDesign.Height = (GAMEMODE.ScoreDesign.Height * 2) + (yPosition-yOffset)
   GAMEMODE.ScoreDesign.Height = GAMEMODE.ScoreDesign.Height / 3
   
   return true
end
hook.Add("HUDDrawScoreBoard", "TTTScoreBoard", HUDDrawScoreBoard)
