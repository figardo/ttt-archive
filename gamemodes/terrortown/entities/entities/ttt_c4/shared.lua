-- c4 explosive


if SERVER then
   AddCSLuaFile("cl_init.lua")
   AddCSLuaFile("shared.lua")
end

CODELENGTH = 3

ENT.Type = "anim"
ENT.Model = Model("models/weapons/w_c4_planted.mdl")

ENT.CanUseKey = true

AccessorFunc( ENT, "thrower", "Thrower")

AccessorFunc( ENT, "radius", "Radius", FORCE_NUMBER )
AccessorFunc( ENT, "dmg", "Dmg", FORCE_NUMBER )

AccessorFunc( ENT, "armcode", "Code" )

AccessorFuncNW( ENT, "explode_time", "ExplodeTime", 0 )

AccessorFuncNW( ENT, "Armed", "Armed", false)

ENT.Beep = 0


function ENT:Initialize()
   self.Entity:SetModel(self.Model)
   
   if SERVER then
      self.Entity:PhysicsInit(SOLID_VPHYSICS)
   end
   self.Entity:SetMoveType(MOVETYPE_VPHYSICS)
   self.Entity:SetSolid(SOLID_BBOX)
   self.Entity:SetCollisionGroup(COLLISION_GROUP_PROJECTILE)

   if SERVER then
      self.Entity:SetUseType(SIMPLE_USE)
   end

   self:SetExplodeTime(0)
   if not self:GetThrower() then self:SetThrower(nil) end

   if not self:GetRadius() then self:SetRadius(1280) end
   if not self:GetDmg() then self:SetDmg(256) end

--   self.is_welded = false
end

function ENT:SetDetonateTimer(length)
   self:SetDetonateExact( CurTime() + length )
end

function ENT:SetDetonateExact(t)
   self:SetExplodeTime(t)
end

--function DelayedConstraint(ent1, ent2)
--   constraint.Weld(ent1, ent2, 0, 0, 0, true)
--end

--function ENT:PhysicsCollide(data, phys)
--   if self.is_welded then return end
--
--   local hit = data.HitEntity
--   if data and ValidEntity(hit) or (hit and hit:IsWorld()) then
--      if hit:IsPlayer() then return end
--
--      timer.Simple(0, DelayedConstraint, self, hit)
--   end
--end

--function ENT:Use(activator, caller)
function ENT:UseOverride(activator)
   if ValidEntity(activator) and activator:IsPlayer() then
      local ply = activator

      self:ShowC4Config(ply)
   end
end

function ENT:Explode(tr)
   if SERVER then
      self.Entity:SetNoDraw(true)
      self.Entity:SetSolid(SOLID_NONE)

      -- pull out of the surface
      if tr.Fraction != 1.0 then
         self.Entity:SetPos(tr.HitPos + tr.HitNormal * 0.6)
      end

      local pos = self.Entity:GetPos()

      if util.PointContents(pos) == CONTENTS_WATER then
         self:Remove()
         return
      end

      local effect = EffectData()
      effect:SetStart(pos)
      effect:SetOrigin(pos)
      -- these don't have much effect with the default Explosion
      effect:SetScale(self:GetRadius())
      effect:SetRadius(self:GetRadius())
      effect:SetMagnitude(self:GetDmg())

      if tr.Fraction != 1.0 then
         effect:SetNormal(tr.HitNormal)
      end

      local boomer = function(pos) 
                        effect:SetOrigin(pos)
                        util.Effect("Explosion", effect, true, true) 
                        util.Effect("HelicopterMegaBomb", effect, true, true)
                     end

      boomer(pos)
      timer.Simple(0, boomer, pos + tr.HitNormal * math.random(15))
      timer.Simple(0.1, boomer, pos + tr.HitNormal * math.random(25))

      -- explosion damage
      util.BlastDamage(self, self:GetThrower(), pos, self:GetRadius(), self:GetDmg())

      -- extra push
      local phexp = ents.Create("env_physexplosion")
      phexp:SetPos(pos)
      phexp:SetKeyValue("magnitude", self:GetDmg())
      phexp:SetKeyValue("radius", self:GetRadius())
