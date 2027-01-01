--[[
      .\hksc.exe '.\Scripts\Utils.Lua' -o 'c:\Program Files (x86)\Call of Duty Black Ops 4\project-bo4\mods\EnhancementModT8\Lua\Utils.luac'
]]

------------------------

if CoD.isFrontend or CoD.isMultiplayer or CoD.isWarzone then
	return
end

CoD.InitEnhLuaFile = function()
      require( "ui/uieditor/menus/startgameflow/loading_zm" )
      require( "ui/uieditor/widgets/hud/movieplayback/moviesubtitles" )
      require( "ui/uieditor/widgets/loadinganimation/loadingscreenskipprompt" )
      require( "ui/uieditor/widgets/notifications/xp/doublexpiconsleftaligned" )
      require( "ui/uieditor/widgets/startgameflow/loadingscreentalkerwidgetcpzm" )
      require( "ui/uieditor/widgets/startgameflow/loadingscreensharedcpzm" )
      require( "ui/uieditor/widgets/pc_notif" )
      require( "x64:5c0887595cfb6bb1" )

      require("x64:488c89835c36151") -- gameover needs
      require("x64:5170894c2be18f57")
      require("x64:7e1697b8a432349")

      require( "lua/shared/luareadonlytables" )
      require( "lua/shared/lobbydata" )
      require( "x64:5127dca51df8f7c7" )
      require( "x64:785d6d26960f9bae" )
      require( "x64:675e553bec904d39" )

      require( "ui/utility/overlayutility" )

      require( "x64:206d3dba7fca3db6" )
      require( "ui/uieditor/widgets/notifications/xp/doublexpiconsleftaligned" )
      require( "x64:64e305ae5efd943d" )
      require( "x64:21c6bd5c481bc2be" )
      require( "x64:3f1759af4f758ac8" )
      require( "x64:13a06c735b413259" )
      require( "x64:25526ba46c282c68" )
      require( "x64:362d19097b6da0d8" )
      require( "x64:7b710bc406e458bd" )

      require( "ui/uieditor/widgets/backgroundframes/menuframeingame" )
      require( "ui/uieditor/widgets/startmenu/options/startmenuoptionsbackground" )
      require( "x64:36374709588b8a15" )
      require( "ui/uieditor/widgets/director/directorquitbuttoncontainer" )
      require( "ui/uieditor/widgets/hud/console/consoleentrycontainer" )

      require("x64:5dad384961396711")

      require( "x64:598e888b7d3db378" )
      require( "x64:7d31d988677643" )
      require( "x64:1e4d86781e568c41" )
      require( "x64:2d9b05e07fa074ee" )

      require( "x64:7857aae823214ba2" )
      require( "x64:67139dde30490cc8" )
      require( "x64:776b99ac28573661" )
      require( "x64:4be457f86919afa5" )

      require( "ui/uieditor/widgets/blackmarket/smokewidget" )
      require( "x64:5857f6c026e9ea99" )

      require( "x64:1dddc350afc94b48" )
      require( "x64:3ad2dd10539beaf7" )

      require( "x64:ff22b286a167aad" )

      require( "x64:8c081eae077f5fd" )

      require( "ui/uieditor/widgets/hud/centerconsole/centerconsoleentrycontainer" )

      require( "x64:4c50f23ab4600782" )
      require( "x64:1ee862a5c760e804" )
      require( "ui/uieditor/widgets/lobby/common/fe_listsubheaderpanel" )

      require( "x64:1e974620a2d49d8f" )

      require( "ui/uieditor/widgets/chat/ingame/ingamechatclient" )
      require( "ui/uieditor/widgets/chat/chatclientchatentryscrollviewcontainer" )
      require( "ui/uieditor/widgets/chat/chatclientchatentrystaticview" )
      require( "ui/uieditor/widgets/chat/chatclientfilterbutton" )
      require( "ui/uieditor/widgets/chat/chatclientinputtextbox" )
      require( "ui/uieditor/widgets/emptyfocusable" )

      require( "ui/uieditor/widgets/border" )
      require( "x64:234a25dc398a559c" )

      require( "x64:55814753ce54450b" )

      require( "ui/uieditor/widgets/loadinganimation/animationloadingwidget" )

      require( "x64:69220087c645f831" )
      require( "x64:5edc0771252f0eb7" )
end

CoD.EnhModPrintInfo = function(PrintInfo, DebugName)
	if DebugName ~= nill then
		Engine[@"printinfo"](0, "^1Enhancement LUA Debug: " .. tostring(DebugName) .. " -> " .. tostring(PrintInfo))
	elseif PrintInfo ~= nill then
		Engine[@"printinfo"](0, "^1Enhancement LUA Debug: " .. tostring(PrintInfo))
	end
