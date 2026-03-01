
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
   ["weapon_ttt_confgrenade"] = WEAPON_NADE,

   ["weapon_ttt_c4"] = WEAPON_EQUIP,
   ["weapon_ttt_sipistol"] = WEAPON_EQUIP,
   ["weapon_ttt_flaregun"] = WEAPON_EQUIP,
   ["weapon_ttt_phammer"] = WEAPON_EQUIP,
   ["weapon_ttt_knife"] = WEAPON_EQUIP,
   ["weapon_ttt_radio"] = WEAPON_EQUIP,
   ["weapon_ttt_defuser"] = WEAPON_EQUIP,
   ["weapon_ttt_wtester"] = WEAPON_EQUIP,
   ["weapon_ttt_beacon"] = WEAPON_EQUIP,
   ["weapon_ttt_health_station"] = WEAPON_EQUIP,
   ["weapon_ttt_binoculars"] = WEAPON_EQUIP,
   ["weapon_ttt_teleport"] = WEAPON_EQUIP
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
function GM:PlayerCanPickupWeapon(ply, wep)
   if not ValidEntity(wep) and not ValidEntity(ply) then return end

   local wepclass = wep:GetClass()
   -- Disallow picking up for ammo
   if ply:HasWeapon(wepclass) then
      return false
   elseif not CanCarryWeapon(wepclass, ply:GetWeapons()) then
      return false
   elseif (wep2type[wepclass] == WEAPON_EQUIP) and wep.IsDropped and not ply:KeyDown(IN_USE) then
      return false
   end

   local tr = util.TraceEntity({start=wep:GetPos(), endpos=ply:GetShootPos(), mask=MASK_SOLID}, wep)
--   local tr = util.TraceLine({start=wep:GetPos(), endpos=ply:GetShootPos(), mask=MASK_SOLID})
   if tr.Fraction == 1.0 or tr.Entity == ply then
      wep:SetPos(ply:GetShootPos())
   end

   return true
end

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

      -- Tag this weapon as dropped, so that if it's a special weapon we do not
      -- auto-pickup when nearby.
      wep.IsDropped = true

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

-- List of equipment ids traitors are allowed to buy. Necessary to make sure
-- they don't buy detective-only stuff and vice versa.
local traitor_whitelist = {
   -- items
   EQUIP_ARMOR,
   EQUIP_RADAR,
   EQUIP_DISGUISE,

   -- weapons
   "weapon_ttt_c4",
   "weapon_ttt_sipistol",
   "weapon_ttt_flaregun",
   "weapon_ttt_phammer",
   "weapon_ttt_knife",
   "weapon_ttt_radio",
   "weapon_ttt_teleport"
};

local detective_whitelist = {
   -- item
   EQUIP_RADAR,
--   EQUIP_FOOTSTEPS,

   -- weapons
   "weapon_ttt_defuser",
   "weapon_ttt_wtester",
--   "weapon_ttt_teleport",
   "weapon_ttt_health_station",
   "weapon_ttt_binoculars",
   "weapon_ttt_beacon"
};

-- You used to be able to only buy 1 of each weapon. Now only the weapons in
-- this list are limited.
local limited_items = {
   "weapon_ttt_knife",
   "weapon_ttt_radio",
   "weapon_ttt_flaregun"
};

