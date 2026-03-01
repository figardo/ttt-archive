local meta = FindMetaTable( "Entity" )

if not meta then return end

function meta:IsExplosive()
   local kv = self:GetKeyValues()["ExplodeDamage"]
   return self:Health() > 0 and kv and kv > 0
end

