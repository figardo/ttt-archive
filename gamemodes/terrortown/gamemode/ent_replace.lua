---- Replace old and boring ents with new and shiny SENTs

local table = table
local math = math
local pairs = pairs

-- Cache this value instead of constantly calling getcvar
local ammo_removed = 0.0
function SetAmmoRemovalChance(prob) ammo_removed = prob end

local weapons_removed = 0.0
function SetWeaponRemovalChance(prob) weapons_removed = prob end

local function ChanceRemove(ent, remove_prob)
   if remove_prob > 0 and math.Rand(0.0, 1.0) < remove_prob then
      ent:Remove()
      return true
   end
   return false
end

-- Replace an ammo entity with the TTT version
-- Optional cls param is the classname, if the caller already has it handy
function ReplaceAmmoSingle(ent, cls)
   if cls == nil then cls = ent:GetClass() end

   -- there are item_* entities that we always want to keep, eg. item crates
   -- hence chanceremove is behind the conditions

   -- this could be done in a much tidier way, but this is most likely faster
   if cls == "item_ammo_pistol" then
      -- fun with operators: if chanceremove returns false, runs replacesingle, else doesn't
      return ChanceRemove(ent, ammo_removed) or ReplaceSingle(ent, "item_ammo_pistol_ttt")
   elseif cls == "item_box_buckshot" then
      return ChanceRemove(ent, ammo_removed) or ReplaceSingle(ent, "item_box_buckshot_ttt")
   elseif cls == "item_ammo_smg1" then
      return ChanceRemove(ent, ammo_removed) or ReplaceSingle(ent, "item_ammo_smg1_ttt")
   elseif cls == "item_ammo_357" or cls == "item_ammo_357_large" then
      return ChanceRemove(ent, ammo_removed) or ReplaceSingle(ent, "item_ammo_357_ttt")
   -- HL2DM ammo to ammo and ammo to weapon replacements
   elseif cls == "item_ammo_ar2" then
      return ChanceRemove(ent, ammo_removed) or ReplaceSingle(ent, "item_ammo_pistol_ttt")
   elseif cls == "item_ammo_ar2_large" then
      return ChanceRemove(ent, ammo_removed) or ReplaceSingle(ent, "item_ammo_smg1_ttt")
   elseif cls == "item_ammo_smg1_grenade" then
      return ChanceRemove(ent, ammo_removed) or ReplaceSingle(ent, "weapon_zm_pistol")
   elseif cls == "item_battery" then
      return ChanceRemove(ent, ammo_removed) or ReplaceSingle(ent, "item_ammo_357_ttt")
   elseif cls == "item_healthkit" then
      return ChanceRemove(ent, ammo_removed) or ReplaceSingle(ent, "weapon_zm_shotgun")
   elseif cls == "item_suitcharger" then -- not sure if this will work
      return ChanceRemove(ent, ammo_removed) or ReplaceSingle(ent, "weapon_zm_mac10")
   elseif cls == "item_ammo_ar2_altfire" then
      return ChanceRemove(ent, ammo_removed) or ReplaceSingle(ent, "weapon_zm_mac10")
   elseif cls == "item_rpg_round" then
      return ChanceRemove(ent, ammo_removed) or ReplaceSingle(ent, "item_ammo_357_ttt")
   elseif cls == "item_ammo_crossbow" then
      return ChanceRemove(ent, ammo_removed) or ReplaceSingle(ent, "item_box_buckshot_ttt")
   elseif cls == "item_healthvial" then
      return ChanceRemove(ent, ammo_removed) or ReplaceSingle(ent, "weapon_zm_molotov")
   elseif cls == "item_healthcharger" then
      return ChanceRemove(ent, ammo_removed) or ReplaceSingle(ent, "item_ammo_revolver_ttt")
   elseif cls == "item_ammo_crate" then
      return ChanceRemove(ent, ammo_removed) or ReplaceSingle(ent, "weapon_ttt_confgrenade")
   end
end

function ReplaceAmmo()
   -- Could've searched on item_ammo but noooo shotgun has to have item_box instead
   for k, ent in pairs(ents.FindByClass("item_*")) do
      ReplaceAmmoSingle(ent)
   end
end

-- replace hl2dm weapon ents with TTT ones
function ReplaceWeapons(ent, cls)
   for k, ent in pairs(ents.FindByClass("weapon_*")) do
      ReplaceWeaponSingle(ent)
   end
