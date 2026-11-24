detour zm_audio<scripts\zm_common\zm_audio.gsc>::sndmusicsystem_playstate(state, var_ceca37b = 0) {
    if (state === "game_over" && GetDvarInt(#"shield_enh_Round_Music", 0) && (!GetDvarInt(#"shield_enh_Round_Music_Normal_GameOver", 0) || math::cointoss()))
    {
        game_over = RandomGameOverMusic();
        if (isdefined(game_over))
        {
            zm_audio::musicstate_create("enh_game_over", 5, game_over);
            state = "enh_game_over";
        }
    }

    return zm_audio::sndmusicsystem_playstate(state, var_ceca37b);
}

detour zm_audio<scripts\zm_common\zm_audio.gsc>::function_4138a262() {
    if(!GetDvarInt(#"shield_enh_Round_Music", 0)) 
        return zm_audio::function_4138a262();

    if (!isdefined(level.var_607bd5fb)) {
        level.var_607bd5fb = 0;
    }
    var_bf1569b1 = 0;
    var_3a6fab91 = zm_round_spawning::function_f6cd912d(1);
    if (isdefined(var_3a6fab91)) {
        var_f40360e8 = var_3a6fab91.n_round;
        if (isdefined(var_f40360e8) && level.round_number == var_f40360e8) {
            var_bf1569b1 = 1;
        }
    }
    if (isdefined(level.musicsystem.states[#"round_start_first"]) && level.round_number <= 1) {
        level thread zm_audio::sndmusicsystem_playstate("round_start_first");
        return;
    }
    if (var_bf1569b1) {
        level thread zm_audio::sndmusicsystem_playstate("round_start_special");
        level.var_607bd5fb = 1;
        return;
    }

    if(GetDvarInt(#"shield_enh_Round_Music", 0) && !GetDvarInt(#"shield_enh_Round_Music_Normal", 0) && level.FirstTime) 
    {
        PlayRandomStartMusic();
        return;
    }

    if(GetDvarInt(#"shield_enh_Round_Music", 0) && math::cointoss() && level.FirstTime) 
    {
        PlayRandomStartMusic();
        return;
    }

    level.FirstTime = true;

    level thread zm_audio::sndmusicsystem_playstate("round_start");
}

detour zm_audio<scripts\zm_common\zm_audio.gsc>::function_d0f5602a() {
    if(!GetDvarInt(#"shield_enh_Round_Music", 0)) 
        return zm_audio::function_d0f5602a();
    
    if (level.var_607bd5fb) {
        level thread zm_audio::sndmusicsystem_playstate("round_end_special");
        level.var_607bd5fb = 0;
        return;
    }

    if(GetDvarInt(#"shield_enh_Round_Music", 0) && !GetDvarInt(#"shield_enh_Round_Music_Normal", 0) && level.FirstTime) 
    {
        PlayRandomEndMusic();
        return;
    }

    if(GetDvarInt(#"shield_enh_Round_Music", 0) && math::cointoss() && level.FirstTime) 
    {
        PlayRandomEndMusic();
        return;
    }

    level.FirstTime = true;

    level thread zm_audio::sndmusicsystem_playstate("round_end");    
}

RoundMusicShouldPlay()
{
    if (isDefined(level.PracticeModeActive) && level.PracticeModeActive)
        return false;

    if (level flag::exists(#"boss_fight_started") && level flag::get(#"boss_fight_started"))
        return false;

    if (isDefined(level.musicsystemoverride) && level.musicsystemoverride)
        return false;
    
    if (isDefined(level.music_dont_play) && level.music_dont_play)
        return false;

    return true;
}

RandomGameOverMusic()
{
    states = [];

    if (GetDvarInt(#"shield_enh_Round_Music_Shadows_GameOver", 0))
    {
        array::add(states, "enh_shadows_gameover", true);
    }

    if (GetDvarInt(#"shield_enh_Round_Music_Zet_GameOver", 0))
    {
        array::add(states, "enh_zet_gameover", true);
    }

    if (GetDvarInt(#"shield_enh_Round_Music_OG_GameOver", 0))
    {
        array::add(states, "enh_og_gameover", true);
    }

    if (!states.size)
        return undefined;

    return array::random(states);
}

PlayRandomStartMusic()
{
    states = [];

    if (GetDvarInt(#"shield_enh_Round_Music_Shadows", 0))
    {
        array::add(states, "enh_shadows_start1", true);
        array::add(states, "enh_shadows_start2", true);
        array::add(states, "enh_shadows_start3", true);
        array::add(states, "enh_shadows_start4", true);
        array::add(states, "enh_shadows_start5", true);
        array::add(states, "enh_shadows_start3_long", true);
        array::add(states, "enh_shadows_start4_long", true);
        array::add(states, "enh_shadows_start5_long", true);
    }

    if (GetDvarInt(#"shield_enh_Round_Music_Zet", 0))
    {
        array::add(states, "enh_zet_start1", true);
        array::add(states, "enh_zet_start2", true);
        array::add(states, "enh_zet_start3", true);
        array::add(states, "enh_zet_start4", true);
    }

    if (GetDvarInt(#"shield_enh_Round_Music_OG", 0))
    {
        array::add(states, "enh_og_round_start", true);
    }

    PlayRoundMusicStates("enh_round_start", states);
}

PlayRandomEndMusic()
{
    states = [];

    if (GetDvarInt(#"shield_enh_Round_Music_Shadows", 0))
    {
        array::add(states, "enh_shadows_end1", true);
        array::add(states, "enh_shadows_end2", true);
        array::add(states, "enh_shadows_end3", true);
    }

    if (GetDvarInt(#"shield_enh_Round_Music_Zet", 0))
    {
        array::add(states, "enh_zet_end1", true);
        array::add(states, "enh_zet_end2", true);
        array::add(states, "enh_zet_end3", true);
        array::add(states, "enh_zet_end4", true);
    }

    if (GetDvarInt(#"shield_enh_Round_Music_OG", 0))
    {
        array::add(states, "enh_og_round_end", true);
    }

    PlayRoundMusicStates("enh_round_end", states);
}

PlayRoundMusicStates(name, states)
{
    if (!states.size || !RoundMusicShouldPlay())
        return;

    zm_audio::musicstate_create(name, 3);
    level.musicsystem.states[name].musarray = states;
    level thread zm_audio::sndmusicsystem_playstate(name);
}

RoundMusic()
{
    level.FirstTime = false;

    if(!GetDvarInt(#"shield_enh_Round_Music", 0)) 
    {
        return;
    }

    // for ix
    level waittill(#"hash_4a06aa98c6c7b671");

    level.music_dont_play = true;
}