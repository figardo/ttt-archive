-- Random stuff

if not util then return end

local math = math
local string = string
local table = table
local pairs = pairs

-- attempts to get the weapon used from a DamageInfo instance
-- needed because the GetAmmoType value is useless
function util.WeaponFromDamage(dmg)
   local inf = dmg:GetInflictor()
   local wep = nil
   if IsValid(inf) then
      if inf:IsWeapon() or inf.Projectile then
         wep = inf
      elseif inf:IsPlayer() then
         wep = inf:GetActiveWeapon()
         if not IsValid(wep) then
            -- this may have been a dying shot, in which case we need a
            -- workaround to find the weapon because it was dropped on death
            wep = IsValid(inf.dying_wep) and inf.dying_wep or nil
         end
      end
   end

   return wep
end


function util.GetAlivePlayers()
   local alive = {}
   for k, p in pairs(player.GetAll()) do
      if IsValid(p) and p:Alive() and p:IsTerror() then
         table.insert(alive, p)
      end
   end

   return alive
end

function util.GetNextAlivePlayer(ply)
   local alive = util.GetAlivePlayers()
   
   if #alive < 1 then return nil end

   local prev = nil
   local choice = nil

   if IsValid(ply) then
      for k,p in pairs(alive) do
         if prev == ply then
            choice = p
         end

         prev = p
      end
   end

   if not IsValid(choice) then
      choice = alive[1]
   end

   return choice
end

-- Uppercases the first character only
function util.Capitalize(str)
   return string.upper(string.sub(str, 1, 1)) .. string.sub(str, 2)
end

-- Color unpacking
function clr(color) return color.r, color.g, color.b, color.a; end

function AccessorFuncDT(tbl, varname, name)
   tbl["Get" .. name] = function(s) return s.dt[varname] end
   tbl["Set" .. name] = function(s, v) s.dt[varname] = v end
end

if SERVER then
   function util.SendTable(umsgname, ply_or_filter, tbl, type)
      umsg.Start(umsgname, ply_or_filter)
      umsg.Char(table.Count(tbl))
      for k,v in pairs(tbl) do
         umsg[type](v)
      end
      umsg.End()
   end
end

function util.PaintDown(start, effname, ignore)
   local btrace = {start=start, endpos=(start + Vector(0,0,-256)), filter=ignore, mask=MASK_SOLID}

   local btr = util.TraceLine(btrace)
   util.Decal(effname, btr.HitPos+btr.HitNormal, btr.HitPos-btr.HitNormal)
end

local function DoBleed(ent)
   if not IsValid(ent) or (ent:IsPlayer() and (not ent:Alive() or not ent:IsTerror())) then
      return
   end

   local jitter = VectorRand() * 30
   jitter.z = 20

   util.PaintDown(ent:GetPos() + jitter, "Blood", ent)
end

-- Something hurt us, start bleeding for a bit depending on the amount
function util.StartBleeding(ent, dmg, t)
   if dmg < 5 or not IsValid(ent) then
      return
   end

   if ent:IsPlayer() and (not ent:Alive() or not ent:IsTerror()) then
      return
   end

   local times = math.Clamp(math.Round(dmg / 15), 1, 20)

   local delay = math.Clamp(t / times , 0.1, 2)

   if ent:IsPlayer() then
      times = times * 2
      delay = delay / 2
   end 

   timer.Create("bleed" .. ent:EntIndex(), delay, times, DoBleed, ent)
end

-- Useful default behaviour for semi-modal DFrames
function util.BasicKeyHandler(pnl, kc)
   -- passthrough F5
   if kc == KEY_F5 then
      RunConsoleCommand("jpeg")
   else
      pnl:Close()
   end
end

function util.UnbridledHateForULX()
   -- urk
   local hooks = hook.GetTable()
   if hooks and hooks["PlayerSay"] and hooks["PlayerSay"]["ULXMeCheck"] then
      hook.Remove("PlayerSay", "ULXMeCheck")
      MsgN("TTT: Automatically removed ULX /me chat hook...")
   end
end


-- Lua does not have bit twiddling, so gotta do something more clunky
-- these are the numeric values for all DMG_ enum values
-- thinking about it I could've just used the DMG_ names directly but oh well

-- The reason we need this at all instead of using CTakeDamageInfo:IsDamageType
-- is that we need it after sending the damage value over the network to the
-- client, where we do not have the TakeDamageInfo available.
local dmgenum = {
   536870912,
   268435456,
   134217728,
   67108864,
   33554432,
   16777216,
   8388608,
   4194304,
   2097152,
   1048576,
   524288,
   262144,
   131072,
   65536,
   32768,
   16384,
   8192,
   4096,
   2048,
   1024,
   512,
   256,
   128,
   64,
   32,
   16,
   8,
   4,
   2,
   1,
   0
};

-- the pain... the pain...
function util.HasDamageBit(dmg, bit)
   local r = 0
   local d = 0
   for i=1, #dmgenum do -- supposed to be the fastest way
      d = dmgenum[i]
      r = dmg - d
      if r >= 0 then
         if d == bit then 
            return true 
         end

         dmg = r
      else
         if d == bit then 
            return false
         end
      end
   end
end

-- Nice Fisher-Yates implementation, from Wikipedia
local rand = math.random
function table.Shuffle(t)
  local n = #t
 
  while n > 2 do
    -- n is now the last pertinent index
    local k = rand(n) -- 1 <= k <= n
    -- Quick swap
    t[n], t[k] = t[k], t[n]
    n = n - 1
  end
 
  return t
end

-- Override with nil check
function table.HasValue(tbl, val)
   if not tbl then return end

   for k, v in pairs(tbl) do
      if v == val then return true end
   end
   return false
end