end

CoD.BO4GetMap = function()
    if(Engine[@"GetCurrentMap"]() == "zm_towers") then return "IX"
    elseif(Engine[@"GetCurrentMap"]() == "zm_escape") then return "Blood"
    elseif(Engine[@"GetCurrentMap"]() == "zm_red") then return "AE"
    elseif(Engine[@"GetCurrentMap"]() == "zm_white") then return "AO"
    elseif(Engine[@"GetCurrentMap"]() == "zm_mansion") then return "Dead"
    elseif(Engine[@"GetCurrentMap"]() == "zm_orange") then return "Tag"
    elseif(Engine[@"GetCurrentMap"]() == "zm_office") then return "Classified"
    elseif(Engine[@"GetCurrentMap"]() == "zm_zodt8") then return "Voyage"
    end

    return "Custom"
end

CoD.GetErrorText = function(controller)
	local errortext = Engine[@"getmodelvalue"]( Engine[@"getmodel"]( DataSources.MessageDialog.getModel(controller), "message" ) )
	if errortext ~= nil then
		if type(errortext) == "xhash" then
			errortext = Engine[@"hash_4F9F1239CFD921FE"]( errortext )
		end
		return errortext
	else
		return "No Error"
	end
end

CoD.ArrayContains = function(array, item)
    if not array then return false end
    for _, value in ipairs(array) do
        if value == item then
            return true
        end
    end
    return false
end

CoD.ArrayRemove = function(array, item)
      if not array then return false end
      for i, value in ipairs(array) do
            if value == item then
                  table.remove(array, i)
                  return true
            end
      end
      return false
end

------------------------
-- Per-Player Unlimited Attachments Sync (Co-Op)
------------------------

local ENH_SYNC_WEAPONS = {
      "ar_accurate_t8",
      "ar_an94_t8",
      "ar_damage_t8",
      "ar_doublebarrel_t8",
      "ar_fastfire_t8",
      "ar_galil_t8",
      "ar_modular_t8",
      "ar_peacekeeper_t8",
      "ar_standard_t8",
      "ar_stealth_t8",
      "tr_damageburst_t8",
      "tr_flechette_t8",
      "tr_longburst_t8",
      "tr_midburst_t8",
      "tr_powersemi_t8",
      "sniper_damagesemi_t8",
      "sniper_fastrechamber_t8",
      "sniper_locus_t8",
      "sniper_mini14_t8",
      "sniper_powerbolt_t8",
      "sniper_powersemi_t8",
      "sniper_quickscope_t8",
      "lmg_heavy_t8",
      "lmg_spray_t8",
      "lmg_standard_t8",
      "lmg_stealth_t8",
      "smg_accurate_t8",
      "smg_capacity_t8",
      "smg_fastburst_t8",
      "smg_fastfire_t8",
      "smg_folding_t8",
      "smg_handling_t8",
      "smg_minigun_t8",
      "smg_standard_t8",
      "smg_vmp_t8",
      "shotgun_fullauto_t8",
      "shotgun_precision_t8",
      "shotgun_pump_t8",
      "shotgun_semiauto_t8",
      "pistol_burst_t8",
      "pistol_fullauto_t8",
      "pistol_revolver_t8",
      "pistol_standard_t8",
      "launcher_standard_t8",
      "special_ballisticknife_t8_dw",
      "special_crossbow_t8"
}

local ENH_SYNC_ATTS = {
      -- Chunk 0 (0..23)
      "reflex", "elo", "holo", "acog", "ir", "nvir", "dualoptic", "recon",
      "compactscope", "pistolscope", "is", "vzoom", "reddot", "dynzoom", "quickdraw", "quickdraw2",
      "grip", "grip2", "stalker", "stalker2", "steadyaim", "steadyaim2", "swayreduc", "hipgrip",
      -- Chunk 1 (24..47)
      "damage", "damage2", "fmj", "fmj2", "extbarrel", "extbarrel2", "suppressed", "extclip",
      "extclip2", "mixclip", "fastreload", "fastreload2", "speedreloader", "adsreload", "rf", "uber",
      "dw", "supply", "barrelchoke", "extrapellets", "holdbreath", "custom1", "custom2", "tacknife",
      -- Chunk 2 (48..71)
      "fastlock", "rocketcache", "high_explosive", "highexplosive", "lockon", "bayonet", "gl", "mk",
      "mms", "rangefinder", "sf", "stackfire", "longbarrel", "extra_blades", "gas_powered", "titaniumbolt",
      "sprintout", "sprintout2", "extmags", "fastmags", "heavybarrel", "thermal", "suppressor", "rapidfire"
}

