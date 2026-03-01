include("shared.lua")

COLOR_WHITE = Color(255,255,255,255)
COLOR_BLACK = Color(0,0,0,255)
COLOR_GREEN = Color(0,255,0,255)
COLOR_RED = Color(255, 0, 0, 255)
COLOR_LGRAY = Color(200, 200, 200, 255)

-- Color unpacking
function clr(color) return color.r, color.g, color.b, color.a; end

-- Globals that will be set by umsgs in cl_init, used in cl_hud etc
cl_traitor_ids = {}
cl_kill_ids = {}

-- Testing:
--include("cl_blood.lua")

include("scoring_shd.lua")
include("util.lua")
include("player_ext_shd.lua")

include("vgui/SimpleIcon.lua")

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

local function ClientInit()
   GAMEMODE.round_state = ROUND_WAIT
   GAMEMODE.round_end = -1
end
hook.Add("Initialize", "TTTClientInit", ClientInit)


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
      v.traitorvoice = false
   end
end

-- Traitor state communication
local function traitor_state_hook(um)
   local state = um:ReadBool()

   Msg(state and "You are a traitor.\n" or "You are NOT a traitor.\n")

   local client = LocalPlayer()
   client.is_traitor = state

   -- Clean out any old traitor ids if we have any, to avoid scoreboard showing them
   if not state then
      cl_traitor_ids = {}
   end
end
usermessage.Hook("traitor_state", traitor_state_hook)

local function traitor_list_hook(um)
   local num_traitors = um:ReadChar()
   if LocalPlayer().is_traitor then
      Msg("Traitor count: " .. num_traitors .. "\n")
   else
      Msg("Confirmed traitor count: " .. num_traitors .. "\n")
   end

   local traitors = {}
   for i=1, num_traitors do
      traitors[i] = um:ReadShort()

      local ply = player.GetByID(traitors[i])
      if ValidEntity(ply) then
         Msg("  Traitor: " .. ply:Nick() .. "\n")
      else
         Msg("  Traitor: <no player found for id, disconnected?>\n")
      end
   end

   cl_traitor_ids = traitors
end
usermessage.Hook("traitor_list", traitor_list_hook)


-- Round state comm
local function round_state_hook(um)
   local o = GetRoundState()
   GAMEMODE.round_state = um:ReadChar()

   RoundStateChange(o, GAMEMODE.round_state)

   Msg("Round state: " .. FormatRoundState() .. "\n")
end
usermessage.Hook("round_state", round_state_hook)

local function round_end_hook(um)
   local t = um:ReadLong()
   
   Msg("Round endtime is in " .. math.Round(t - CurTime()) .. " seconds\n")

   GAMEMODE.round_end = t
end
usermessage.Hook("round_end", round_end_hook)


-- Game state message channel
local function game_msg_hook(um)
   local text = um:ReadString()
   local special = um:ReadBool()

   print(text)

   MSTACK:AddMessage(text, special)
end
usermessage.Hook("game_msg", game_msg_hook)

-- Cleanup at start of new round
function ClearClientState()
   cl_traitor_ids = {}
   cl_kill_ids = {}

   CLSCORE:ClearPanel()

   LocalPlayer().is_traitor = false
   LocalPlayer().cl_equipment_items = {}
   LocalPlayer().cl_credits = 0

   CycleMuteState(MUTE_NONE)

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

-- Overrides

local healthcolors = {
   healthy= Color(0,255,0,255),
   hurt= Color(170,230,10,255),
   wounded= Color(230,215,10,255),
   badwound= Color(255,140,0,255),
   death=Color(255,0,0,255),
   rag=Color(200,200,200,255)
}

local function HealthToString(health)
   if health > 90 then
      return "Healthy", healthcolors.healthy
   elseif health > 70 then
      return "Hurt", healthcolors.hurt
   elseif health > 45 then
      return "Wounded", healthcolors.wounded
   elseif health > 20 then
      return "Badly Wounded", healthcolors.badwound
   else
      return "Near Death", healthcolors.death
   end
end

local ClassHint = {
   prop_ragdoll = {name="Corpse", hint="USE to search. WALK + USE to search covertly."},
   ttt_c4 = {name="C4", hint="USE to arm or disarm."}
};

---- TargetID
local ring_tex = surface.GetTextureID("effects/select_ring")
function GM:HUDDrawTargetID()
   local client = LocalPlayer()
