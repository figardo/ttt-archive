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

   if cls == "item_ammo_pistol" then
      -- fun with operators: if chanceremove returns false, runs replacesingle, else doesn't
      return ChanceRemove(ent, ammo_removed) or ReplaceSingle(ent, "item_ammo_pistol_ttt")
   elseif cls == "item_box_buckshot" then
      return ChanceRemove(ent, ammo_removed) or ReplaceSingle(ent, "item_box_buckshot_ttt")
   elseif cls == "item_ammo_smg1" then
      return ChanceRemove(ent, ammo_removed) or ReplaceSingle(ent, "item_ammo_smg1_ttt")
   elseif cls == "item_ammo_357" then
      return ChanceRemove(ent, ammo_removed) or ReplaceSingle(ent, "item_ammo_357_ttt")
   end   
end

function ReplaceAmmo()
   -- Could've searched on item_ammo but noooo shotgun has to have item_box instead
   for k, ent in pairs(ents.FindByClass("item_*")) do
      ReplaceAmmoSingle(ent)
   end
end

-- All we do with weapons right now is seeing if we should kill them
function ReplaceWeaponSingle(ent, cls)
   -- Loadout weapons immune
   -- we use a SWEP-set property because at this state all SWEPs identify as weapon_swep
   if ent.AllowDelete == false then
      return
   else
      ChanceRemove(ent, weapons_removed)
   end
end

-- Just remove ragdolls for now, they are typically zombie models we don't have here
function FixRagdolls()
   for k, ent in pairs(ents.FindByClass("prop_ragdoll")) do
      Msg("Removing: " .. ent:GetClass() .. "\n")
      ent:Remove()
      --ent:SetModel("models/player/phoenix.mdl")
      --ent:PhysicsInit(SOLID_VPHYSICS)
   end
end

-- People spawn with these
function RemoveCrowbars()
   for k, ent in pairs(ents.FindByClass("weapon_zm_improvised")) do
      ent:Remove()
   end
end

function ReplaceEntities()
   ReplaceAmmo()
   FixRagdolls()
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



