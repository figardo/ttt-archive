
include("shared.lua")

COLOR_WHITE = Color(255,255,255,255)
COLOR_BLACK = Color(0,0,0,255)
COLOR_GREEN = Color(0,255,0,255)
COLOR_RED = Color(255, 0, 0, 255)
COLOR_YELLOW = Color(200, 200, 0, 255)
COLOR_LGRAY = Color(200, 200, 200, 255)
COLOR_BLUE = Color(0,0,255, 255)

-- Globals that will be set by umsgs in cl_init, used in cl_hud etc
cl_traitor_ids = {}
cl_kill_ids = {}

include("scoring_shd.lua")
include("util.lua")
include("player_ext_shd.lua")

include("vgui/SimpleIcon.lua")
include("vgui/ProgressBar.lua")

include("cl_radio.lua")
include("cl_disguise.lua")
include("cl_targetid.lua")
include("cl_search.lua")
include("cl_radar.lua")
include("cl_scoreboard.lua")
include("cl_help.lua")
include("cl_hud.lua")
include("cl_msgstack.lua")
include("cl_hudpickup.lua")
include("cl_keys.lua")
include("cl_wepswitch.lua")
include("cl_scoring.lua")
include("cl_popups.lua")
include("cl_equip.lua")
include("cl_voice.lua")

function GM:Initialize()
   GAMEMODE.round_state = ROUND_WAIT

   -- sync our spec setting
   timer.Simple(0.1, RunConsoleCommand, "ttt_spectate", GetConVar("ttt_spectator_mode"):GetInt())

   if not SinglePlayer() then
      timer.Create("idlecheck", 5, 0, CheckIdle)
   end

   self.BaseClass:Initialize()
end

KARMA = {}
function KARMA.IsEnabled() return GetGlobalBool("ttt_karma", false) end

function GetRoundState() return GAMEMODE.round_state end

function RoundStateChange(o, n)
   if n == ROUND_PREP then
      ClearClientState()
      CleanUpMap()
   elseif n == ROUND_ACTIVE then
      CycleMuteState(MUTE_NONE)
   end

   -- whatever round state we get, clear out the voice flags
   for k,v in pairs(player.GetAll()) do
      v.traitor_gvoice = true
   end
end

-- Traitor state communication
local function ReceiveTraitorState(um)
   local state = um:ReadBool()

   Msg(state and "You are a traitor.\n" or "You are NOT a traitor.\n")

   LocalPlayer():SetTraitor(state)

   -- Clean out any old traitor ids if we have any, to avoid scoreboard showing
   -- them
   if not state then
      cl_traitor_ids = {}
   end
end
usermessage.Hook("traitor_state", ReceiveTraitorState)

local function ReceiveTraitorList(um)
   local num_traitors = um:ReadChar()
   if LocalPlayer().is_traitor then
      Msg("Traitor count: " .. num_traitors .. "\n")
   else
      Msg("Confirmed traitor count: " .. num_traitors .. "\n")
   end

   -- This should not be necessary, but I have had a report of traitor state
   -- persisting across rounds.
   for _, ply in pairs(player.GetAll()) do
      ply.is_traitor = nil
   end

   local traitors = {}
   for i=1, num_traitors do
      traitors[i] = um:ReadShort()

      local ply = player.GetByID(traitors[i])
      if ValidEntity(ply) then
         Msg("  Traitor: " .. ply:Nick() .. "\n")

         ply.is_traitor = true
         ply.traitor_gvoice = false -- assume traitorchat by default
      else
         Msg("  Traitor: <no player found for id, disconnected?>\n")
      end
   end

   cl_traitor_ids = traitors
end
usermessage.Hook("traitor_list", ReceiveTraitorList)


-- Round state comm
local function ReceiveRoundState(um)
   local o = GetRoundState()
   GAMEMODE.round_state = um:ReadChar()

   RoundStateChange(o, GAMEMODE.round_state)

   Msg("Round state: " .. FormatRoundState() .. "\n")
end
usermessage.Hook("round_state", ReceiveRoundState)

