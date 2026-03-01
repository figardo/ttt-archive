
---- Weapon system, pickup limits, etc

WEAPON_MELEE = 1
WEAPON_PISTOL = 2
WEAPON_HEAVY = 3
WEAPON_NADE = 4
WEAPON_CARRY = 5

wep2type = {
   ["weapon_zm_carry"] = WEAPON_CARRY,

   ["weapon_crowbar"] = WEAPON_MELEE,
   ["weapon_zm_improvised"] = WEAPON_MELEE,

   ["weapon_zm_pistol"] = WEAPON_PISTOL,
   ["weapon_zm_revolver"] = WEAPON_PISTOL,

   ["weapon_zm_mac10"] = WEAPON_HEAVY,
   ["weapon_zm_shotgun"] = WEAPON_HEAVY,
   ["weapon_zm_rifle"] = WEAPON_HEAVY,

--   ["weapon_zm_molotov"] = WEAPON_NADE
};

-- Define what weapons are allowed given a set of carried weapons
function CanCarryWeapon(wep, carried)
   local weptype = wep2type[wep]
   
   for k, v in pairs(carried) do
      if wep2type[v:GetClass()] == weptype then
--         Msg(v:GetClass() .. " is the same type as " .. wep .. "\n")
         return false
      end
   end

   return true
end

-- Prevent players from picking up multiple weapons of the same type etc
function PlayerCanPickupWeapon(ply, wep)
   local wepclass = wep:GetClass()
   -- Disallow picking up for ammo
   if ply:HasWeapon(wepclass) then
      return false
   elseif not CanCarryWeapon(wepclass, ply:GetWeapons()) then
      return false
   end

   return true
end

hook.Add("PlayerCanPickupWeapon", "TTTPlayerCanPickupWeapon", PlayerCanPickupWeapon)

---- Weapon switching
function ForceWeaponSwitch(ply, cmd, args)
   -- Turns out even SelectWeapon refuses to switch to empty guns, gah.
   -- Worked around it by giving every weapon a single Clip2 round.
   -- Works because no weapon uses those.
   local wepname = args[1]
   local wep = ply:GetWeapon(wepname)
   if wep then
      wep:SetClip2(1)
      ply:SelectWeapon(wepname)
   end
end

concommand.Add("wepswitch", ForceWeaponSwitch)

---- Weapon dropping

function DropActiveWeapon(ply)
   local wep = ply:GetActiveWeapon()
   local weptype = wep2type[wep:GetClass()]
   if weptype == WEAPON_CARRY then
      return
   end

   ply:DropWeapon(wep)
end

concommand.Add("ttt_dropweapon", DropActiveWeapon)