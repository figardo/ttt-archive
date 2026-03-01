
-- If Fretta becomes the primary way to play TTT, all this can be properly
-- integrated.


-- Bring on the pain...
DeriveGamemode( "fretta" )

if SERVER then
   AddCSLuaFile("fretta_must_die.lua")

   -- Kill Fretta's class Thinks and end of game checks (doing our own)
   function GM:Think()
   end

   -- Do not freeze players and stuff
   function GM:OnEndOfGame()
   end
   -- FIXME: will we be using Fretta's GM:EndOfGame? if not, above not needed

   -- Any dmg limitations are handled in our EntityTakeDamage hook
   function GM:PlayerShouldTakeDamage(victim, attacker)
      return true
   end

   -- Don't see this called anywhere, nor does base gm have it, but hey
   function GM:PostPlayerDeath(ply)
   end

   -- Fretta has a timeleft command, but it's not very meaningful here, oh well
   function GM:GetGameTimeLeft()
      return math.max(0, (GetConVar("ttt_time_limit_minutes"):GetInt() * 60) - CurTime())
   end


   -- The thing with Fretta's round handling is that it's all very nice and all
   -- but I already have something more appropriate in place. So I have to turn
   -- it all off with some ugly hacks.

   function GM:CheckPlayerDeathRoundEnd()
   end
   hook.Remove("PlayerDisconnect", "RoundCheck_PlayerDisconnect")
   hook.Remove("PostPlayerDeath", "RoundCheck_PostPlayerDeath")

   -- None of the other timer and round stuff should ever be started up because
   -- we override GM:Initialize


   -- And some spectator stuff we already have
   concommand.Remove("spec_mode")
   concommand.Remove("spec_next")
   concommand.Remove("spec_prev")

else -- CLIENT

   -- fuck off deathnotice element
   hook.Remove("InitPostEntity", "CreateDeathNotify")

   function GM:DrawPlayerRing(ply)
   end
   hook.Remove("PrePlayerDraw", "DrawPlayerRing")

   function GM:InputMouseApply(cmd, x, y, angle)
   end
end

-- We don't need all the CallClassFunction stuff Fretta does.

function GM:Move(ply, mv)
end

function GM:KeyPress(ply, key)
end

function GM:KeyRelease(ply, key)
end

function GM:CalcView( ply, origin, angles, fov )
   local view = {origin=origin, angles=angles, fov=fov}
   
   local wep = ply:GetActiveWeapon()
   if ( ValidEntity( wep ) ) then
      
      local func = wep.GetViewModelPosition
      if ( func ) then view.vm_origin,  view.vm_angles = func( wep, origin*1, angles*1 ) end
      
      local func = wep.CalcView
      if ( func ) then view.origin, view.angles, view.fov = func( wep, ply, origin*1, angles*1, fov ) end
      
   end

   return view
end