end

-- All we do with weapons right now is seeing if we should kill them
function ReplaceWeaponSingle(ent, cls)
   -- Loadout weapons immune
   -- we use a SWEP-set property because at this state all SWEPs identify as weapon_swep
   if ent.AllowDelete == false then
      return
   else
      -- test for removal
      local remove = ChanceRemove(ent, weapons_removed)

      -- if not removed, then check for replacement
      if not remove then
         if cls == nil then cls = ent:GetClass() end

         -- replace hl2dm stuff with TTT ents
         if cls == "weapon_smg1" then
            return ReplaceSingle(ent, "weapon_zm_mac10")
         elseif cls == "weapon_shotgun" then
            return ReplaceSingle(ent, "weapon_zm_shotgun")
         elseif cls == "weapon_ar2" then
            return ReplaceSingle(ent, "weapon_ttt_m16")
         elseif cls == "weapon_357" then
            return ReplaceSingle(ent, "weapon_zm_rifle")
         elseif cls == "weapon_crossbow" then
            return ReplaceSingle(ent, "weapon_zm_pistol")
         elseif cls == "weapon_rpg" then
            return ReplaceSingle(ent, "weapon_zm_sledge")
         elseif cls == "weapon_slam" then
            return ReplaceSingle(ent, "item_ammo_pistol_ttt")
         elseif cls == "weapon_frag" then
            return ReplaceSingle(ent, "weapon_zm_revolver")
         elseif cls == "weapon_crowbar" then
            return ReplaceSingle(ent, "weapon_zm_molotov")
         end
      end
   end
end

-- Remove ZM ragdolls that don't work, AND old player ragdolls
function RemoveRagdolls(player_only)
   for k, ent in pairs(ents.FindByClass("prop_ragdoll")) do
      if ValidEntity(ent) then
         if string.find(ent:GetModel(), "zm_", 6, true) and not player_only then
            Msg("Removing ragdoll: its model " .. ent:GetModel() .. " appears to be a Zombie Master model that won't work here!\n")
            ent:Remove()
         elseif ent.player_ragdoll then
            -- cleanup ought to catch these but you know
            ent:Remove()
         end
      end
   end
end

-- People spawn with these
function RemoveCrowbars()
   for k, ent in pairs(ents.FindByClass("weapon_zm_improvised")) do
      ent:Remove()
   end
end

function ReplaceEntities()
--   print("replacing ammo")
   ReplaceAmmo()
--   print("replacing weapons")
   ReplaceWeapons()
--   print("replacing misc")
   RemoveRagdolls(false)
   RemoveCrowbars()
end

--spawndebugcount = 0

local emptyvec = Vector(0,0,0)
function ReplaceSingle(ent, newname)

   -- Ammo that has been mapper-placed will not have a pos yet at this point for
   -- reasons that have to do with being really annoying. So don't touch those
   -- so we can replace them later. Grumble grumble.
   if ent:GetPos() == emptyvec then
      return
   end

   --spawndebugcount = spawndebugcount + 1

   ent:SetSolid(SOLID_NONE)

   local rent = ents.Create(newname)
   rent:SetPos(ent:GetPos())
   rent:SetAngles(ent:GetAngles())
   rent:Spawn()

   rent:Activate()
   rent:PhysWake()

   ent:Remove()
end

local cls = "" -- avoid creating new vars
local sub = string.sub
function GM:OnEntityCreated(ent)
   -- Invalid ents are of no use anyway
   if not ent:IsValid() then return  end

   cls = ent:GetClass()

   if sub(cls, 1, 4) == "item" then
      ReplaceAmmoSingle(ent, cls)
   elseif sub(cls, 1, 6) == "weapon" then
      ReplaceWeaponSingle(ent, cls)
   end
end


-- CS:S and TF2 maps have a bunch of ents we'd like to abuse for weapon spawns,
-- but to do that we need to register a SENT with their class name, else they
-- will just error out and we can't do anything with them.
local dummify = {
   -- CS:S
   "hostage_entity",
   -- TF2
   "item_ammopack_full",
   "item_ammopack_medium",
   "item_ammopack_small",
   "item_healthkit_full",
   "item_healthkit_medium",
   "item_healthkit_small",
   "item_teamflag",
   "game_intro_viewpoint",
   "info_observer_point",
   "team_control_point",
   "team_control_point_master",
   "team_control_point_round"
}