--   local tr = utilx.GetPlayerTrace(client, client:GetCursorAimVector())
--   local trace = util.TraceLine(tr)
   local trace = client:GetEyeTraceNoCursor()
  
   if (not trace.Hit) or (not trace.HitNonWorld) then return end

   local target_traitor = false
   local text = nil
   local ent = trace.Entity
   local cls = ent:GetClass()
   local hint = ClassHint[cls]
   if ent:IsPlayer() then
      text = ent:Nick()

      if client.is_traitor and GAMEMODE.round_state == ROUND_ACTIVE then
         target_traitor = table.HasValue(cl_traitor_ids, ent:EntIndex())
      end
   elseif cls == "prop_ragdoll" then
      -- only show this if the ragdoll has a nick, else it could be a mattress
      if ent:GetNWString("nick", false) == false then return end

      if ent:GetNWBool("found", false) or not DetectiveMode() then
         text = ent:GetNWString("nick", "A Terrorist")
      else
         text = "Unidentified body"
      end
   elseif not hint then
      return
   end

   local x_orig = ScrW() / 2.0
   local x = x_orig
   local y = ScrH() / 2.0

   if target_traitor then
      surface.SetTexture(ring_tex)
      surface.SetDrawColor(0, 255, 0, 200)
      surface.DrawTexturedRect(x-32, y-32, 64, 64)
   end

   y = y + 30

   local font = "TargetID"
   surface.SetFont( font )

   -- Draw main title, ie. nickname
   if text then
      local w, h = surface.GetTextSize( text )

      x = x - w / 2
   
      draw.SimpleText( text, font, x+1, y+1, COLOR_BLACK )
      draw.SimpleText( text, font, x, y, COLOR_WHITE )
	
      y = y + h + 5
   end
   
   -- Draw subtitle: health or type
   local clr = healthcolors.rag
   if trace.Entity:IsPlayer() then
      text, clr = HealthToString(trace.Entity:Health())
   elseif hint then
      text = hint.name
   else
      return
   end
   font = "TargetIDSmall"
	
   surface.SetFont( font )
   local w, h = surface.GetTextSize( text )
   x = x_orig - w / 2
   
   draw.SimpleText( text, font, x+1, y+1, COLOR_BLACK )
   draw.SimpleText( text, font, x, y, clr )

   -- Draw key hint
   if hint then
      text = hint.hint
      local w, h = surface.GetTextSize(text)
      x = x_orig - w / 2
      y = y + h + 5
      draw.SimpleText( text, font, x+1, y+1, COLOR_BLACK )
      draw.SimpleText( text, font, x, y, COLOR_LGRAY )      
   end

   -- Draw player hint
   if target_traitor then
      text = "Fellow traitor"
      local w, h = surface.GetTextSize( text )
      x = x_orig - w / 2
      y = y + h + 5

      draw.SimpleText( text, font, x+1, y+1, COLOR_BLACK )
      draw.SimpleText( text, font, x, y, COLOR_GREEN )      
   end
end

function ChatText(idx, name, text, type)
   if idx == 0 and type == "none" then
      if string.sub(text, 1, 9) == "(TRAITOR)" then
         -- do some extra handling because of our weird chat features
         -- based on base gamemode's playerchat
         local tab = {}
         
         -- (TRAITOR) nickname<TAB>text 
         local nick, text_only = string.match(text, "%(TRAITOR%) (.-)\t(.*)")
         
         table.insert( tab, Color( 255, 30, 40 ) )
         table.insert( tab, "(TRAITOR) " )
         
         table.insert( tab, Color( 255, 200, 20) )
         table.insert( tab, nick)

         table.insert( tab, Color( 255, 255, 255 ) )
         table.insert( tab, ": ".. text_only )
         
         chat.AddText( unpack(tab) )

         return true
      elseif string.sub(text, 1, 12) == "(LAST WORDS)" then
         local tab = {}
         
         -- (LAST WORDS) nickname<TAB>text 
         local nick, text_only = string.match(text, "%(LAST WORDS%) (.-)\t(.*)")
         
         table.insert( tab, Color( 150, 150, 150 ) )
         table.insert( tab, "(LAST WORDS) " )
         
         table.insert( tab, Color( 0, 200, 0) )
         table.insert( tab, nick)

         table.insert( tab, Color( 255, 255, 255 ) )
         table.insert( tab, ": ".. text_only )
         
         chat.AddText( unpack(tab) )

         return true
      end
   end
end
hook.Add("ChatText", "TTTChatText", ChatText)

local hintedmumble = false
function OnPlayerChat( ply, text, teamchat, dead )

   -- Mumble hint
   if not hintedmumble and not teamchat and ValidEntity(ply) and (dead or ply:Team() == TEAM_SPEC) then
      if string.sub(text, 1, 8) == "[MUMBLED" then
         chat.AddText(Color(200, 200, 0, 255), "HINT: When spectating, use team chat to chat to fellow spectators without mumbling.")
         hintedmumble = true
      end
   end
end
hook.Add( "OnPlayerChat", "TTTOnPlayerChat", OnPlayerChat)

local last_chat = ""
function ChatTextChanged(text)
   last_chat = text
end
hook.Add("ChatTextChanged", "TTTChatTextChanged", ChatTextChanged)

function ChatInterrupt(um)
   local id = um:ReadLong()

   if last_chat != "" then
      RunConsoleCommand("deathsay", tostring(id), last_chat)
   end
end
usermessage.Hook("interrupt_chat", ChatInterrupt)

--function TestConCom(size)
--   local data = ""
--
--   for i=100,(99 + size) do
--      data = data .. tostring(i) .. "\t" .. tostring(i + 100) .. "\n"
--   end
--
--   data = string.sub(data, 1, -2)
--
--
--   print("Sending string of size:", string.len(data))
--
--   RunConsoleCommand("__t", data)
--end