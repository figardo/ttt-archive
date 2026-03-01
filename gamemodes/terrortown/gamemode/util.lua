-- Random stuff

if not util then return end

-- attempts to get the weapon used from a DamageInfo instance
-- needed because the GetAmmoType value is useless
function util.WeaponFromDamage(dmg)
   local inf = dmg:GetInflictor()
   local wep = nil
   if ValidEntity(inf) then
      if inf:IsWeapon() then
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