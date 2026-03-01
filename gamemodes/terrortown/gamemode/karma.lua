---- Karma system stuff

KARMA = {}

-- Convars, more convenient access than GetConVar bla bla
KARMA.cv = {}
KARMA.cv.enabled = CreateConVar("ttt_karma", "0")
KARMA.cv.starting = CreateConVar("ttt_karma_starting", "1000")
KARMA.cv.max = CreateConVar("ttt_karma_max", "1000")
KARMA.cv.ratio = CreateConVar("ttt_karma_ratio", "0.001")
KARMA.cv.killpenalty = CreateConVar("ttt_karma_kill_penalty", "20")
KARMA.cv.roundheal = CreateConVar("ttt_karma_round_increment", "5")
KARMA.cv.clean = CreateConVar("ttt_karma_clean_bonus", "20")
KARMA.cv.tbonus = CreateConVar("ttt_karma_traitorkill_bonus", "20")
KARMA.cv.tratio = CreateConVar("ttt_karma_traitordmg_ratio", "0.00025")

local math = math

function KARMA.IsEnabled()
   return KARMA.cv.enabled:GetBool()
end

-- Compute penalty for hurting someone a certain amount
function KARMA.GetHurtPenalty(victim_karma, dmg)
   return victim_karma * math.Clamp(dmg * KARMA.cv.ratio:GetFloat(), 0, 1)
end

-- Compute penalty for killing someone
function KARMA.GetKillPenalty(victim_karma)
   -- the kill penalty handled like dealing a bit of damage
   return KARMA.GetHurtPenalty(victim_karma, KARMA.cv.killpenalty:GetFloat())
end

-- Compute reward for hurting a traitor (when innocent yourself)
function KARMA.GetHurtReward(dmg)
   return KARMA.cv.max:GetFloat() * math.Clamp(dmg * KARMA.cv.tratio:GetFloat(), 0, 1)
end

-- Compute reward for killing traitor
function KARMA.GetKillReward()
   return KARMA.GetHurtReward(KARMA.cv.tbonus:GetFloat())
end

function KARMA.GivePenalty(ply, penalty)
   ply:SetLiveKarma(math.max(ply:GetLiveKarma() - penalty, 0))
end

function KARMA.GiveReward(ply, reward)
   ply:SetLiveKarma(math.min(ply:GetLiveKarma() + reward, KARMA.cv.max:GetFloat()))
end

function KARMA.ApplyKarma(ply)
   -- TODO:     @df = -0.00025*((@karma - 1000)**2) + 100
   -- clamp to 0.1--1.0
end

-- Handle karma change due to one player damaging another. Damage must not have
-- been applied to the victim yet, but must have been scaled according to the
-- damage factor of the attacker.
function KARMA.Hurt(attacker, victim, dmg_amount)
   if not IsValid(attacker) or not IsValid(victim) then return end

   -- Ignore excess damage
   local hurt_amount = math.min(victim:Health(), dmg_amount)

   if attacker:GetTraitor() == victim:GetTraitor() then
      local penalty = KARMA.GetHurtPenalty(victim:GetLiveKarma(), hurt_amount)

      KARMA.GivePenalty(attacker, penalty)

      attacker:SetCleanRound(false)
   elseif (not attacker:GetTraitor()) and victim:GetTraitor() then
      local reward = KARMA.GetHurtReward(hurt_amount)
      KARMA.GiveReward(attacker, reward)
   end
end


-- Handle karma change due to one player killing another.
function KARMA.Killed(attacker, victim)
   if not IsValid(attacker) or not IsValid(victim) then return end

   if attacker:GetTraitor() == victim:GetTraitor() then
      local penalty = KARMA.GetKillPenalty(victim:GetLiveKarma())

      KARMA.GivePenalty(attacker, penalty)

      attacker:SetCleanRound(false)
   elseif (not attacker:GetTraitor()) and victim:GetTraitor() then
      local reward = KARMA.GetKillReward()
      KARMA.GiveReward(attacker, reward)
   end
end


-- Handle karma regeneration upon the start of a new round
function KARMA.RoundIncrement()
   -- TODO: make everyone regain karma, even if they didn't play this
   -- round. This will reward AFK idling to regain karma, but that's inevitable
   -- and servers should kick these people. Besides it's not really worth it.
end
