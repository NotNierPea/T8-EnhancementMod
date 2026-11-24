--[[
      .\hksc.exe '.\Scripts\MusicSoundPlayer.Lua' -o 'c:\Program Files (x86)\Call of Duty Black Ops 4\project-bo4\mods\EnhancementModT8\Lua\MusicSoundPlayer.luac'
]]

------------------------

if CoD.isFrontend or CoD.isMultiplayer or CoD.isWarzone then
	return
end

CoD.InitEnhLuaFile()

------------------------

local SoundsData = {
      -- classic mode
      [5] = "enh_snd_whos_who_sfx",
      [70] = "enh_mus_perks_speed_sting",
      [71] = "enh_mus_perks_jugg_sting",
      [72] = "enh_mus_perks_vulture_sting",
      [73] = "enh_mus_perks_whos_who_sting",
      [74] = "enh_mus_perks_double_sting",
      [75] = "enh_mus_perks_elemental_sting",

      -- cranked
      [6] = "enh_snd_welcome_to_cranked",
      [7] = "enh_snd_cranked_instakill",
      [8] = "enh_snd_double_points",
      [9] = "enh_snd_firesale",
      [10] = "enh_snd_full_ammo",
      [11] = "enh_snd_nuke",
      [12] = "enh_snd_carpenter",
      [13] = "enh_snd_bonus",
      [14] = "enh_snd_free_perk",
      [15] = "enh_snd_full_power",
      [16] = "enh_snd_yap1",
      [17] = "enh_snd_yap2",
      [18] = "enh_snd_yap3",
      [19] = "enh_snd_yap4",
      [20] = "enh_snd_yap5",
      [21] = "enh_snd_yap6",
      [22] = "enh_snd_yap_pizza1",
      [23] = "enh_snd_yap_pizza2",
      [24] = "enh_snd_yap_pizza3",
      [25] = "enh_snd_yap_pizza4",
      [26] = "enh_snd_yap_pizza5",
      [27] = "enh_snd_yap_pizza6",
      [28] = "enh_snd_yap_pizza7",
      [29] = "enh_snd_yap_pizza8",

      -- bo6 vos
      [80] = "enh_snd_bo6_instakill",
      [81] = "enh_snd_bo6_double_points",
      [82] = "enh_snd_bo6_firesale",
      [83] = "enh_snd_bo6_full_ammo",
      [84] = "enh_snd_bo6_nuke",
      [85] = "enh_snd_bo6_carpenter",
      [86] = "enh_snd_bo6_bonus",
      [87] = "enh_snd_bo6_free_perk",
      [88] = "enh_snd_bo6_full_power"
}

local PlayingMusic = {}
local PlayingSfx = {}
local LastSeq = nil

local function StopPlaying( list )
      for alias, _ in pairs( list ) do
            Engine[@"stopsound"]( alias )
      end
      return {}
end

------------------------

CoD.SetupMusicSoundPlayer = function(hud, controller)
      hud:subscribeToGlobalModel(controller, "PerController", "scriptNotify", function ( model )
            if CoD.ModelUtility.IsParamModelEqualToHashString( model, @"enh_music_manager" ) then
                  local scriptData = CoD.GetScriptNotifyData(model)

                  -- stop sound/music
                  if scriptData[1] == 99 then
                        PlayingMusic = StopPlaying( PlayingMusic )
                        return
                  end

                  if scriptData[1] == 100 then
                        PlayingSfx = StopPlaying( PlayingSfx )
                        return
                  end

                  if scriptData[1] == 101 then
                        return
                  end

                  local alias = SoundsData[scriptData[1]]
                  if alias == nil then
                        return
                  end

                  local IsMusic = scriptData[2] == nil or scriptData[2] == 1
                  local IsBasedOnDistance = scriptData[5] ~= nil and scriptData[5] == 1

                  if IsBasedOnDistance == true and scriptData[7] ~= nil then
                        if PlayingSfx[alias] == scriptData[7] then
                              return
                        end
                        PlayingSfx[alias] = scriptData[7]
                  else
                        if scriptData[7] ~= nil then
                              if scriptData[7] == LastSeq then
                                    return
                              end
                              LastSeq = scriptData[7]
                        end

                        if IsMusic == true then
                              PlayingMusic[alias] = true
                              Engine[@"stopsound"]( alias )
                        else
                              PlayingSfx[alias] = true
                        end
                  end

                  Engine[@"playsound"]( alias )
            end
      end)
end