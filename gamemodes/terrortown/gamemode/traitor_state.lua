
function GetTraitors()
   local trs = {}
   for k,v in ipairs(player.GetAll()) do
      if v:GetTraitor() then table.insert(trs, v) end
   end

   return trs
end

function CountTraitors() return #GetTraitors() end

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

-- Do a full sync of traitor states and lists
function SendFullTraitorUpdate()
   SendTraitorState()
   SendTraitorList(GetTraitorFilter())
end

---- Detective state communication
function SendDetectiveState()
   local innocent_rp = RecipientFilter()
   local det_ids = {}
   for k, v in pairs(player.GetAll()) do
      if not v:GetTraitor() then
         if v:GetDetective() then
            table.insert(det_ids, v:UniqueID())
         end

         innocent_rp:AddPlayer(v)
      end
   end

   -- Tell innocents
   umsg.Start("detective_state", innocent_rp)
   umsg.Bool(false)
   umsg.End()
end

function SendDetectiveList(ply_or_rf)
   local det_ids = {}
   for k, v in pairs(player.GetAll()) do
      if v:GetDetective() then
         if not pred or (pred and pred(v)) then
            table.insert(det_ids, v:EntIndex())
         end
      end
   end

   umsg.Start("detective_list", ply_or_rf)
   local num_dets = #det_ids
   umsg.Char(num_dets)
   for i=1, num_dets do
      umsg.Short(det_ids[i])
   end
   umsg.End()
end

function SendFullDetectiveUpdate()
   SendDetectiveState()
   SendDetectiveList()
end

function SendFullStateUpdate()
   SendFullTraitorUpdate()
   SendFullDetectiveUpdate()
end

---- Console commands

function force_terror(ply)
   if server_settings.Bool("sv_cheats", 0) then
      ply:SetTraitor(false)
      ply:SetDetective(false)
      ply:UnSpectate()
      ply:SetTeam(TEAM_TERROR)

      ply:StripAll()

      ply:Spawn()
      ply:PrintMessage(HUD_PRINTTALK, "You are now on the terrorist team.")

      SendTraitorState()
      SendTraitorList()
   end
end
concommand.Add("ttt_force_terror", force_terror)

function force_traitor(ply)
   if server_settings.Bool("sv_cheats", 0) then
      ply:SetTraitor(true)
      ply:SetDetective(false)

      SendTraitorState()
      SendTraitorList()
   end
end
concommand.Add("ttt_force_traitor", force_traitor)

function force_detective(ply)
   if server_settings.Bool("sv_cheats", 0) then
      ply:SetTraitor(false)
      ply:SetDetective(true)

      SendFullDetectiveUpdate()
   end
end
concommand.Add("ttt_force_detective", force_detective)


function force_spectate(ply, cmd, arg)
   if ValidEntity(ply) then
      if #arg == 1 and tonumber(arg[1]) == 0 then
         ply:SetForceSpec(false)
      else
         ply:Kill()
         GAMEMODE:PlayerSpawnAsSpectator(ply)
         ply:SetTeam(TEAM_SPEC)
         ply:SetTraitor(false)
         ply:SetForceSpec(true)
      end
   end
end
concommand.Add("ttt_spectate", force_spectate)

local function GetPrintFn(ply)
   if IsValid(ply) then
      return function(...)
                local t = ""
                for _, a in ipairs(arg) do
                   t = t .. "\t" .. a
                end
                ply:PrintMessage(HUD_PRINTCONSOLE, t)
             end
   else
      return print
   end
end

local function TraitorSort(a,b)
   if not IsValid(a) then return true end
   if not IsValid(b) then return false end

   if a:GetTraitor() then return true end
   if b:GetTraitor() then return false end

   return false
end

function PrintTraitors(ply)
   if not ValidEntity(ply) or ply:IsSuperAdmin() then
      local pr = GetPrintFn(ply)

      local ps = player.GetAll()
      table.sort(ps, TraitorSort)

      for _, p in pairs(ps) do
         if ValidEntity(p) then
            pr(p:GetTraitor() and "TRAITOR" or "Innocent", ":", p:Nick())
         end
      end
   end
end
concommand.Add("ttt_print_traitors", PrintTraitors)

function PrintGroups(ply)
   local pr = GetPrintFn(ply)

   pr("User", "-", "Group")
   for _, p in pairs(player.GetAll()) do
      pr(p:Nick(), "-", p:GetNWString("UserGroup"))
   end
end
concommand.Add("ttt_print_usergroups", PrintGroups)

function PrintReport(ply)
   local pr = GetPrintFn(ply)

   if not ValidEntity(ply) or ply:IsSuperAdmin() then
      for k, e in pairs(SCORE.Events) do
         if e.id == EVENT_KILL then
            if e.att.uid == -1 then
               pr("<something> killed " .. e.vic.ni .. (e.vic.tr and " [TRAITOR]" or " [inno.]"))
            else
               pr(e.att.ni .. (e.att.tr and " [TRAITOR]" or " [inno.]") .. " killed " .. e.vic.ni .. (e.vic.tr and " [TRAITOR]" or " [inno.]"))
            end
         end
      end
   else
      if ValidEntity(ply) then
         pr("You do not appear to be RCON or a superadmin!")
      end
   end
end
concommand.Add("ttt_print_adminreport", PrintReport)



