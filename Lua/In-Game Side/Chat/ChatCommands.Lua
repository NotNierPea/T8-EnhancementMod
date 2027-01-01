--[[
      .\hksc.exe '.\Scripts\ChatCommands.Lua' -o 'c:\Program Files (x86)\Call of Duty Black Ops 4\project-bo4\mods\EnhancementModT8\Lua\ChatCommands.luac'
]]

------------------------

if CoD.isFrontend or CoD.isMultiplayer or CoD.isWarzone then
	return
end

CoD.InitEnhLuaFile()

------------------------

-- /save 1 to 5
local function SaveGameCommand(f34_arg0, slot)
      PlaySoundAlias( "uin_paint_image_flip_toggle" )
      CoD.EnhModPrintInfo("Save Save!")
      
      slot = tonumber(slot or "")
      if slot ~= nil and slot >= 1 and slot <= 5 then
            Engine[@"exec"](Engine[@"getprimarycontroller"](), 'set shield_enh_SaveSlot ' .. math.floor(slot))
      end

      -- save
      Engine[@"exec"](Engine[@"getprimarycontroller"](), 'set shield_enh_SaveGame 1')

      -- notice (util is not loaded so no)
      --CoD.OverlayUtility.CreateOverlay(controller, menu, "EnhSaveSaved")

      -- must return something
      return false, true, false, @"shield/saved"
end

local ThirdPersonActive = 0
local function TryThirdPerson()
      PlaySoundAlias( "uin_paint_image_flip_toggle" )

      if ThirdPersonActive == 0 then
            ThirdPersonActive = 1
      else
            ThirdPersonActive = 0
      end

      -- doesn't work
      --ThirdPersonActive = not ThirdPersonActive

      CoD.EnhModPrintInfo("Third Third! -> " .. Engine[@"getclientnum"]( Engine[@"getprimarycontroller"]()) .. " -> " .. ThirdPersonActive)

      -- set thr
      CoD.BaseUtility.SendCustomMenuResponse(Engine[@"getprimarycontroller"](), "shield_enh_menu", "blah", ThirdPersonActive)

      -- must return something
      return false, true, false, @"shield/thirdperson"
end

local function TrySendRampage()
      PlaySoundAlias( "uin_paint_image_flip_toggle" )
      -- set thr
      CoD.BaseUtility.SendCustomMenuResponse(Engine[@"getprimarycontroller"](), "shield_enh_menu", "blah", 4)

      -- must return something
      return false, true, false, @"shield/rampage_message"
end

local function RegisterAAEChatCommand(strings, fct)
      local removeSet = {}
      for _, s in ipairs(strings) do
            removeSet[string.lower(s)] = true
      end
      for _, entry in ipairs(CoD.ChatClientUtility.ChatCommands) do
            if type(entry.strings) == "table" then
                  for i = #entry.strings, 1, -1 do
                        if removeSet[string.lower(entry.strings[i])] then
                              table.remove(entry.strings, i)
                        end
                  end
            end
      end
      table.insert(CoD.ChatClientUtility.ChatCommands, 1, {
            strings = strings,
            fct = fct
      })
end

-- insert commands..
table.insert(CoD.ChatClientUtility.ChatCommands, {
      strings = {
            "save",
            "savegame"
      },
      fct = SaveGameCommand
})

table.insert(CoD.ChatClientUtility.ChatCommands, {
      strings = {
            "thr",
            "thirdperson"
      },
      fct = TryThirdPerson
})

table.insert(CoD.ChatClientUtility.ChatCommands, {
      strings = {
            "rampage",
            "rmp"
      },
      fct = TrySendRampage
})

local function TryAAECmd(payload)
      return function(f34_arg0, f34_arg1, f34_arg2)
            if f34_arg2 == true then
                  return false, false, false, ""
            end
            PlaySoundAlias( "uin_paint_image_flip_toggle" )
            CoD.BaseUtility.SendCustomMenuResponse(Engine[@"getprimarycontroller"](), "shield_enh_menu", "blah", payload)
            return false, true, false, ""
      end
