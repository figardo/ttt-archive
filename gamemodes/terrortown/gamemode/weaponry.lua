
---- Weapon system, pickup limits, etc

WEAPON_NONE = 0
WEAPON_MELEE = 1
WEAPON_PISTOL = 2
WEAPON_HEAVY = 3
WEAPON_NADE = 4
WEAPON_CARRY = 5
WEAPON_EQUIP = 6

wep2type = {
   ["weapon_ttt_unarmed"] = WEAPON_NONE,

   ["weapon_zm_carry"] = WEAPON_CARRY,

   ["weapon_zm_improvised"] = WEAPON_MELEE,

   ["weapon_zm_pistol"] = WEAPON_PISTOL,
   ["weapon_zm_revolver"] = WEAPON_PISTOL,

   ["weapon_zm_mac10"] = WEAPON_HEAVY,
   ["weapon_zm_shotgun"] = WEAPON_HEAVY,
   ["weapon_zm_rifle"] = WEAPON_HEAVY,
   ["weapon_zm_sledge"] = WEAPON_HEAVY,
   ["weapon_ttt_m16"] = WEAPON_HEAVY,

   ["weapon_zm_molotov"] = WEAPON_NADE,
   ["weapon_ttt_smokegrenade"] = WEAPON_NADE,

   ["weapon_ttt_c4"] = WEAPON_EQUIP,
   ["weapon_ttt_sipistol"] = WEAPON_EQUIP,
   ["weapon_ttt_flaregun"] = WEAPON_EQUIP,
   ["weapon_ttt_knife"] = WEAPON_EQUIP
};

function TypeForWeapon(class)
   return wep2type[class]
end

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

   -- Disallow pickup of equipment weapons if we already have equipment

   -- REMOVED: it is now allowed to carry multiple equipment bits, as long as
   -- they are not weapons, and the weapon protection is already done through
   -- the slot limits

--   if wep.IsEquipment and ply:HasEquipment() then
--      return false
--   end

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

      wep:PhysWake()
   end
end

function DropActiveWeapon(ply)
   if not ValidEntity(ply) then return end

   local wep = ply:GetActiveWeapon()

   if not ValidEntity(wep) then return end

   if wep.AllowDrop == false then
      return
   end

   local tr = util.QuickTrace(ply:GetShootPos(), ply:GetAimVector() * 32, ply)

   if tr.HitWorld then
      ply:ChatPrint("You have no room here to drop your weapon!")
      return
   end

   DropNotifiedWeapon(ply, wep)
end

concommand.Add("ttt_dropweapon", DropActiveWeapon)


---- Traitor equipment
function OrderEquipment(ply, cmd, args)
   if not ValidEntity(ply) or #args != 1 then return end

   if not ply:IsActiveTraitor() then return end

   if ply:GetCredits() < 1 then
      TraitorMsg(ply, "YOU HAVE NO CREDITS TO SPEND ON EQUIPMENT!")
      return
   end

   -- it's an item if the arg is an id instead of an ent name
   local id = args[1]
   local is_item = tonumber(id)

   if is_item then
      id = tonumber(id)
      if id and EQUIP_NONE < id and id < EQUIP_MAX then
         if not ply:HasEquipmentItem(id) then
            ply:GiveEquipmentItem(id)
         else
            TraitorMsg(ply, "YOU ALREADY OWN THIS EQUIPMENT ITEM!")
            return
         end
      else
         return
      end
   else
      if wep2type[id] == WEAPON_EQUIP then
         -- if we already have an equipment weapon, this one will just drop
         if not ply:HasEquipmentWeapon() then
            local w = ply:Give(id)
            if not ValidEntity(w) then
               -- Give failed for some reason, most likely Source being whiny
               -- about the player's location, so try and spawn it manually.
               w = ents.Create(id)
               if ValidEntity(w) then
                  w:SetPos(ply:GetShootPos())
                  w:Spawn()
               end
            end
         else
            TraitorMsg(ply, "YOU ARE ALREADY CARRYING A SPECIAL WEAPON!")
            return
         end

         -- extra ammo for silenced pistol
         if id == "weapon_ttt_sipistol" then
            ply:GiveAmmo( 16, "Pistol" )
         end
      else
         return
      end
   end

   ply:SubtractCredits(1)

   TraitorMsg(ply, "YOU HAVE RECEIVED YOUR SPECIAL EQUIPMENT.")
end
concommand.Add("ttt_order_equipment", OrderEquipment)

-- Destroy any equipment we have foreverrrr
function DestroyEquipment(ply, cmd, args)
   if not ValidEntity(ply) or not ply:IsActiveTraitor() then return end

   if not ply:HasEquipment() then return end

   if ply:HasEquipmentItem() then
      ply:SetEquipmentItem(EQUIP_NONE)
   else
      for _, wep in pairs(ply:GetWeapons()) do
         if ValidEntity(wep) and wep.IsEquipment then
            wep:Remove()
         end
      end
   end
   
   TraitorMsg(ply, "YOUR SPECIAL EQUIPMENT HAS BEEN DESTROYED.")
end
concommand.Add("ttt_destroy_equipment", DestroyEquipment)

-- Protect against non-TTT weapons that may break the HUD
function WeaponEquip(wep)
   if ValidEntity(wep) then
      local cls = string.sub(wep:GetClass(), 8, 9)
      if cls != "zm" and cls != "tt" then
         wep:Remove()
         return true
      end
   end
end
hook.Add("WeaponEquip", "TTTWeaponEquip", WeaponEquip)


function TestPressure(ply)
   if server_settings.Bool("sv_cheats", false) and ValidEntity(ply) then
      local tr = util.TraceLine(util.GetPlayerTrace(ply))

      local radius = 400
      local phys_force = 1024
      local push_force = 256
      local pos = tr.HitPos

      -- pull physics objects and push players
      for k, target in pairs(ents.FindInSphere(pos, radius)) do
         if ValidEntity(target) then
            local dir = (target:GetPos() - pos):GetNormal()
            local phys = target:GetPhysicsObject()

            if target:IsPlayer() then
               local push = dir * push_force
               push.z = math.max(push.z, push_force)
               target:SetVelocity(target:GetVelocity() + push)
            elseif ValidEntity(phys) then
               phys:ApplyForceCenter(dir * -1 * phys_force)
            end
         end
      end

      local phexp = ents.Create("env_physexplosion")
      phexp:SetPos(pos)
      phexp:SetKeyValue("magnitude", 100) --max
      phexp:SetKeyValue("radius", radius)
      -- 1 = no dmg, 2 = push ply, 4 = push radial, 8 = los, 16 = viewpunch
      phexp:SetKeyValue("spawnflags", 1 + 2)
      phexp:Spawn()
      phexp:Fire("Explode", "", 0.2)
   end
end
concommand.Add("ttt_debug_pressure", TestPressure)
