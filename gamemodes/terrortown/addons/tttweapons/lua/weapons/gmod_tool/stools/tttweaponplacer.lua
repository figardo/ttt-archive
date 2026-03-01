
TOOL.Category = "Trouble in Terrorist Town"
TOOL.Name = "TTT Weapon Placer"
TOOL.Command = nil
TOOL.ConfigName = ""

TOOL.ClientConVar["weapon"] = "weapon_zm_pistol"
TOOL.ClientConVar["frozen"] = "0"


cleanup.Register("ttt_weapons")


if CLIENT then
   language.Add( "Tool_tttweaponplacer_name", "TTT Weapon Placer" )
   language.Add( "Tool_tttweaponplacer_desc", "Spawn TTT weapon dummies and export their placement" )
   language.Add( "Tool_tttweaponplacer_0", "Click to spawn your selected weapon dummy." )
   language.Add( "Tool_tttweaponplacer_1", "Think hard about your life." )
   language.Add("Cleanup_ttt_weapons", "TTT Dummy Weapons/ammo")
end

local weps = {
   weapon_zm_pistol = "models/weapons/w_pist_fiveseven.mdl",
   weapon_zm_shotgun = "models/weapons/w_shot_xm1014.mdl",
   weapon_zm_mac10 = "models/weapons/w_smg_mac10.mdl",
   weapon_zm_revolver = "models/weapons/w_pist_deagle.mdl",
   weapon_zm_rifle = "models/weapons/w_snip_scout.mdl",
   weapon_zm_sledge = "models/weapons/w_mach_m249para.mdl",
   weapon_zm_molotov = "models/weapons/w_eq_flashbang.mdl",
   
   weapon_ttt_confgrenade = "models/weapons/w_eq_fraggrenade.mdl",
   weapon_ttt_smokegrenade = "models/weapons/w_eq_smokegrenade.mdl",
   weapon_ttt_m16 = "models/weapons/w_rif_m4a1.mdl",

   item_ammo_pistol_ttt= "models/items/boxsrounds.mdl",
   item_ammo_smg1_ttt= "models/items/boxmrounds.mdl",
   item_ammo_revolver_ttt = "models/items/357ammo.mdl",
   item_ammo_357_ttt = "models/items/357ammo.mdl",
   item_box_buckshot_ttt = "models/items/boxbuckshot.mdl"
};


for cls, mdl in pairs(weps) do
   local tbl = {
      Type = "anim",
      Model = Model(mdl),
   };

   if cls == "item_ammo_revolver_ttt" then
      tbl.Initialize = function(s) s:SetColor(255, 100, 100, 255) end
   end

   scripted_ents.Register(tbl, cls, false)
end


function TOOL:LeftClick( trace )
   local cls = self:GetClientInfo("weapon")
   local mdl = weps[cls]

   if not cls or not mdl then return end

   local ent = ents.Create(cls)
   ent:SetModel(mdl)
   ent:SetPos(trace.HitPos)
   ent:SetCollisionGroup(COLLISION_GROUP_WEAPON)
   ent:SetSolid(SOLID_VPHYSICS)
   ent:SetMoveType(MOVETYPE_VPHYSICS)
   ent:PhysicsInit(SOLID_VPHYSICS)

   local tr = util.TraceEntity({start=trace.StartPos, endpos=trace.HitPos, filter=self:GetOwner()}, ent)
   if tr.Hit then
      ent:SetPos(tr.HitPos)
   end

   ent:Spawn()

   ent:PhysWake()

   undo.Create("TTTWeapon")
   undo.AddEntity(ent)
   undo.SetPlayer(self:GetOwner())
   undo.Finish()

   self:GetOwner():AddCleanup("ttt_weapons", ent)
end
 
function TOOL:RightClick( trace )
   RunConsoleCommand("say", "I smell.")
end

