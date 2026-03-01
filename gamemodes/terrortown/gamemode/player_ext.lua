
-- serverside extensions to player table

local plymeta = FindMetaTable( "Player" )
if not plymeta then return end

function plymeta:SetRagdollSpec(s)
   if s then
      self.spec_ragdoll_start = CurTime()
   end
   self.spec_ragdoll = s
end
function plymeta:GetRagdollSpec() return self.spec_ragdoll end

AccessorFunc(plymeta, "force_spec", "ForceSpec", FORCE_BOOL)

-- Equipment credits
function plymeta:GetCredits(amt) return self.equipment_credits end
function plymeta:SetCredits(amt)
   self.equipment_credits = amt
   self:SendCredits()
end

function plymeta:AddCredits(amt)
   self:SetCredits(self:GetCredits() + amt)
end
function plymeta:SubtractCredits(amt) self:AddCredits(-amt) end

function plymeta:SetDefaultCredits()
   self:SetCredits(math.ceil(GetConVarNumber("ttt_credits_starting")))
end

function plymeta:SendCredits()
   umsg.Start("credits", self)
   umsg.Char(self:GetCredits())
   umsg.End()
end

-- Equipment items
function plymeta:GetEquipmentItems() return self.equipment_items end
function plymeta:AddEquipmentItem(id)
   table.insert(self.equipment_items, tonumber(id))

   self:SendEquipment()
end

-- We do this instead of an NW var in order to limit the info to just this player
function plymeta:SendEquipment()
   util.SendTable("equipment", self, self.equipment_items, "Char")
end

function plymeta:ResetEquipment()
   self.equipment_items = {}
   self:SendEquipment()
end

function plymeta:SendBought()
   -- Send all as string, even though equipment are numbers, for simplicity
   util.SendTable("bought", self, self.bought, "String")
end

function plymeta:ResetBought()
   self.bought = {}
   self:SendBought()
end

function plymeta:AddBought(id)
   if not self.bought then self.bought = {} end

   table.insert(self.bought, id)

   self:SendBought()
end

function plymeta:HasBought(id)
   return self.bought and table.HasValue(self.bought, id)
end

-- Strips player of all equipment
function plymeta:StripAll()
   -- standard stuff
   self:StripAmmo()
   self:StripWeapons()
   
   -- our stuff 
   self:ResetEquipment()
   self:SetCredits(0)
end

-- Sets all flags (is_traitor, force_spec, etc) to their default
function plymeta:ResetStatus()
   self:SetTraitor(false)
   self:SetRagdollSpec(false)
   self:SetForceSpec(false)

   self:ResetRoundFlags()
end

-- Sets round-based misc flags to default position. Called at PlayerSpawn.
function plymeta:ResetRoundFlags()
   -- equipment
   self:ResetEquipment()
   self:SetCredits(0)

   self:ResetBought()

   self.bomb_code = nil
   self.radar_charge = 0

   -- corpse
   self:SetNWBool("body_found", false)

   self.kills = {}

   self.dying_wep = nil
   self.was_headshot = false

   -- communication
   self.mute_team = -1
   self.traitor_gvoice = false

   self:SetNWBool("disguised", false)
end

-- Given an equipment id, returns if player owns this. Given nil, returns if
-- player has any equipment item.
function plymeta:HasEquipmentItem(id)
   if not id then
      return #self:GetEquipmentItems() != 0
   else
      for _,v in pairs(self:GetEquipmentItems()) do
         if v == id then
            return true
         end
      end
      return false
   end
end

function plymeta:HasEquipment()
   return self:HasEquipmentItem() or self:HasEquipmentWeapon()
end

function plymeta:GiveEquipmentItem(id)
   if self:HasEquipmentItem(id) then
      return false
   elseif id and id > EQUIP_NONE and id < EQUIP_MAX then
      self:AddEquipmentItem(id)
      return true
   end
end

function plymeta:MakeTraitor(state)
   if state then
      self:SetTraitor(true)
      self:SetDefaultCredits()
   end
end

-- Forced specs and latejoin specs should not get points
function plymeta:ShouldScore()
   if self:GetForceSpec() then 
      return false 
   elseif self:IsSpec() and self:Alive() then
      return false
   else
      return true
   end
end

function plymeta:RecordKill(victim)
   if not ValidEntity(victim) then return end

   if not self.kills then
      self.kills = {}
   end

   table.insert(self.kills, victim:UniqueID())

   -- send entidx to client, probably won't have to bother with consistency as
   -- long as we don't show the colouring for specs. If a player leaves and a
   -- new one joins on the same eidx, he'll be a spec so no problem.
   if DetectiveMode() then
      umsg.Start("record_kill", self)
      umsg.Short(victim:EntIndex())
      umsg.End()
   end
end


function plymeta:SetSpeed(slowed)
   if slowed then
      self:SetWalkSpeed(120)
      self:SetRunSpeed(120)
      self:SetMaxSpeed(120)
   else
      self:SetWalkSpeed(220)
      self:SetRunSpeed(220)
      self:SetMaxSpeed(220)
   end
end

function plymeta:SendLastWords(dmginfo)
   -- Use a pseudo unique id to prevent people from abusing the concmd
   self.last_words_id = math.floor(CurTime() + math.random(100))

   -- See if the damage was interesting
   local dtype = KILL_NORMAL
   if dmginfo:GetAttacker() == self or dmginfo:GetInflictor() == self then
      dtype = KILL_SUICIDE
   elseif dmginfo:IsDamageType(DMG_BURN) then
      dtype = KILL_BURN
   elseif dmginfo:IsFallDamage() then
      dtype = KILL_FALL
   end

   self.death_type = dtype

   umsg.Start("interrupt_chat", ply)
   umsg.Long(self.last_words_id)
   umsg.End()
end


function plymeta:ResetViewRoll()
   local ang = self:EyeAngles()
   ang.r = 0
   self:SetEyeAngles(ang)
end