--      phexp:SetKeyValue("spawnflags", "27")
      phexp:SetKeyValue("spawnflags", "19")
      phexp:Spawn()
      phexp:Fire("Explode", "", 0)


      -- few fire bits to ignite things
      timer.Simple(0.2, function(p) StartFires(pos, tr, 4, 5, true, p) end, self:GetThrower())

      self:SetDetonateExact(0)

      self:Remove()
   else
      local spos = self.Entity:GetPos()
      local trs = util.TraceLine({start=spos + Vector(0,0,64), endpos=spos + Vector(0,0,-128), filter=self})
      util.Decal("Scorch", trs.HitPos + trs.HitNormal, trs.HitPos - trs.HitNormal)      

      self:SetDetonateExact(0)
   end
end

--local beep = Sound("Buttons.snd17")
local beep = Sound("weapons/c4/c4_beep1.wav")
function ENT:Think()

   local etime = self:GetExplodeTime()
   if self:GetArmed() and etime != 0 and etime < CurTime() then
      -- find the ground if it's near and pass it to the explosion
      local spos = self.Entity:GetPos()
      local tr = util.TraceLine({start=spos, endpos=spos + Vector(0,0,-32), mask=MASK_SHOT_HULL, filter=self:GetThrower()})

      self:Explode(tr)
   elseif SERVER and self:GetArmed() and CurTime() > self.Beep then
      --self:EmitSound(beep, 100, 100)
      WorldSound(beep, self:GetPos(), 60, 100)
      self.Beep = CurTime() + 1.1 - (1 / (etime - CurTime()))
   end

end

-- Timer configuration handlign

if SERVER then
   function ENT:ShowC4Config(ply)
      -- show menu to player to configure or disarm us
      umsg.Start("c4_config", ply)
      umsg.Short(self.Entity:EntIndex())
      umsg.End()
   end

   local function ReceiveC4Config(ply, cmd, args)
      if not ValidEntity(ply) or #args != 3 then return end
      local idx = tonumber(args[1])
      local time = tonumber(args[2])
      local code = tostring(args[3])
      
      if not idx or not time or not code then return end

      code = string.gsub(code, "[^%d]", "")

      local bomb = ents.GetByIndex(idx)
      if ValidEntity(bomb) and not bomb:GetArmed()then
         if bomb:GetPos():Distance(ply:GetPos()) > 256 then
            PlayerMsg(ply, string.upper("You are too far from the bomb to arm it."), false)
         elseif time < 0 or time > 600 or string.len(code) != CODELENGTH then
            PlayerMsg(ply, string.upper("Failed to arm bom due to invalid time or code."), false)
         else
            PlayerMsg(ply, string.upper("You have successfully armed the bomb."), false)
            --print("C4 will explode in", time)
            bomb:SetDetonateTimer(time)
            bomb:SetCode(code)
            bomb:SetArmed(true)
         end
      end
      
   end
   concommand.Add("ttt_c4_config", ReceiveC4Config)

   local function SendDisarmResult(ply, idx, result)
      umsg.Start("c4_disarm_result", ply)
      umsg.Short(idx)
      umsg.Bool(result)
      umsg.End()      
   end

   local function ReceiveC4Disarm(ply, cmd, args)
      if not ValidEntity(ply) or #args != 2 then return end
      local idx = tonumber(args[1])
      local code = tostring(args[2])
      
      if not idx or not code then return end

      code = string.gsub(code, "[^%d]", "")

      local bomb = ents.GetByIndex(idx)
      if ValidEntity(bomb) and bomb:GetArmed() then
         if bomb:GetCode() == code then
            if bomb:GetPos():Distance(ply:GetPos()) > 256 then
               PlayerMsg(ply, string.upper("You are too far from the bomb to disarm it."), false)
            else
               PlayerMsg(ply, string.upper("You have successfully disarmed the bomb."), false)
               bomb:SetDetonateExact(0)
               bomb:SetArmed(false)

               -- only case with success umsg
               SendDisarmResult(ply, idx, true)
               return
            end
         end
         
         SendDisarmResult(ply, idx, false)
      end
   end
   concommand.Add("ttt_c4_disarm", ReceiveC4Disarm)
end