function TOOL.BuildCPanel(panel) -- note that this is not a method, REAL NICE
   panel:AddControl( "Header", { Text = "#Tool_tttweaponplacer_name", Description = "#Tool_tttweaponplacer_desc"})

   local opts = {}
   for w, mdl in pairs(weps) do
      opts[w] = {tttweaponplacer_weapon = w}
   end

   panel:AddControl("ListBox", { Label = "Weapons", Height = "200", Options = opts } )

   panel:AddControl("Label", {Text="Export", Description="Export weapon placements"})
   --panel:AddControl("CheckBox", {Label="Export frozen ents only", "Only export weapon dummies that have been frozen", "tttweaponplacer_frozen"})

   panel:AddControl( "Button",  { Label	= "Export to file", Command = "tttweaponplacer_export", Text = "Export:"})

   panel:AddControl("Label", {Text="Import", Description="Import weapon placements"})
   --panel:AddControl("CheckBox", {Label="Auto-freeze imported ents", "Freeze entities after importing and creating them", "tttweaponplacer_freezeimports"})

   panel:AddControl( "Button",  { Label	= "Import from file", Command = "tttweaponplacer_import", Text = "Import:"})
end

-- This shit will break terribly in MP
if SERVER or CLIENT then
   -- Could just do a GLON dump, but it's nice if the "scripts" are sort of
   -- human-readable so it's easy to go in and delete all pistols or something.
   local function Export(ply, cmd, args)
      if not IsValid(ply) then return end

      local map = string.lower(game.GetMap())

      if not map then return end

      --local frozen_only = GetConVar("tttweaponplacer_frozen"):GetBool()
      local frozen_only = false

      local buf =  "# Trouble in Terrorist Town weapon/ammo placement overrides\n"
      buf = buf .. "# For map: " .. map .. "\n"
      buf = buf .. "# Exported by: " .. ply:Nick() .. "\n"
      local num = 0
      for cls, mdl in pairs(weps) do
         for _, ent in pairs(ents.FindByClass(cls)) do
            if IsValid(ent) then
               if not frozen_only or not ent:GetPhysicsObject():IsMoveable() then
                  num = num + 1
                  buf = buf .. Format("%s\t%s\t%s\n", cls, tostring(ent:GetPos()), tostring(ent:GetAngles()))
               end
            end
         end
      end

      local fname = "ttt/maps/" .. map .. ".txt"
      
      file.Write(fname, buf)

      ply:ChatPrint(num .. " placements saved to /garrysmod/data/" .. fname)
   end
   concommand.Add("tttweaponplacer_export", Export)

   local function SpawnDummyEnt(cls, pos, ang)
      if not cls or not pos or not ang then return false end

      local mdl = weps[cls]
      if not mdl then return end

      local ent = ents.Create(cls)
      ent:SetModel(mdl)
      ent:SetPos(pos)
      ent:SetAngles(ang)
      ent:SetCollisionGroup(COLLISION_GROUP_WEAPON)
      ent:SetSolid(SOLID_VPHYSICS)
      ent:SetMoveType(MOVETYPE_VPHYSICS)
      ent:PhysicsInit(SOLID_VPHYSICS)
      
      ent:Spawn()
   end


   local function Import(ply, cmd, args)
      if not IsValid(ply) then return end
      local map = string.lower(game.GetMap())
      if not map then return end

      local fname = "ttt/maps/" .. map .. ".txt"

      if not file.Exists(fname) then
         ply:ChatPrint(fname .. " not found!")
         return
      end

      local buf = file.Read(fname)
      local lines = string.Explode("\n", buf)
      local num = 0
      for k, line in ipairs(lines) do
         if not string.match(line, "^#") and line != "" then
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

               fail = SpawnDummyEnt(cls, pos, ang)
            end

            if fail then
               ErrorNoHalt("Invalid line " .. k .. " in " .. fname .. "\n")
            else
               num = num + 1
            end
         end
      end

      ply:ChatPrint("Spawned " .. num .. " dummy weapon/ammo ents")
   end
   concommand.Add("tttweaponplacer_import", Import)
end