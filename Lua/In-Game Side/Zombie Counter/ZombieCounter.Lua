--[[
      .\hksc.exe '.\Scripts\ZombieCounter.Lua' -o 'c:\Program Files (x86)\Call of Duty Black Ops 4\project-bo4\mods\EnhancementModT8\Lua\ZombieCounter.luac'
]]

------------------------

if CoD.isFrontend or CoD.isMultiplayer or CoD.isWarzone then
	return
end

CoD.InitEnhLuaFile()

------------------------

CoD.EnhZombieCounterElement = nil
CoD.EnhZombieCounterPreset = 1

local function ApplyCounterPosition(elem, preset)
      if elem == nil then
            return
      end

      if Engine[@"getdvarint"]("shield_enh_Counter_CustomPos") == 1 then
            local x = math.max(0, math.min(1620, Engine[@"getdvarint"]("shield_enh_Counter_PosX") or 5))
            local y = math.max(0, math.min(1046, Engine[@"getdvarint"]("shield_enh_Counter_PosY") or 550))
            elem:setLeftRight(0, 0, x, x + 600)
            elem:setTopBottom(0, 0, y, y + 30)
            return
      end

      if preset == 5 then
            elem:setTopBottom(0, 0, 0, 30)
            elem:setLeftRight(0, 0, 5, 0)
      elseif preset == 4 then
            elem:setTopBottom(0, 0, 0, 30)
            elem:setLeftRight(0.84, 0, 5, 0)
      elseif preset == 3 then
            elem:setTopBottom(0.51, 0.51, 0, 30)
            elem:setLeftRight(0.84, 0, 5, 0)
      elseif preset == 2 then
            elem:setTopBottom(0, 0, 0, 30)
            elem:setLeftRight(0.43, 0, 5, 0)
      elseif preset == 1 then
            elem:setTopBottom(0.51, 0.51, 0, 30)
            elem:setLeftRight(0, 0, 5, 0)
      else
            CoD.EnhModPrintInfo("Counter Error: Unknwon Position")
      end
end

CoD.UpdateZombieCounterPosition = function()
      if CoD.EnhZombieCounterElement ~= nil then
            ApplyCounterPosition(CoD.EnhZombieCounterElement, CoD.EnhZombieCounterPreset or 1)
      end
end

CoD.ApplyZombieCounter = function(hud, controller)
      -- defaults...
      local TextColor = 1
      local NumberColor = 1
      local Counter_Position = 1
      local Counter_OnlyZombies = 0
      local LastFontStyle = -1

      local enhancement_zombie_counter = LUI.UIText.new(0, 0, 5, 0, 0.51, 0.51, 0, 30)
      enhancement_zombie_counter:setText("")
      enhancement_zombie_counter:setTTF("notosans_bold")
      enhancement_zombie_counter:setAlignment( Enum[@"luialignment"][@"lui_alignment_left"] )
      CoD.EnhZombieCounterElement = enhancement_zombie_counter

      local function ApplyLocalCounterConfig()
            local tc = Engine[@"getdvarint"]("shield_enh_Counter_TextColor")
            local nc = Engine[@"getdvarint"]("shield_enh_Counter_NumberColor")
            local pos = Engine[@"getdvarint"]("shield_enh_Counter_Position")
            local onlyRem = Engine[@"getdvarint"]("shield_enh_Counter_OnlyRemainingZombies")
            local fontStyle = Engine[@"getdvarint"]("shield_enh_Counter_FontStyle")

            TextColor = (tc ~= nil) and tc or 1
            NumberColor = (nc ~= nil) and nc or 1
            if pos == nil or pos < 1 or pos > 5 then
                  pos = 1
            end
            Counter_Position = pos
            Counter_OnlyZombies = (onlyRem == 1) and 1 or 0
            CoD.EnhZombieCounterPreset = Counter_Position

            if fontStyle == nil or fontStyle < 1 or fontStyle > 8 then
                  fontStyle = 1
            end
            if fontStyle ~= LastFontStyle then
                  LastFontStyle = fontStyle
                  if fontStyle == 1 then
                        enhancement_zombie_counter:setTTF("notosans_bold")
                  elseif fontStyle == 2 then
                        enhancement_zombie_counter:setTTF("notosans_light")
                  elseif fontStyle == 3 then
                        enhancement_zombie_counter:setTTF("ttmussels_regular")
                  elseif fontStyle == 4 then
                        enhancement_zombie_counter:setTTF("notosans_regular")
                  elseif fontStyle == 5 then
                        enhancement_zombie_counter:setTTF("skorzhen")
                  elseif fontStyle == 6 then
                        enhancement_zombie_counter:setTTF("dinnext_regular")
                  elseif fontStyle == 7 then
                        enhancement_zombie_counter:setTTF("ttmussels_demibold")
                  elseif fontStyle == 8 then
                        enhancement_zombie_counter:setTTF("shield_mom")
                  end
            end

            ApplyCounterPosition(enhancement_zombie_counter, Counter_Position)
      end

      ApplyLocalCounterConfig()

      enhancement_zombie_counter:subscribeToGlobalModel(controller, "PerController", "scriptNotify", function ( model )
            if CoD.ModelUtility.IsParamModelEqualToHashString( model, @"enhancement_zombie_counter" ) then
                  if Engine[@"getdvarint"]("shield_enh_Counter_Enabled") ~= 1 then
                        enhancement_zombie_counter:setText("")
                        return
                  end

                  local scriptData = CoD.GetScriptNotifyData(model)
                  if scriptData == nil then
                        return
                  end

                  if scriptData[1] == 0 then
                        enhancement_zombie_counter:setText("") -- remove
                  elseif scriptData[1] == 1 then
                        ApplyLocalCounterConfig()
                        if Counter_OnlyZombies == 1 then
                              enhancement_zombie_counter:setText("^" .. NumberColor .. scriptData[3] .. " " .. "^" .. TextColor .. "Zombies remaining")
                        else
                              enhancement_zombie_counter:setText("^" .. TextColor .. "Zombies: " .. "^" .. NumberColor .. scriptData[2] .. " " .. "^" .. TextColor .. "(" .. "^" .. NumberColor .. scriptData[3] .. " " .. "^" .. TextColor .. "remaining)")
                        end
                  elseif scriptData[1] == 2 then
                        ApplyLocalCounterConfig()
                        enhancement_zombie_counter:setText("^3Waiting For Zombies...")
                  elseif scriptData[1] == 3 then
                        -- Client-side: ignore host style overrides; always apply local client settings
                        ApplyLocalCounterConfig()
                  end
            end
      end)
      LUI.OverrideFunction_CallOriginalSecond( enhancement_zombie_counter, "close", function ( el )
            if CoD.EnhZombieCounterElement == el then
                  CoD.EnhZombieCounterElement = nil
            end
      end )
      hud:addElement(enhancement_zombie_counter)
end