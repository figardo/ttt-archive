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