for k, cls in pairs(dummify) do
   scripted_ents.Register({Type="point", IsWeaponDummy=true}, cls, false)
end

-- Cache this, every ttt_random_weapon uses it in its Init
SpawnableSWEPs = nil
function GetSpawnableSWEPs()
   if not SpawnableSWEPs then
      local tbl = {}
      for k,v in pairs(weapons.GetList()) do
         if v and not v.IsEquipment and v.AutoSpawnable then
            table.insert(tbl, v)
         end
      end

      SpawnableSWEPs = tbl
   end

   return SpawnableSWEPs
end

SpawnableAmmoClasses = {
   "item_ammo_pistol_ttt",
   "item_ammo_smg1_ttt",
   "item_ammo_revolver_ttt",
   "item_ammo_357_ttt",
   "item_box_buckshot_ttt"
};
function GetSpawnableAmmo() return SpawnableAmmoClasses end

local function PlaceWeapon(swep, pos, ang)
   local cls = swep and swep.Classname
   if not cls then return end

   -- Create the weapon, somewhat in the air in case the spot hugs the ground.
   local ent = ents.Create(cls)
   pos.z = pos.z + 3
   ent:SetPos(pos)
   ent:SetAngles(VectorRand():Angle())
   ent:Spawn()

   -- Create some associated ammo (if any)
   if ent.AmmoEnt then
      for i=1, math.random(0,3) do
         local ammo = ents.Create(ent.AmmoEnt)
         
         if IsValid(ammo) then
            pos.z = pos.z + 2
            ammo:SetPos(pos)
            ammo:SetAngles(VectorRand():Angle())
            ammo:Spawn()
            ammo:PhysWake()
         end
      end
   end

   return ent
end

-- Spawns a bunch of guns (scaling with playercount) at randomly selected
-- entities of the classes given the table
local function PlaceWeaponsAtEnts(spots_classes)
   local spots = {}
   for _, s in pairs(spots_classes) do
      for _, e in pairs(ents.FindByClass(s)) do
         table.insert(spots, e)
      end
   end

   local spawnables = GetSpawnableSWEPs()

   local max = #player.GetAll()
   max = max + math.max(3, 0.33 * max)

   local num = 0
   local w = nil
   for k, v in RandomPairs(spots) do
      w = table.Random(spawnables)
      if w and IsValid(v) and util.IsInWorld(v:GetPos()) then
         local spawned = PlaceWeapon(w, v:GetPos(), v:GetAngles())

         num = num + 1

         -- People with only a grenade are sad pandas. To get IsGrenade here,
         -- we need the spawned ent that has inherited the goods from the
         -- basegrenade swep.
         if spawned and spawned.IsGrenade then
            w = table.Random(spawnables)
            if w then
               PlaceWeapon(w, v:GetPos(), v:GetAngles())
            end
         end
      end

      if num > max then
         return
      end
   end
end

local function PlaceExtraWeaponsForCSS()
   MsgN("Weaponless CS:S-like map detected. Placing extra guns.")
   
   local spots_classes = {
      "info_player_terrorist",
      "info_player_counterterrorist",
      "hostage_entity"
   };

   PlaceWeaponsAtEnts(spots_classes)
end

-- TF2 actually has ammo ents and such, but unlike HL2DM there are not enough
-- different entities to do replacement.
local function PlaceExtraWeaponsForTF2()
   MsgN("Weaponless TF2-like map detected. Placing extra guns.")

   local spots_classes = {
      "info_player_teamspawn",
      "team_control_point",
      "team_control_point_master",
      "team_control_point_round",
      "item_ammopack_full",
      "item_ammopack_medium",
      "item_ammopack_small",
      "item_healthkit_full",
      "item_healthkit_medium",
      "item_healthkit_small",
      "item_teamflag",
      "game_intro_viewpoint",
      "info_observer_point"
   };

   PlaceWeaponsAtEnts(spots_classes)
end

