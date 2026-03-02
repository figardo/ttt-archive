
--- Credit transfer tab for equipment menu

function CreateTransferMenu(parent)
   local dform = vgui.Create("DForm", parent)
   dform:SetName("Transfer credits")
   dform:StretchToParent(0,0,0,0)
   dform:SetAutoSize(false)

   if LocalPlayer():GetCredits() <= 0 then
      dform:Help("You have no credits to give!")
      return dform
   end

   local bw, bh = 100, 20
   local dsubmit = vgui.Create("DButton", dform)
   dsubmit:SetSize(bw, bh)
   dsubmit:SetDisabled(true)
   dsubmit:SetText("Send a credit")
   
   local selected_uid = nil

   local dpick = vgui.Create("DMultiChoice", dform)
   dpick.OnSelect = function(s, idx, val, data)
                       if data then
                          selected_uid = data
                          dsubmit:SetDisabled(false)
                       end
                    end

   dpick:SetWide(250)

   -- fill combobox
   local r = LocalPlayer():GetRole()
   for _, p in pairs(player.GetAll()) do
      if IsValid(p) and p:IsActiveRole(r) and p != LocalPlayer() then
         dpick:AddChoice(p:Nick(), p:UniqueID())
      end
   end

   -- select first player by default
   if dpick:GetOptionText(1) then dpick:ChooseOptionID(1) end

   dsubmit.DoClick = function(s)
                        if selected_uid then
                           RunConsoleCommand("ttt_transfer_credits", tostring(selected_uid) or "-1", "1")
                        end
                     end

   dsubmit.Think = function(s)
                      if LocalPlayer():GetCredits() < 1 then
                         s:SetDisabled(true)
                      end
                   end

   dform:AddItem(dpick, dsubmit)

   dform:Help("You can only transfer credits to fellow " .. (LocalPlayer():IsTraitor() and "Traitors" or "Detectives") .. ".")

   return dform
end
