ZombieCounterT8() 
{
    level flag::wait_till("all_players_spawned"); // wait for lua
    level flag::wait_till("initial_blackscreen_passed"); // waits for players

    thread UpdateZombieCounter();
}

UpdateZombieCounter() 
{
    level endon(#"end_game", #"game_ended");

    // wait zombie team
    while (!isdefined(level.zombie_team)) waitframe(1);

    old_count = -1;
    old_remaining = -1;
    heartbeat = 0;

    while (true) 
    {
        zombies = GetAITeamArray(level.zombie_team);
        count = 0;

        foreach (zmb in zombies) 
        {
            if (isdefined(zmb.ignore_enemy_count) && zmb.ignore_enemy_count) continue;
            count++;
        }

        cur_remaining = isdefined(level.zombie_total) ? level.zombie_total : 0;

        if (count != old_count || cur_remaining != old_remaining || heartbeat >= 10)
        {
            old_count = count;
            old_remaining = cur_remaining;
            heartbeat = 0;
            LUINotifyEvent(#"enhancement_zombie_counter", 3, 1, count, cur_remaining);
        }
        else
        {
            heartbeat++;
        }

        wait 0.1;
    }
}

ReloadCounterConfig()
{
    level.TextHudColor = GetDvarInt(#"shield_enh_Counter_TextColor", 5);
    level.NumberHudColor = GetDvarInt(#"shield_enh_Counter_NumberColor", 1);
}