end

RegisterAAEChatCommand({ "points", "drop" }, TryAAECmd(1200))
RegisterAAEChatCommand({ "trade" }, TryAAECmd(1201))
RegisterAAEChatCommand({ "removeperk", "rp" }, TryAAECmd(1202))
RegisterAAEChatCommand({ "nextround", "nr" }, TryAAECmd(1203))
RegisterAAEChatCommand({ "g", "gamble" }, TryAAECmd(1204))

local function TryAutoEndCmd(f34_arg0, f34_arg1, f34_arg2)
      if f34_arg2 == true then
            return false, false, false, ""
      end
      local r = tonumber(f34_arg1)
      if r == nil then
            return false, f34_arg2 == nil, false, ""
      end
      r = math.floor(r)
      if r < 0 then r = 0 elseif r > 250 then r = 250 end
      PlaySoundAlias( "uin_paint_image_flip_toggle" )
      CoD.BaseUtility.SendCustomMenuResponse(Engine[@"getprimarycontroller"](), "shield_enh_menu", "blah", 1300 + r)
      return false, true, false, ""
end

RegisterAAEChatCommand({ "autoend" }, TryAutoEndCmd)

local function TryRocketPowerCmd(f34_arg0, f34_arg1, f34_arg2)
      if f34_arg2 == true then
            return false, false, false, ""
      end
      local p = tonumber(f34_arg1)
      if p == nil then
            return false, f34_arg2 == nil, false, ""
      end
      p = math.floor(p)
      if p < 100 then p = 100 elseif p > 1500 then p = 1500 end
      PlaySoundAlias( "uin_paint_image_flip_toggle" )
      CoD.BaseUtility.SendCustomMenuResponse(Engine[@"getprimarycontroller"](), "shield_enh_menu", "blah", 1600 + math.floor(p / 10))
      return false, true, false, ""
end

RegisterAAEChatCommand({ "rj" }, TryRocketPowerCmd)

RegisterAAEChatCommand({ "?", "help", "cmds" }, TryAAECmd(1210))
RegisterAAEChatCommand({ "s", "down" }, TryAAECmd(1211))
RegisterAAEChatCommand({ "h", "hud" }, TryAAECmd(1212))
RegisterAAEChatCommand({ "r", "reload" }, TryAAECmd(1213))
RegisterAAEChatCommand({ "ee" }, TryAAECmd(1214))

local function TryTpCmd(f34_arg0, f34_arg1, f34_arg2)
      if f34_arg2 == true then
            return false, false, false, ""
      end
      local idx = tonumber(f34_arg1)
      if idx == nil then
            return false, f34_arg2 == nil, false, ""
      end
      idx = math.floor(idx)
      if idx < 1 then idx = 1 elseif idx > 8 then idx = 8 end
      PlaySoundAlias( "uin_paint_image_flip_toggle" )
      CoD.BaseUtility.SendCustomMenuResponse(Engine[@"getprimarycontroller"](), "shield_enh_menu", "blah", 1220 + idx)
      return false, true, false, ""
end

RegisterAAEChatCommand({ "tp" }, TryTpCmd)

local AAEFovScaleIndex = 1
local AAEFovScales = { 1.0, 1.15, 1.25 }
local function TryFovCmd(f34_arg0, f34_arg1, f34_arg2)
      if f34_arg2 == true then
            return false, false, false, ""
      end
      PlaySoundAlias( "uin_paint_image_flip_toggle" )
      local val = tonumber(f34_arg1)
      if val ~= nil then
            val = math.floor(val)
            if val < 65 then val = 65 elseif val > 120 then val = 120 end
            Engine[@"setdvar"]("cg_fov_default", val)
      else
            AAEFovScaleIndex = (AAEFovScaleIndex % #AAEFovScales) + 1
            Engine[@"setdvar"]("cg_fovscale", AAEFovScales[AAEFovScaleIndex])
      end
      return false, true, false, ""
end

RegisterAAEChatCommand({ "fov" }, TryFovCmd)