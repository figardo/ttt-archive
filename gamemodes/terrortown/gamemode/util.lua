-- Random stuff

if not util then return end

-- attempts to get the weapon used from a DamageInfo instance
-- needed because the GetAmmoType value is useless
function util.WeaponFromDamage(dmg)
   local inf = dmg:GetInflictor()
   local wep = nil
   if ValidEntity(inf) then
      if inf:IsWeapon() or inf.Projectile then
         wep = inf
      elseif inf:IsPlayer() then
         wep = inf:GetActiveWeapon()
         if not ValidEntity(wep) then
            wep = nil
         end
      end
   end

   return wep
end


function util.GetAlivePlayers()
   local alive = {}
   for k, p in pairs(player.GetAll()) do
      if ValidEntity(p) and p:Alive() and p:IsTerror() then
         table.insert(alive, p)
      end
   end

   return alive
end

function util.UnbridledHateForULX()
   -- urk
   local hooks = hook.GetTable()
   if hooks and hooks["PlayerSay"] and hooks["PlayerSay"]["ULXMeCheck"] then
      hook.Remove("PlayerSay", "ULXMeCheck")
      Msg("TTT: Automatically removed ULX /me chat hook...")
   end
end


-- Lua does not have bit twiddling, so gotta do something more clunky
-- these are the numeric values for all DMG_ enum values
-- thinking about it I could've just used the DMG_ names directly but oh well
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
   for _, d in pairs(dmgenum) do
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