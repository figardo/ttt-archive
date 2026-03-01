---- Radio equipment playing distraction sounds

if SERVER then AddCSLuaFile("shared.lua") end

ENT.Type = "anim"
ENT.Model = Model("models/props/cs_office/radio.mdl")

ENT.CanUseKey = true

ENT.SoundLimit = 5
ENT.SoundDelay = 0.5

function ENT:Initialize()
   self.Entity:SetModel(self.Model)

   self.Entity:PhysicsInit(SOLID_VPHYSICS)
   self.Entity:SetMoveType(MOVETYPE_VPHYSICS)
   self.Entity:SetSolid(SOLID_VPHYSICS)
   self.Entity:SetCollisionGroup(COLLISION_GROUP_WEAPON)
   if SERVER then
      self.Entity:SetMaxHealth(40)
   end
   self.Entity:SetHealth(40)

   -- Register with owner
   if CLIENT then
      if LocalPlayer() == self:GetOwner() then
         LocalPlayer().radio = self.Entity
      end
   end

   self.SoundQueue = {}
   self.Playing = false
end

function ENT:UseOverride(activator)
   if ValidEntity(activator) and activator:IsPlayer() and activator:IsActiveTraitor() then
      self:Remove()

      activator:Give("weapon_ttt_radio")
   end
end

local zapsound = Sound("npc/assassin/ball_zap1.wav")
function ENT:OnTakeDamage(dmginfo)
   self:TakePhysicsDamage(dmginfo)
   
   self:SetHealth(self:Health() - dmginfo:GetDamage())
   if self:Health() < 0 then
      self:Remove()

      local effect = EffectData()
      effect:SetOrigin(self:GetPos())
      util.Effect("cball_explode", effect)
      WorldSound(zapsound, self:GetPos())

      TraitorMsg(self:GetOwner(), "YOUR RADIO HAS BEEN DESTROYED!")
   end
end

function ENT:OnRemove()
   if CLIENT then
      if LocalPlayer() == self:GetOwner() then
         LocalPlayer().radio = nil
      end
   end
--   if SERVER then
--      -- Tell owner he no longer has a radio
--      if IsValid(self:GetOwner()) then
--         umsg.Start("plant_radio", self:GetOwner())
--         umsg.Entity(nil)
--         umsg.End()
--      end
--   end
end

function ENT:AddSound(snd)
   if #self.SoundQueue < self.SoundLimit then
      table.insert(self.SoundQueue, snd)
   end
end

local simplesounds = {
   scream = {
      Sound("vo/npc/male01/pain07.wav"),
      Sound("vo/npc/male01/pain08.wav"),
      Sound("vo/npc/male01/pain09.wav"),
      Sound("vo/npc/male01/no02.wav")
   },
   explosion = {
      Sound("BaseExplosionEffect.Sound")
   }
};

local gunsounds = {
   shotgun = {
      sound = Sound( "Weapon_XM1014.Single" ),
      delay = 0.8,
      times = {1, 3},
      burst = false
   },

   pistol = {
      sound = Sound( "Weapon_FiveSeven.Single" ),
      delay = 0.4,
      times = {2, 4},
      burst = false
   },

   mac10 = {
      sound = Sound( "Weapon_mac10.Single" ),
      delay = 0.065,
      times = {5, 10},
      burst = true
   },

   deagle = {
      sound = Sound( "Weapon_Deagle.Single" ),
      delay = 0.6,
      times = {1, 3},
      burst = false
   },

   m16 = {
      sound = Sound( "Weapon_M4A1.Single" ),
      delay = 0.2,
      times = {1, 5},
      burst = true
   },

   rifle = {
      sound = Sound( "weapons/scout/scout_fire-1.wav" ),
      delay = 1.5,
      times = {1, 1},
      burst = false,
      ampl = 80
   },

   huge = {
      sound = Sound( "Weapon_m249.Single" ),
      delay = 0.055,
      times = {6, 12},
      burst = true
   }
}

function ENT:PlayDelayedSound(snd, ampl, last)
   -- maybe we can get destroyed while a timer is still up
   if IsValid(self.Entity) then
      WorldSound(snd, self:GetPos(), ampl)
      self.Playing = not last
   end
end

function ENT:PlaySound(snd)
   local pos = self:GetPos()
   if snd == "scream" or snd == "explosion" then
      WorldSound(table.Random(simplesounds[snd]), pos)
   else
      local gunsound = gunsounds[snd]
      if gunsound then
         local times = math.random(gunsound.times[1], gunsound.times[2])
         local t = 0
         for i=1, times do
            timer.Simple(t, self.PlayDelayedSound, self, gunsound.sound, gunsound.ampl or 90, (i == times))

            if burst then
               t = t + gunsound.delay
            else
               t = t + math.Rand(gunsound.delay, gunsound.delay * 2)
            end
         end
      end
   end
end

local nextplay = 0
function ENT:Think()
   if CurTime() > nextplay and #self.SoundQueue > 0 then
      if not self.Playing then
         local snd = table.remove(self.SoundQueue, 1)
         self:PlaySound(snd)
      end

      -- always do this, makes timing work out a little better
      nextplay = CurTime() + self.SoundDelay
   end
end

if SERVER then
   
   local soundtypes = {
      "scream", "shotgun", "explosion",
      "pistol", "mac10", "deagle",
      "m16", "rifle", "huge"
   };


   local function RadioCmd(ply, cmd, args)
      if not IsValid(ply) or not ply:IsActiveTraitor() then return end
      if not #args == 2 then return end

      local eidx = tonumber(args[1])
      local snd = tostring(args[2])
      if not eidx or not snd then return end

      local radio = Entity(eidx)
      if not IsValid(radio) then return end
      if not radio:GetOwner() == ply then return end

      if not table.HasValue(soundtypes, snd) then return end
      
      radio:AddSound(snd)
   end
   concommand.Add("ttt_radio_play", RadioCmd)
end


