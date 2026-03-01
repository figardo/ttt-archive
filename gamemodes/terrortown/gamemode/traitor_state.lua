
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

local function TraitorSort(a,b)
   if not IsValid(a) then return true end
   if not IsValid(b) then return false end

   if a:GetTraitor() then return true end
   if b:GetTraitor() then return false end

   return false
end

function PrintTraitors(ply)
   if not ValidEntity(ply) or ply:IsSuperAdmin() then
      local ps = player.GetAll()
      table.sort(ps, TraitorSort)

      for _, p in pairs(ps) do
         if ValidEntity(p) then
            print(p:GetTraitor() and "TRAITOR" or "Innocent", ":", p:Nick())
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
      table.sort(scored_log, TraitorSort)
      
      print("### Player summary:")

      for id, s in pairs(scored_log) do
         local p = player.GetByUniqueID(id)
         if ValidEntity(p) then
            print(p:Nick() .. (p:GetTraitor() and " [TRAITOR]" or " [inno.]") .. " killed " .. s.innos .. " innocents and " .. s.traitors .. " traitors.")
         end
      end

      print("\n### Full kill report:")

      for k, e in pairs(SCORE.Events) do
         if e.id == EVENT_KILL then
            print(e.att.ni .. (e.att.tr and " [TRAITOR]" or " [inno.]") .. " killed " .. e.vic.ni .. (e.vic.tr and " [TRAITOR]" or " [inno.]"))
         end
      end

   else
      if ValidEntity(ply) then
         ply:PrintMessage(HUD_PRINTCONSOLE, "You do not appear to be RCON or a superadmin!")
      end
   end
end
concommand.Add("ttt_print_adminreport", PrintReport)



