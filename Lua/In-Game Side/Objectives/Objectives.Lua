--[[
      .\hksc.exe '.\Scripts\Objectives.Lua' -o 'c:\Program Files (x86)\Call of Duty Black Ops 4\project-bo4\mods\EnhancementModT8\Lua\Objectives.luac'
]]

------------------------

if CoD.isFrontend or CoD.isMultiplayer or CoD.isWarzone then
	return
end

CoD.InitEnhLuaFile()

------------------------

local PingImages = {
      [1] = "ping_icon",
      [2] = "vulture_weap",
      [3] = "vulture_pap",
      [4] = "vulture_perk"
}

-- bo7 objective marker
local DirectedImages = {
      [1] = "enh_bo7dm_obj",
}

local DirectedHints = {
      [10000] = "Poison Zombie",
      [10001] = "Water Zombie",
      [10002] = "Lightning Zombie",
      [10003] = "Fire Zombie",

      [20001] = "The Sun",
      [20002] = "Mercury",
      [20003] = "Venus",
      [20004] = "Mars",
      [20005] = "Jupiter",
      [20006] = "Saturn",
      [20007] = "Uranus",
      [20008] = "Neptune",
      [20009] = "Moon",

      [30001] = "The Sun's Orb",
      [30002] = "Mercury's Orb",
      [30003] = "Venus's Orb",
      [30004] = "Mars's Orb",
      [30005] = "Jupiter's Orb",
      [30006] = "Saturn's Orb",
      [30007] = "Uranus's Orb",
      [30008] = "Neptune's Orb",
      [30009] = "Moon's Orb",
}

-- dotn telescope signs
local ZodiacSigns = { "Aquarius", "Pisces", "Aries", "Taurus", "Gemini", "Cancer", "Leo", "Virgo", "Libra", "Scorpio", "Sagittarius", "Capricorn" }
-- ancient evil
DirectedHints[50000] = "Wait"
DirectedHints[50001] = "NOW!"
DirectedHints[50010] = "Charon"
DirectedHints[50011] = "Gaia"
DirectedHints[50012] = "Hemera"
DirectedHints[50013] = "Ouranos"
DirectedHints[50020] = "Hand!"
for turns = 1, 4 do
      DirectedHints[50100 + turns] = "Shoot x" .. turns
end

-- alpha omega clocks
for hour = 0, 13 do
      for minute = 0, 45, 15 do
            local shown = hour
            if hour == 0 then
                  shown = 12
            elseif hour > 12 then
                  shown = hour - 12
            end
            DirectedHints[60000 + hour * 100 + minute] = string.format("%d:%02d", shown, minute)
      end
end

-- alpha omega code
for hour = 0, 13 do
      for minute = 0, 45, 15 do
            DirectedHints[80000 + hour * 100 + minute] = string.format("Code %04d", hour * 100 + minute)
      end
end

-- tag dials
for count = 1, 9 do
      DirectedHints[70000 + count] = "Left x" .. count
      DirectedHints[70100 + count] = "Right x" .. count
end
DirectedHints[70200] = "Done"

for order = 0, 2 do
      for sign = 0, 11 do
            DirectedHints[40000 + order * 12 + sign] = (order + 1) .. ": " .. ZodiacSigns[sign + 1]
      end
end

------------------------