-- If there are no guns on the map, see if this looks like a TF2/CS:S map and
-- act appropriately
function PlaceExtraWeapons()
   -- If ents.FindByClass is constructed lazily or is an iterator, doing a
   -- single loop should be faster than checking the table size.

   -- Get out of here if there exists any weapon at all
   for k,v in pairs(ents.FindByClass("weapon_*")) do
      -- See if it's the kind of thing we would spawn, to avoid the carry weapon
      -- and such. Owned weapons are leftovers on players that will go away.
      if IsValid(v) and v.AutoSpawnable and not IsValid(v:GetOwner()) then
         return
      end
   end

   -- All current TTT mappers use these, so if we find one we're good
   for k,v in pairs(ents.FindByClass("info_player_deathmatch")) do return end

   -- CT spawns on the other hand are unlikely to be seen outside CS:S maps
   for k,v in pairs(ents.FindByClass("info_player_counterterrorist")) do
      PlaceExtraWeaponsForCSS()
      return
   end

   -- And same for TF2 team spawns
   for k,v in pairs(ents.FindByClass("info_player_teamspawn")) do
      PlaceExtraWeaponsForTF2()
      return
   end
end

---- Weapon/ammo placement script importing

function RemoveWeaponEntities()
   for _, cls in pairs(GetSpawnableAmmo()) do
      for k, ent in pairs(ents.FindByClass(cls)) do
         ent:Remove()
      end
   end

   for _, sw in pairs(GetSpawnableSWEPs()) do
      for k, ent in pairs(ents.FindByClass(sw.Classname)) do
         ent:Remove()
      end
   end

   RemoveRagdolls(false)
   RemoveCrowbars()
end

function RemoveSpawnEntities()
   for k, ent in pairs(GetSpawnEnts(false, true)) do
      ent:Remove()
   end
end

local function CreateImportedEnt(cls, pos, ang)
   if not cls or not pos or not ang then return false end

   local ent = ents.Create(cls)
   ent:SetPos(pos)
   ent:SetAngles(ang)
   ent:Spawn()

   ent:PhysWake()

   return true
end

function CanImportEntities(map)
   if not tostring(map) then return end

   local fname = "../maps/" .. map .. "_ttt.txt"

   return file.Exists(fname)
end

function ImportSettings(map)
   if not CanImportEntities(map) then return end

   local fname = "../maps/" .. map .. "_ttt.txt"
   local buf = file.Read(fname)

   local settings = {}

   local lines = string.Explode("\n", buf)
   for k, line in pairs(lines) do
      if string.match(line, "^setting") then
         local data = string.Explode("\t", line)

         local fail = true

         if #data == 2 then 
            local raw = string.Explode(" ", data[2])
            local key = raw[1]
            local val = tonumber(raw[2])

            if key and val then
               settings[key] = val

               fail = false
            end
         end

         if fail then
            ErrorNoHalt("Invalid line " .. k .. " in " .. fname .. "\n")
         end
      end
   end

   return settings
end

function ProcessImportScript(map)
   MsgN("Weapon/ammo placement script found, attempting import...")

   MsgN("Reading settings from script...")
   local settings = ImportSettings(map)

   if tobool(settings.replacespawns) then
      MsgN("Removing existing player spawns")
      RemoveSpawnEntities()
   end

   MsgN("Removing existing weapons/ammo")
   RemoveWeaponEntities()

   MsgN("Importing entities...")
   local result = ImportEntities(map)
   if result then
      MsgN("Weapon placement script import successful!")
   else
      ErrorNoHalt("Weapon placement script import failed!")
   end
end

local classremap = {
   ttt_playerspawn = "info_player_deathmatch"
};

function ImportEntities(map)
   if not CanImportEntities(map) then return end

   local fname = "../maps/" .. map .. "_ttt.txt"

   local buf = file.Read(fname)
   local lines = string.Explode("\n", buf)
   local num = 0
   for k, line in ipairs(lines) do
      if not string.match(line, "^#") and not string.match(line, "^setting") and line != "" then
         local data = string.Explode("\t", line)

         local fail = true -- pessimism

         if #data == 3 then 
            local cls = data[1]
            local ang = nil
            local pos = nil
            
            local posraw = string.Explode(" ", data[2])
            pos = Vector(tonumber(posraw[1]), tonumber(posraw[2]), tonumber(posraw[3]))

            local angraw = string.Explode(" ", data[3])
            ang = Angle(tonumber(angraw[1]), tonumber(angraw[2]), tonumber(angraw[3]))

            -- Some dummy ents remap to different, real entity names
            cls = classremap[cls] or cls

            fail = not CreateImportedEnt(cls, pos, ang)
         end

         if fail then
            ErrorNoHalt("Invalid line " .. k .. " in " .. fname .. "\n")
         else
            num = num + 1
         end
      end
   end
   
   MsgN("Spawned " .. num .. " entity found in script.")

   return true
end

