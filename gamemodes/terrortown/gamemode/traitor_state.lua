
---- Traitor state communication

-- Send every player their traitor state
function SendTraitorState()
   -- Sort into RPs, faster than doing two GetPlayerFilter calls
   local innocent_rp = RecipientFilter()
   local traitor_rp = RecipientFilter()
   local traitor_ids = {}
   for k, v in pairs(player.GetAll()) do
      if v.is_traitor then
         traitor_rp:AddPlayer(v)
         table.insert(traitor_ids, v:UniqueID())
      else
         innocent_rp:AddPlayer(v)
      end
   end

   -- Tell innocents
   umsg.Start("traitor_state", innocent_rp)
   umsg.Bool(false)
   umsg.End()

   -- Tell traitors
   umsg.Start("traitor_state", traitor_rp)
   umsg.Bool(true)
   umsg.End()
end

-- Tell traitors about other traitors

-- Only way to identify players on client is by entidx, which is not unique. All
-- we can do about this is re-send the list whenever a player connects or
-- disconnects
function SendTraitorList(ply_or_rf, pred)
   local traitor_ids = {}
   for k, v in pairs(player.GetAll()) do
      if v:GetTraitor() then
         if not pred or (pred and pred(v)) then
            table.insert(traitor_ids, v:EntIndex())
         end
      end
   end

   umsg.Start("traitor_list", ply_or_rf)
   local num_traitors = #traitor_ids
   umsg.Char(num_traitors)
   for i=1, num_traitors do
      umsg.Short(traitor_ids[i])
   end
   umsg.End()
end

function SendConfirmedTraitors(ply_or_rf)
   SendTraitorList(ply_or_rf, function(p) return p:GetNWBool("body_found") end)
end

---- Console commands

function force_terror(ply)
   if server_settings.Bool("sv_cheats", 0) then
      ply.is_traitor = false
      ply:UnSpectate()
      ply:SetTeam(TEAM_TERROR)

      ply:StripAll()

      ply:Spawn()
      ply:PrintMessage(HUD_PRINTTALK, "You are now on the terrorist team.")

      SendTraitorState()
      SendTraitorList()
   end
end

function force_traitor(ply)
   if server_settings.Bool("sv_cheats", 0) then
      ply.is_traitor = true
      am_i_traitor(ply)

      SendTraitorState()
      SendTraitorList()
   end
end

function am_i_traitor(ply)
   if ply:Team() == TEAM_SPEC then
      ply:PrintMessage(HUD_PRINTCENTER, "You are not even alive!")
      return
   end

   if ply.is_traitor then
      ply:PrintMessage(HUD_PRINTCENTER, "You are a traitor! Kill them all!")
   else
      ply:PrintMessage(HUD_PRINTCENTER, "You are innocent! Be on your guard!")
   end
end

function force_spectate(ply, cmd, arg)
   if ValidEntity(ply) then
      if #arg == 1 and arg[1] == "0" then
         ply:SetForceSpec(false)
      else
         GAMEMODE:PlayerSpawnAsSpectator(ply)
         ply:SetTeam(TEAM_SPEC)
         ply:SetTraitor(false)
         ply:SetForceSpec(true)
      end
   end
end

concommand.Add("ttt_force_terror", force_terror)
concommand.Add("ttt_force_traitor", force_traitor)

concommand.Add("ttt_am_i_traitor", am_i_traitor)

concommand.Add("ttt_spectate", force_spectate)

function PrintTraitors(ply)
   if not ValidEntity(ply) or ply:IsSuperAdmin() then
      for _, p in pairs(player.GetAll()) do
         if ValidEntity(p) then
            print(p:Nick(), "is", p:GetTraitor() and "TRAITOR" or "innocent")
         end
      end
   end
end
concommand.Add("ttt_print_traitors", PrintTraitors)

function PrintGroups()
   print("User", "-", "Group")
   for _, p in pairs(player.GetAll()) do
      print(p:Nick(), "-", p:GetNWString("UserGroup"))
   end
end
concommand.Add("ttt_print_usergroups", PrintGroups)

function PrintReport(ply)
   if not ValidEntity(ply) or ply:IsSuperAdmin() then
      local scores = {}
      for k, p in pairs(player.GetAll()) do
         scores[p:UniqueID()] = {}
      end

      local scored_log = ScoreEventLog(SCORE.Events, scores) 
      for id, s in pairs(scored_log) do
         local p = player.GetByUniqueID(id)
         if ValidEntity(p) then
            print(p:Nick() .. (p:GetTraitor() and " [TRAITOR]" or " [inno.]") .. " killed " .. s.innos .. " innocents and " .. s.traitors .. " traitors.")
         end
      end
   else
      if ValidEntity(ply) then
         ply:PrintMessage(HUD_PRINTCONSOLE, "You do not appear to be RCON or a superadmin!")
      end
   end
end
concommand.Add("ttt_print_adminreport", PrintReport)

-- Debug
function windebug()
   local win = CheckForWin()
   if win == WIN_NONE then
      print("windebug: TTT thinks no one should win right now")
   elseif win == WIN_TRAITOR then
      print("windebug: TTT thinks traitors have won")
   elseif win == WIN_INNOCENT then
      print("windebug: TTT thinks innocent have won")
   end

   if GetConVar("ttt_debug_preventwin"):GetBool() then
      print("windebug: the ttt_debug_preventwin cvar is turned on, preventing a win")
   end

   local traitor_alive = false
   local innocent_alive = false
   for k,v in pairs(player.GetAll()) do
      if v:Alive() then
         if v.is_traitor then
            print("windebug: a traitor is alive:", v:Nick())
            traitor_alive = true
         else
            print("windebug: an innocent is alive:", v:Nick())
            innocent_alive = true
         end
      end

      if traitor_alive and innocent_alive then
         print("windebug: both teams have a living player")
      end
   end
end

concommand.Add("ttt_debug_wincondition", windebug)