-- this is used for directed, pings (health bars: Objectives3D.Lua)
CoD.ObjectivesReload = function()
      -- objectives stuff
      CoD.EnhObjective = InheritFrom( LUI.UIElement )
      CoD.EnhObjective.__defaultWidth = 120
      CoD.EnhObjective.__defaultHeight = 180
      CoD.EnhObjective.new = function ( f1_arg0, f1_arg1, f1_arg2, f1_arg3, f1_arg4, f1_arg5, f1_arg6, f1_arg7, f1_arg8, f1_arg9 )
            local self = LUI.UIElement.new( f1_arg2, f1_arg3, f1_arg4, f1_arg5, f1_arg6, f1_arg7, f1_arg8, f1_arg9 )
            CoD.BaseUtility.CreateControllerModel( f1_arg1, "interactivePrompt.activeObjectiveID" )
            self:setClass( CoD.EnhObjective )
            self.id = "EnhObjective"
            self.soundSet = "default"
            self.anyChildUsesUpdateState = true
            f1_arg0:addElementToPendingUpdateStateList( self )

            ---------------------------- ---------------------------- ---------------------------- ----------------------------

            local vulture_image = LUI.UIImage.new(0.5, 0.5, -32, 32, 0.5, 0.5, -32, 32)
            vulture_image:setImage(RegisterImage(@"vulture_box"))
            vulture_image:setRGB(1, 1, 1)
            vulture_image:setAlpha(0)
            self:addElement(vulture_image)
            self.vulture_image = vulture_image

            -- marker ping
            local bo7_ping = LUI.UIImage.new(0.5, 0.5, -32, 32, 0.5, 0.5, -32, 32)
            bo7_ping:setImage(RegisterImage(@"enh_bo7dm_obj_outer"))
            bo7_ping:setMaterial(LUI.UIImage.GetCachedMaterial(@"ui_add"))
            bo7_ping:setRGB(1, 0.76, 0.3)
            bo7_ping:setAlpha(0)
            self:addElement(bo7_ping)
            self.bo7_ping = bo7_ping
            local ping_step = 0
            local function BO7Ping()
                  if not self.bo7_pinging then
                        return
                  end
                  ping_step = ping_step % 3 + 1
                  if ping_step == 1 then
                        bo7_ping:beginAnimation(1)
                        bo7_ping:setScale(0.9, 0.9)
                        bo7_ping:setAlpha(0.8 * (self.bo7_icon_alpha or 1))
                  elseif ping_step == 2 then
                        bo7_ping:beginAnimation(1100)
                        bo7_ping:setScale(1.7, 1.7)
                        bo7_ping:setAlpha(0)
                  else
                        bo7_ping:beginAnimation(700)
                        bo7_ping:setAlpha(0)
                  end
            end
            bo7_ping:registerEventHandler("transition_complete_keyframe", function (element, event)
                  if not event.interrupted then
                        BO7Ping()
                  end
            end)

            local ping_image = LUI.UIImage.new(0.5, 0.5, -32, 32, 0.5, 0.5, -32, 32)
            ping_image:setImage(RegisterImage(@"vulture_box"))
            ping_image:setRGB(1, 1, 1)
            ping_image:setAlpha(0)
            self:addElement(ping_image)
            self.ping_image = ping_image

            local hint_objective = LUI.UIText.new( 0.5, 0.5, -192, 192, 0.5, 0.5, 52, 82)
            hint_objective:setText( "" )
            hint_objective:setTTF( "skorzhen" )
            hint_objective:setRGB( 1, 0.85, 0.66 )
            hint_objective:setMaterial( LUI.UIImage.GetCachedMaterial( @"hash_90D57B1E92D39D7" ) )
            hint_objective:setShaderVector( 0, 0.8, 0, 0, 0 )
            hint_objective:setShaderVector( 1, 0, 0, 0, 0 )
            hint_objective:setShaderVector( 2, 1, 1, 1, 0.4 )
            hint_objective:setLetterSpacing( 2 )
            hint_objective:setAlignment( Enum[@"luialignment"][@"lui_alignment_center"] )
            hint_objective:setAlignment( Enum[@"luialignment"][@"lui_alignment_bottom"] )
            hint_objective:setBackingType( 2 )
            hint_objective:setBackingXPadding( 6 )
            hint_objective:setBackingYPadding( 4 )
            hint_objective:setBackingImage( RegisterImage( @"hash_675D661B612187DF" ) )
            LUI.OverrideFunction_CallOriginalFirst( hint_objective, "setText", function ( element, controller )
                  ScaleWidgetToLabelCentered( self, element, 4 )
            end )
            self:addElement( hint_objective )
            self.hint_objective = hint_objective

            local WaypointText = CoD.Waypoint_TextBG_Zm.new( f1_arg0, f1_arg1, 0.5, 0.5, -60, 60, 0.5, 0.5, -85, -55 )
            WaypointText:mergeStateConditions( {
                  {
                        stateName = "Contested",
                        condition = function ( menu, element, event )
                              return CoD.WaypointUtility.ShouldShowWaypointAsContested( f1_arg1, self )
                        end
                  },
                  {
                        stateName = "Protect",
                        condition = function ( menu, element, event )
                              return CoD.WaypointUtility.ShouldShowWaypointAsProtect( f1_arg1, self )
                        end
                  }
            } )
            WaypointText:linkToElementModel( WaypointText, "clientUseMask", true, function ( model )
                  f1_arg0:updateElementState( WaypointText, {
                        name = "model_validation",
                        menu = f1_arg0,
                        controller = f1_arg1,
                        modelValue = model:get(),
                        modelName = "clientUseMask"
                  } )
            end )
            WaypointText:linkToElementModel( WaypointText, "gamemodeFlags", true, function ( model )
                  f1_arg0:updateElementState( WaypointText, {
                        name = "model_validation",
                        menu = f1_arg0,
                        controller = f1_arg1,
                        modelValue = model:get(),
                        modelName = "gamemodeFlags"
                  } )
            end )
            WaypointText:linkToElementModel( WaypointText, "distanceText", true, function ( model )
                  f1_arg0:updateElementState( WaypointText, {
                        name = "model_validation",
                        menu = f1_arg0,
                        controller = f1_arg1,
                        modelValue = model:get(),
                        modelName = "distanceText"
                  } )
            end )
            WaypointText:linkToElementModel( WaypointText, "clamped", true, function ( model )
                  f1_arg0:updateElementState( WaypointText, {
                        name = "model_validation",
                        menu = f1_arg0,
                        controller = f1_arg1,
                        modelValue = model:get(),
                        modelName = "clamped"
                  } )
            end )
            WaypointText:linkToElementModel( WaypointText, "text", true, function ( model )
                  f1_arg0:updateElementState( WaypointText, {
                        name = "model_validation",
                        menu = f1_arg0,
                        controller = f1_arg1,
                        modelValue = model:get(),
                        modelName = "text"
                  } )
            end )
            WaypointText:linkToElementModel( self, nil, false, function ( model )
                  WaypointText:setModel( model, f1_arg1 )
            end )
            WaypointText:linkToElementModel( self, "text", true, function ( model )
                  local f22_local0 = model:get()
                  if f22_local0 ~= nil then
                        WaypointText.WaypointTextWithBG.text:setText( Engine[@"hash_4F9F1239CFD921FE"]( f22_local0 ) )
                  end
            end )
            WaypointText:linkToElementModel( self, "distanceText", true, function ( model )
                  local f23_local0 = model:get()
                  if f23_local0 ~= nil then
                        WaypointText.DistanceTextWithBG.text:setText( LocalizeIntoStringIfNotEmpty( @"hash_37235825812D46C6", f23_local0 ) )
                  end
            end )
            WaypointText:setAlpha(0)
            self:addElement( WaypointText )
            self.WaypointText = WaypointText

            -- marker distance
            local bo7_dist_shadow = LUI.UIText.new( 0.5, 0.5, -78.5, 81.5, 0.5, 0.5, 30, 48 )
            local bo7_dist = LUI.UIText.new( 0.5, 0.5, -80, 80, 0.5, 0.5, 30, 48 )
            for _, text in ipairs( { bo7_dist_shadow, bo7_dist } ) do
                  text:setTTF( "enh_bo7_hyperspace_heavy" )
                  text:setAlignment( Enum[@"luialignment"][@"lui_alignment_center"] )
                  text:setAlignment( Enum[@"luialignment"][@"lui_alignment_top"] )
                  text:setText( "" )
                  self:addElement( text )
            end
            bo7_dist_shadow:setRGB( 0, 0, 0 )
            bo7_dist_shadow:setAlpha( 0.6 )
            bo7_dist:setRGB( 1, 1, 1 )
            bo7_dist_shadow:setAlpha( 0 )
            bo7_dist:setAlpha( 0 )
            self.bo7_dist = bo7_dist
            self.bo7_dist_shadow = bo7_dist_shadow
            bo7_dist:linkToElementModel( self, "distanceText", true, function ( model )
                  local value = model:get()
                  if value ~= nil then
                        local text = LocalizeIntoStringIfNotEmpty( @"hash_37235825812D46C6", value )
                        bo7_dist:setText( text )
                        bo7_dist_shadow:setText( text )
                  end
            end )

            -- damage
            local DamageText = LUI.UIText.new(0.5, 0.5, -375, 375, 0.5, 0.5, -20, 35)

            DamageText:setText("")

            DamageText:setTTF( "shield_mom" )

            DamageText:setRGB(0, 1, 1)

            DamageText:setShaderVector( 0, 0, 0, 0, 0 )
            DamageText:setShaderVector( 1, 0.5, 0, 0, 0 )
            DamageText:setShaderVector( 2, 0, 0, 0, 0 )
            DamageText:setShaderVector( 3, 0, 0, 0, 0 )
            DamageText:setShaderVector( 4, 0, 0, 0, 0 )

            DamageText:setLetterSpacing( 0.5 )

            DamageText:setAlignment( Enum[@"luialignment"][@"lui_alignment_center"] )
            DamageText:setAlignment( Enum[@"luialignment"][@"lui_alignment_top"] )

            self:addElement( DamageText )
            self.DamageText = DamageText

            -- updating info
            self:subscribeToGlobalModel(controller, "PerController", "scriptNotify", function ( model )
                  if CoD.ModelUtility.IsParamModelEqualToHashString( model, @"enhancement_objective_visibility" ) then
                        local scriptData = CoD.GetScriptNotifyData(model)
                        
                        local main_id = self.objId
                        local id = scriptData[1]
                        local hide_show = scriptData[2]

                        --CoD.EnhModPrintInfo("got lua notify: " .. main_id)

                        if id == main_id then

                        if hide_show == 1 then 
                              --self:beginAnimation( 1010 )
                              if scriptData[3] == nil then
                                    local IsOff = CoD.ModelUtility.IsSelfModelValueTrue( self, f1_arg1, "isOffscreen" ) 

                                    if IsOff then
                                          self:setAlpha(0)
                                    else
                                          self:setAlpha(1)
                                    end
                              elseif scriptData[4] ~= nil then
                                    local iconAlpha = math.max(0, math.min(1, scriptData[4] / 100))
                                    local labelAlpha = iconAlpha
                                    if scriptData[5] ~= nil then
                                          labelAlpha = math.max(0, math.min(1, scriptData[5] / 100))
                                    end

                                    local IsOff = CoD.ModelUtility.IsSelfModelValueTrue( self, f1_arg1, "isOffscreen" )
                                    if IsOff then
                                          iconAlpha = math.max(iconAlpha, 0.35)
                                          labelAlpha = math.max(labelAlpha, 0.35)
                                    end

                                    self.bo7_icon_alpha = iconAlpha
                                    self:setAlpha(1)
                                    self.ping_image:setAlpha(iconAlpha)
                                    self.bo7_dist:setAlpha(labelAlpha)
                                    self.bo7_dist_shadow:setAlpha(labelAlpha * 0.6)
                                    self.hint_objective:setAlpha(labelAlpha)
                                    if iconAlpha <= 0.05 then
                                          self.bo7_ping:setAlpha(0)
                                    end
                              else
                                    self:setAlpha(1)
                              end
                               --CoD.EnhModPrintInfo("Displaying Objective " .. self.objId)
                        elseif hide_show == 2 then
                              --CoD.EnhModPrintInfo("setting up objective for vulture: " .. self.objId)

                              -- vulutre's
                              local ImageID = scriptData[3]
                              self.bo7_pinging = false
                              self.bo7_ping:setAlpha(0)
                              self.bo7_dist:setAlpha(0)
                              self.bo7_dist_shadow:setAlpha(0)

                              
                              self.DamageText:setText("")

                              self.vulture_image:setAlpha(1)

                              if ImageID < 10 then
                                    self.vulture_image:setImage(RegisterImage(VultureAidImage[ImageID]))
                              else
                                    self.vulture_image:setImage(RegisterImage(VultureAidImagePerks[ImageID]))
                              end

                              -- resize for pap image
                              if ImageID == 3 then
                                    --self.vulture_image:setScale(1.5, 1.5)
                              end

                              if ImageID == 4 then
                                    self.vulture_image:setScale(0.75, 0.75)
                              end

                        elseif hide_show == 3 then
                              --CoD.EnhModPrintInfo("setting up objective for ping: " .. self.objId)

                              --PlaySoundAlias( "uin_paint_image_flip_toggle" )

                              -- ping's
                              local ImageID = scriptData[3]
                              self.bo7_pinging = false
                              self.bo7_ping:setAlpha(0)
                              self.bo7_dist:setAlpha(0)
                              self.bo7_dist_shadow:setAlpha(0)
                              local ClientNum = scriptData[4]

                              
                              self.DamageText:setText("")
                              
                              self.ping_image:setAlpha(1)
                              
                              
                              if ClientNum == 0 then
                                    self.ping_image:setRGB(0, 0, 1)
                              else
                                    self.ping_image:setRGB(ZombieClientScoreboardColor(ClientNum))
                              end

                              self.ping_image:setImage(RegisterImage(PingImages[ImageID]))
                              
                              -- directed ping
                        elseif hide_show == 4 then
                              CoD.EnhModPrintInfo("setting up objective for directed: " .. self.objId)
                              self.DamageText:setText("")
                              self.hint_objective:setText("")

                              local ImageID = scriptData[3]
                              local ExtraText = scriptData[4]
                              local ExtraText2 = scriptData[5]

                              -- bo7 marker
                              self.WaypointText:setAlpha(0)
                              self.bo7_icon_alpha = 1
                              self.bo7_dist:setAlpha(1)
                              self.bo7_dist_shadow:setAlpha(0.6)
                              self.ping_image:setRGB( 1, 1, 1 )
                              self.ping_image:setAlpha(1)
                              self.hint_objective:setAlpha(1)
                              self.ping_image:setImage(RegisterImage(DirectedImages[ImageID] or DirectedImages[1]))
                              if not self.bo7_pinging then
                                    self.bo7_pinging = true
                                    BO7Ping()
                              end

                              if ExtraText ~= nil and ExtraText ~= "" then
                                    self.hint_objective:setText(ExtraText)

                                    if DirectedHints[ExtraText] ~= nil then
                                          self.hint_objective:setText(DirectedHints[ExtraText])
                                    -- keypad codes
                                    elseif type(ExtraText) == "number" and ExtraText >= 90000 and ExtraText < 100000 then
                                          self.hint_objective:setText(string.format("Code %04d", ExtraText - 90000))
                                    end
                              end
                              if ExtraText2 ~= nil and ExtraText2 ~= "" then
                                    self.hint_objective:setText(ExtraText .. "/" .. ExtraText2)
                              end
                        else 
                              self:setAlpha(0)
                              self.DamageText:setText("")
                              self.bo7_icon_alpha = 0
                              self.bo7_pinging = false
                              self.bo7_ping:setAlpha(0)
                              self.bo7_dist:setAlpha(0)
                              self.bo7_dist_shadow:setAlpha(0)
                              self.ping_image:setAlpha(0)
                              self.hint_objective:setAlpha(0)
                        end
                        end
                  end
            end)

            self:setAlpha(0)

            --CoD.EnhModPrintInfo("Init an Objective..")

            ---------------------------- ---------------------------- ---------------------------- ----------------------------

            return self
      end
      
      CoD.EnhObjective.__resetProperties = function ( f66_arg0 )
            
      end
      
      CoD.EnhObjective.__clipsPerState = {
            
      }

      CoD.EnhObjective.__onClose = function ( f73_arg0 )
            f73_arg0.vulture_image:close()
            f73_arg0.ping_image:close()
            f73_arg0.bo7_ping:close()
            f73_arg0.bo7_dist:close()
            f73_arg0.bo7_dist_shadow:close()
            f73_arg0.hint_objective:close()
            f73_arg0.DamageText:close()
      end
end