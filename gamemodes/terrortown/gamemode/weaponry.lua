
---- Weapon system, pickup limits, etc

WEAPON_MELEE = 1
WEAPON_PISTOL = 2
WEAPON_HEAVY = 3
WEAPON_NADE = 4
WEAPON_CARRY = 5

wep2type = {
   ["weapon_zm_carry"] = WEAPON_CARRY,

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
   if not ValidEntity(wep) and not ValidEntity(ply) then return end

   local wepclass = wep:GetClass()
   -- Disallow picking up for ammo
   if ply:HasWeapon(wepclass) then
      return false
   elseif not CanCarryWeapon(wepclass, ply:GetWeapons()) then
      return false
   end

   local tr = util.TraceEntity({start=wep:GetPos(), endpos=ply:GetShootPos(), mask=MASK_SOLID}, wep)
--   local tr = util.TraceLine({start=wep:GetPos(), endpos=ply:GetShootPos(), mask=MASK_SOLID})
   if tr.Fraction == 1.0 or tr.Entity == ply then
      wep:SetPos(ply:GetShootPos())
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
   if ValidEntity(wep) then
      -- Weapons apparently not guaranteed to have this
      if wep.SetClip2 then
         wep:SetClip2(1)
      end
      ply:SelectWeapon(wepname)
   end
end

concommand.Add("wepswitch", ForceWeaponSwitch)

---- Weapon dropping

function DropNotifiedWeapon(ply, wep)
   if ValidEntity(ply) and ValidEntity(wep) then
      -- Hack to tell the weapon it's about to be dropped and should do what it
      -- must right now
      if wep.PreDrop then
         wep:PreDrop()
      end

      ply:DropWeapon(wep)
   end
end

function DropActiveWeapon(ply)
   if not ValidEntity(ply) then return end

   local wep = ply:GetActiveWeapon()

   if not ValidEntity(wep) then return end

   local weptype = wep2type[wep:GetClass()]
   if weptype == WEAPON_CARRY or weptype == WEAPON_MELEE then
      return
   end

   DropNotifiedWeapon(ply, wep)
end

concommand.Add("ttt_dropweapon", DropActiveWeapon)