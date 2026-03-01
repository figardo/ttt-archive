
function GetTraitors()
   local trs = {}
   for k,v in ipairs(player.GetAll()) do
      if v:GetTraitor() then table.insert(trs, v) end
   end

   return trs
end

function CountTraitors() return #GetTraitors() end

---- Role state communication

-- Send every player their role
function SendPlayerRoles()
   for k, v in pairs(player.GetAll()) do
      umsg.Start("ttt_role", v)
      umsg.Char(v:GetRole())
      umsg.End()      
   end
end


function SendRoleList(role, ply_or_rf, pred)
   local role_ids = {}
   for k, v in pairs(player.GetAll()) do
      if v:IsRole(role) then
         if not pred or (pred and pred(v)) then
            table.insert(role_ids, v:EntIndex())
         end
      end
   end

   umsg.Start("role_list", ply_or_rf)
   -- send what kind of list this is
   umsg.Char(role)

   -- list contents
   local num_ids = #role_ids
   umsg.Char(num_ids)
   for i=1, num_ids do
      umsg.Short(role_ids[i])
   end
   umsg.End()
end

-- Tell traitors about other traitors

function SendTraitorList(ply_or_rf, pred) SendRoleList(ROLE_TRAITOR, ply_or_rf, pred) end
function SendDetectiveList(ply_or_rf) SendRoleList(ROLE_DETECTIVE, ply_or_rf) end
function SendInnocentList(ply_or_rf) SendRoleList(ROLE_INNOCENT, ply_or_rf) end

function SendConfirmedTraitors(ply_or_rf)
   SendTraitorList(ply_or_rf, function(p) return p:GetNWBool("body_found") end)
end

function SendFullStateUpdate()
   SendPlayerRoles()
   SendTraitorList(GetTraitorFilter())
   SendDetectiveList()
   -- not useful to sync confirmed traitors here
end

function SendRoleReset(ply_or_rf)
   local plys = player.GetAll()
   umsg.Start("role_list", ply_or_rf)
   umsg.Char(ROLE_INNOCENT)
   umsg.Char(#plys)
   for k, v in pairs(plys) do
      umsg.Short(v:EntIndex())
   end
   umsg.End()
end

---- Console commands

function force_terror(ply)
   if server_settings.Bool("sv_cheats", 0) then
      ply:SetRole(ROLE_INNOCENT)
      ply:UnSpectate()
      ply:SetTeam(TEAM_TERROR)

      ply:StripAll()

      ply:Spawn()
      ply:PrintMessage(HUD_PRINTTALK, "You are now on the terrorist team.")

      SendFullStateUpdate()
   end
end
concommand.Add("ttt_force_terror", force_terror)

function force_traitor(ply)
   if server_settings.Bool("sv_cheats", 0) then
      ply:SetRole(ROLE_TRAITOR)

      SendFullStateUpdate()
   end
end
concommand.Add("ttt_force_traitor", force_traitor)

function force_detective(ply)
   if server_settings.Bool("sv_cheats", 0) then
      ply:SetRole(ROLE_DETECTIVE)

      SendFullStateUpdate()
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
         ply:SetRole(ROLE_INNOCENT)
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