local ENH_SYNC_ATT_TO_IDX = {}
for i = 1, #ENH_SYNC_ATTS do
      ENH_SYNC_ATT_TO_IDX[ENH_SYNC_ATTS[i]] = i - 1
end

CoD.SetupEnhAttachmentSync = function( hud, controller )
      if hud == nil or hud.EnhAttSyncSetup then
            return
      end
      hud.EnhAttSyncSetup = true

      local syncQueue = {}
      local syncPos = 1
      local syncActive = false
      local tickToggle = false

      local syncRunner = LUI.UIElement.new(0, 0, 0, 0, 0, 0, 0, 0)
      syncRunner:setAlpha(0.001)
      hud:addElement(syncRunner)
      hud.EnhAttSyncRunner = syncRunner

      local function PumpSyncQueue()
            if not syncActive then
                  return
            end
            local ctrl = Engine[@"getprimarycontroller"]()
            local sent = 0
            while syncPos <= #syncQueue and sent < 4 do
                  local payload = syncQueue[syncPos]
                  syncPos = syncPos + 1
                  CoD.BaseUtility.SendCustomMenuResponse(ctrl, "shield_enh_menu", "blah", payload)
                  sent = sent + 1
            end

            if syncPos <= #syncQueue then
                  tickToggle = not tickToggle
                  syncRunner:beginAnimation("enh_att_sync_tick", 60)
                  syncRunner:setAlpha(tickToggle and 0.002 or 0.001)
            else
                  syncActive = false
                  syncQueue = {}
                  syncPos = 1
            end
      end

      syncRunner:registerEventHandler("transition_complete_keyframe", function( element, event )
            if event and event.interrupted then
                  return
            end
            PumpSyncQueue()
      end)

      local function QueueAttachmentSync()
            syncQueue = {}
            syncPos = 1

            if Engine[@"getdvarint"]("shield_enh_AttachmentsLimit") == 1 then
                  syncQueue[#syncQueue + 1] = 4000
                  for wIdx = 0, #ENH_SYNC_WEAPONS - 1 do
                        local wRef = ENH_SYNC_WEAPONS[wIdx + 1]
                        local csv = Engine[@"getdvarstring"]("shield_enh_att_" .. wRef)
                        if csv == "empty" then
                              syncQueue[#syncQueue + 1] = 4100 + wIdx
                        elseif type(csv) == "string" and csv ~= "" then
                              local chunks = { 0, 0, 0, 0, 0, 0, 0, 0 }
                              local seen = {}
                              local anySet = false
                              for att in string.gmatch(csv, "([^,]+)") do
                                    local aIdx = ENH_SYNC_ATT_TO_IDX[att]
                                    if aIdx ~= nil and aIdx >= 0 and aIdx < 72 and not seen[aIdx] then
                                          seen[aIdx] = true
                                          local c = math.floor(aIdx / 9)
                                          local b = aIdx - (c * 9)
                                          chunks[c + 1] = chunks[c + 1] + (2 ^ b)
                                          anySet = true
                                    end
                              end
                              if anySet then
                                    syncQueue[#syncQueue + 1] = 4200 + wIdx
                                    for c = 0, 7 do
                                          local m9 = chunks[c + 1]
                                          if m9 > 0 then
                                                syncQueue[#syncQueue + 1] = 5000 + (c * 512) + m9
                                          end
                                    end
                              end
                        end
                  end
                  syncQueue[#syncQueue + 1] = 4001
            else
                  syncQueue[#syncQueue + 1] = 4002
            end

            syncActive = true
            PumpSyncQueue()
      end

      hud:subscribeToGlobalModel(controller, "PerController", "scriptNotify", function( model )
            if CoD.ModelUtility.IsParamModelEqualToHashString(model, @"notify_boss_ui") then
                  local scriptData = CoD.GetScriptNotifyData(model)
                  if scriptData == nil then
                        return
                  end
                  local op = tonumber(scriptData[1])
                  if op == 101 then
                        QueueAttachmentSync()
                  end
            end
      end)

      local initRunner = LUI.UIElement.new(0, 0, 0, 0, 0, 0, 0, 0)
      initRunner:setAlpha(0.002)
      hud:addElement(initRunner)
      initRunner:registerEventHandler("transition_complete_keyframe", function( element, event )
            if event and event.interrupted then
                  return
            end
            QueueAttachmentSync()
            initRunner:close()
      end)
      initRunner:beginAnimation("enh_att_init_sync", 500)
      initRunner:setAlpha(0.001)
end