---- Traitor equipment
function OrderEquipment(ply, cmd, args)
   if not ValidEntity(ply) or #args != 1 then return end

   if not (ply:IsActiveTraitor() or ply:IsActiveDetective()) then return end

   if ply:GetCredits() < 1 then
      TraitorMsg(ply, "YOU HAVE NO CREDITS TO SPEND ON EQUIPMENT!")
      return
   end

   -- it's an item if the arg is an id instead of an ent name
   local id = args[1]
   local is_item = tonumber(id)

   if table.HasValue(limited_items, id) and ply:HasBought(id) then
      TraitorMsg(ply, "THIS ITEM IS OUT OF STOCK: YOU ALREADY BOUGHT IT EARLIER THIS ROUND!")
      return
   end

   local whitelist = (ply:GetTraitor() and traitor_whitelist) or (ply:GetDetective() and detective_whitelist) or nil

   if not whitelist then return end

   if not table.HasValue(whitelist, is_item or id) then
      TraitorMsg(ply, "YOU ARE NOT ALLOWED TO BUY THIS ITEM.")
      print(ply, "tried to buy item not on whitelist for his class.")
      return
   end

   local received = false

   if is_item then
      id = tonumber(id)
      if id and EQUIP_NONE < id and id < EQUIP_MAX then
         if not ply:HasEquipmentItem(id) then
            ply:GiveEquipmentItem(id)
            received = true

            if id == EQUIP_RADAR then
               -- wait until the client knows we have a radar
               timer.Simple(0.5, function()
                                    if IsValid(ply) then
                                       ply:ConCommand("ttt_radar_scan")
                                    end
                                 end)
            end
         else
            TraitorMsg(ply, "YOU ALREADY OWN THIS EQUIPMENT ITEM!")
         end
      end
   else
      if wep2type[id] == WEAPON_EQUIP then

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

            received = true


            -- extra ammo for silenced pistol
            if id == "weapon_ttt_sipistol" then
               ply:GiveAmmo( 16, "Pistol" )
            elseif id == "weapon_ttt_beacon" and IsValid(w) then
               w:SetClip1(w:Clip1() + 2)
            end
         else
            TraitorMsg(ply, "YOU ARE ALREADY CARRYING A SPECIAL WEAPON!")
            return
         end
      end
   end

   if received then
      ply:SubtractCredits(1)
      TraitorMsg(ply, "YOU HAVE RECEIVED YOUR SPECIAL EQUIPMENT.")

      ply:AddBought(id)
   end
end
concommand.Add("ttt_order_equipment", OrderEquipment)

-- Destroy any equipment we have foreverrrr
local function DestroyEquipment(ply, cmd, args)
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
   
   TraitorMsg(ply, "ALL YOUR SPECIAL EQUIPMENT HAS BEEN DESTROYED.")
end
concommand.Add("ttt_destroy_equipment", DestroyEquipment)

local function SetDisguise(ply, cmd, args)
   if not ValidEntity(ply) or not ply:IsActiveTraitor() then return end

   if ply:HasEquipmentItem(EQUIP_DISGUISE) then
      local state = #args == 1 and tobool(args[1])

      ply:SetNWBool("disguised", state)
      ply:ChatPrint("Disguise " .. (state and "enabled!" or "disabled."))
   else
      ply:ChatPrint("You do not have a disguise!")      
   end
end
concommand.Add("ttt_set_disguise", SetDisguise)

local function CheatCredits(ply)
   if server_settings.Bool("sv_cheats", false) and ValidEntity(ply) then
      ply:AddCredits(10)
   end
end
concommand.Add("ttt_cheat_credits", CheatCredits)

-- Protect against non-TTT weapons that may break the HUD
function GM:WeaponEquip(wep)
   if ValidEntity(wep) then
      local cls = string.sub(wep:GetClass(), 8, 9)
      if cls != "zm" and cls != "tt" then
         wep:Remove()
      end
   end
end

local function TestBullet(ply, cmd, args)
   if server_settings.Bool("sv_cheats", false) and ValidEntity(ply) then
      MsgN("pew")
      local bullet = {}
      bullet.Num 		= 1

      if #args == 0 then
         bullet.Src 		= ply:GetShootPos()
         bullet.Dir 		= ply:GetAimVector()
      else
         bullet.Src 		= (ply:GetShootPos() - Vector(0, 0, 20)) + ply:GetAimVector() * 32
         bullet.Dir 		= ply:GetAimVector() * -1
      end

      bullet.Spread 	= Vector( 0, 0, 0 )
      bullet.Tracer	= 4
      bullet.Force	    = 5
      bullet.Damage	= 200
      
      if #args == 0 then
         ply:FireBullets( bullet )
      else
         GetWorldEntity():FireBullets(bullet)
      end
   end
end
concommand.Add("ttt_debugbullet", TestBullet)
