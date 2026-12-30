GetPowerUpTimerID(str_powerup)
{
    switch(str_powerup)
    {
        case "insta_kill":
            return 1;
        case "double_points":
            return 2;
        case "fire_sale":
            return 3;
        case "zombie_blood":
            return 4;
        case "bonfire":
        case "bonfire_sale":
            return 5;
        default:
            return 0;
    }
}

PowerUpsTimer()
{
    level endon(#"end_game", #"game_ended");

    level.timers = [];
    level.timers[1] = 0;
    level.timers[2] = 0;
    level.timers[3] = 0;
    level.timers[4] = 0;
    level.timers[5] = 0;

    level flag::wait_till("all_players_spawned");
    level flag::wait_till("initial_blackscreen_passed");

    level thread WatchZombieBloodTimer();

    last_secs = [];
    last_secs[1] = 0;
    last_secs[2] = 0;
    last_secs[3] = 0;
    last_secs[5] = 0;

    while (true)
    {
        team = #"allies";
        if (isdefined(level.players) && level.players.size > 0 && isdefined(level.players[0]) && isdefined(level.players[0].team))
            team = level.players[0].team;

        cur = [];

        // 1: Insta-Kill (team-scoped live BO4 timer)
        ik_on = zombie_utility::function_6403cf83("zombie_powerup_insta_kill_on", team);
        ik_t  = zombie_utility::function_6403cf83("zombie_powerup_insta_kill_time", team);
        cur[1] = (isdefined(ik_on) && ik_on && isdefined(ik_t) && ik_t > 0) ? int(ceil(ik_t)) : 0;

        // 2: Double Points (team-scoped live BO4 timer)
        dp_on = zombie_utility::function_6403cf83("zombie_powerup_double_points_on", team);
        dp_t  = zombie_utility::function_6403cf83("zombie_powerup_double_points_time", team);
        cur[2] = (isdefined(dp_on) && dp_on && isdefined(dp_t) && dp_t > 0) ? int(ceil(dp_t)) : 0;

        // 3: Fire Sale (global live BO4 timer — automatically includes 2x/3x stacking & 150s post-EE!)
        fs_on = zombie_utility::function_d2dfacfd(#"zombie_powerup_fire_sale_on");
        fs_t  = zombie_utility::function_d2dfacfd(#"zombie_powerup_fire_sale_time");
        cur[3] = (isdefined(fs_on) && fs_on && isdefined(fs_t) && fs_t > 0) ? int(ceil(fs_t)) : 0;

        // 5: Bonfire Sale (global live BO4 timer)
        bf_on = zombie_utility::function_d2dfacfd(#"zombie_powerup_bonfire_sale_on");
        bf_t  = zombie_utility::function_d2dfacfd(#"zombie_powerup_bonfire_sale_time");
        cur[5] = (isdefined(bf_on) && bf_on && isdefined(bf_t) && bf_t > 0) ? int(ceil(bf_t)) : 0;

        layout_changed = false;
        ids = array(1, 2, 3, 5);
        foreach (id in ids)
        {
            was_on = (last_secs[id] > 0);
            now_on = (cur[id] > 0);
            if (was_on != now_on)
                layout_changed = true;
        }

        foreach (id in ids)
        {
            level.timers[id] = cur[id];
            if (cur[id] != last_secs[id])
            {
                last_secs[id] = cur[id];
                LUINotifyEvent(#"shield_enh_powerup_timer", 2, id, cur[id]);
            }
        }

        // When any power-up icon appears or disappears, re-send all active timers once after HUD shifts icons
        if (layout_changed)
        {
            wait 0.05;
            foreach (id in ids)
            {
                if (level.timers[id] > 0)
                    LUINotifyEvent(#"shield_enh_powerup_timer", 2, id, level.timers[id]);
            }
            if (isdefined(level.timers[4]) && level.timers[4] > 0)
                LUINotifyEvent(#"shield_enh_powerup_timer", 2, 4, level.timers[4]);
        }

        wait 0.25;
    }
}

WatchZombieBloodTimer()
{
    level endon(#"end_game", #"game_ended");

    while (true)
    {
        level waittill(#"player_zombie_blood");
        level thread RunZombieBloodTimer();
    }
}

RunZombieBloodTimer()
{
    level notify(#"enh_zb_timer_restart");
    level endon(#"enh_zb_timer_restart", #"end_game", #"game_ended");

    add_time = 30;
    if (bgb::is_team_enabled(#"zm_bgb_temporal_gift"))
        add_time += 30;

    level.timers[4] = add_time;
    wait 0.05;

    for (i = add_time; i > 0; i--)
    {
        level.timers[4] = i;
        LUINotifyEvent(#"shield_enh_powerup_timer", 2, 4, i);
        wait 1;
    }

    level.timers[4] = 0;
    LUINotifyEvent(#"shield_enh_powerup_timer", 2, 4, 0);
}