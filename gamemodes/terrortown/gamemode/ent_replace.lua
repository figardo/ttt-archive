---- Replace old and boring ents with new and shiny SENTs



-- Cache this value instead of constantly calling getcvar
local ammo_removed = 0.0
function SetAmmoRemovalChance(prob)
   ammo_removed = prob
end

local weapons_removed = 0.0
function SetWeaponRemovalChance(prob)
   weapons_removed = prob
end

local function ChanceRemove(ent, remove_prob)
   if math.Rand(0.0, 1.0) < remove_prob then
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
      return ChanceRemove(ent, ammo_removed) or ReplaceSingle(ent, "item_ammo_revolver_ttt")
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
      return ChanceRemove(ent, ammo_removed) or ReplaceSingle(ent, "item_ammo_pistol_ttt")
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
      -- temporary measure: spawn new weapons in place of these
      local p = math.Rand(0, 1)
      if p < 0.25 then
         ReplaceSingle(ent, "weapon_ttt_confgrenade")
      else
         ent:Remove()
      end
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