-- Game state message channel
local function ReceiveGameMsg(um)
   local text = um:ReadString()
   local special = um:ReadBool()

   print(text)

   MSTACK:AddMessage(text, special)
end
usermessage.Hook("game_msg", ReceiveGameMsg)

-- Cleanup at start of new round
function ClearClientState()
   -- TODO: ought to move these into LocalPlayer
   cl_traitor_ids = {}
   cl_kill_ids = {}

   CLSCORE:ClearPanel()

   local client = LocalPlayer()
   client.is_traitor = false
   client.cl_equipment_items = {}
   client.cl_credits = 0
   client.cl_bought = {}
   client.last_id = nil
   client.radio = nil

   for _, p in pairs(player.GetAll()) do
      if IsValid(p) then
         p.sb_tag = nil
         p.is_traitor = nil
      end
   end

   CycleMuteState(MUTE_NONE)
   RunConsoleCommand("ttt_mute_team_check", 0)

   RADAR:Clear()
end

function CleanUpMap()
   -- Ragdolls sometimes stay around
   for k, ent in pairs(ents.FindByClass("prop_ragdoll")) do
      if ValidEntity(ent) and ent:GetNWString("nick", "") != "" then
         ent:SetNoDraw(true)
         ent:SetSolid(SOLID_NONE)
         ent:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
      end
   end

   -- Kill all decals including sprays, which need a second clear
   RunConsoleCommand("r_cleardecals")
   RunConsoleCommand("r_cleardecals")
end

function GM:ShouldDrawLocalPlayer(ply) return false end

function GM:Tick()
   WSWITCH:Think()
   RADIO:StoreTarget()
end


-- Simple client-based idle checking
local idle = {ang = nil, pos = nil, mx = 0, my = 0, t = 0}
function CheckIdle()
   local client = LocalPlayer()
   if not IsValid(client) then return end

   if not idle.ang or not idle.pos then
      -- init things
      idle.ang = client:GetAngles()
      idle.pos = client:GetPos()
      idle.mx = gui.MouseX()
      idle.my = gui.MouseY()
      idle.t = CurTime()

      return
   end

   if GetRoundState() == ROUND_ACTIVE and client:IsTerror() and client:Alive() then
      local idle_limit = GetGlobalInt("ttt_idle_limit", 300)

      if client:GetAngles() != idle.ang then
         -- Normal players will move their viewing angles all the time
         idle.ang = client:GetAngles()
         idle.t = CurTime()
      elseif gui.MouseX() != idle.mx or gui.MouseY() != idle.my then
         -- Players in eg. the Help will move their mouse occasionally
         idle.mx = gui.MouseX()
         idle.my = gui.MouseY()
         idle.t = CurTime()
      elseif client:GetPos():Distance(idle.pos) > 10 then
         -- Even if players don't move their mouse, they might still walk
         idle.pos = client:GetPos()
         idle.t = CurTime()
      elseif CurTime() > (idle.t + idle_limit) then
         RunConsoleCommand("say", "AUTOMATED MESSAGE: I have been moved to the Spectator team because I was idle/AFK.")
         RunConsoleCommand("ttt_spectator_mode", 1)
         Derma_Query("You were idle for " .. idle_limit .. " seconds and were moved into Spectator-only mode as a result. While you are in this mode, you will not spawn when a new round starts.\nYou can toggle Spectator-only mode at any time by pressing F1 and (un)checking the box in the Settings tab. You can also choose to disable it right now.",
                     "Idle",
                     "OK, do nothing", function()
                                          gui.EnableScreenClicker(false)
                                       end,
                     "OK, disable Spectator-only mode for me now", function()
                                                                 RunConsoleCommand("ttt_spectator_mode", "0")
                                                                 gui.EnableScreenClicker(false)
                                                              end)
         gui.EnableScreenClicker(true)
      elseif CurTime() > (idle.t + (idle_limit / 2)) then
         -- will repeat
         MSTACK:AddMessage("WARNING: YOU APPEAR TO BE IDLE/AFK, AND WILL BE MADE TO SPECTATE UNLESS YOU SHOW ACTIVITY!")
      end
   end
end

