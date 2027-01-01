// ============================================================
// AAE Modes & Rounds Features (Phase B)
// Ported from BO3 All-around Enhancement v4.2.0
// ============================================================

AAE_Modes_Init()
{
    if (GetDvarInt(#"shield_enh_aae_GunGame", 0))
    {
        zm_player::register_player_damage_callback(&AAE_GunGamePlayerDamage);
        callback::on_ai_killed(&AAE_GunGameOnAIKilled);
    }

    if (GetDvarInt(#"shield_enh_aae_ImmortalSnail", 0))
    {
        zm::register_actor_damage_callback(&AAE_SnailDamageCallback);
    }

    zm_player::register_player_damage_callback(&AAE_GriefRocketDamageCallback);
}

AAE_Modes_Setup()
{
    level endon(#"end_game", #"game_ended");

    level flag::wait_till("all_players_spawned");
    level flag::wait_till("initial_blackscreen_passed");

    level.aae_autoend_round = GetDvarInt(#"shield_enh_aae_EndChallenge", 0);
    level.aae_rj_power = 650;

    if (GetDvarInt(#"shield_enh_aae_Roamer", 0))
    {
        level thread AAE_RoamerLoop();
    }

    if (GetDvarInt(#"shield_enh_aae_WeaponRoulette", 0))
    {
        level thread AAE_WeaponRouletteLoop();
    }

    if (GetDvarInt(#"shield_enh_aae_GunGame", 0))
    {
        level thread AAE_GunGameSetup();
    }

    if (GetDvarInt(#"shield_enh_aae_ImmortalSnail", 0))
    {
        level thread AAE_ImmortalSnailLoop();
    }

    if (level.aae_autoend_round > 0)
    {
        level thread AAE_EndChallengeLoop();
    }

    if (GetDvarInt(#"shield_enh_aae_ZombiePace", 0) > 0)
    {
        level thread AAE_ZombiePaceLoop();
    }
}

// ============================================================
// Helper: Build valid weapon pool from level.zombie_weapons
// ============================================================
AAE_GetValidWeaponPool()
{
    pool = [];
    if (!isdefined(level.zombie_weapons))
    {
        return pool;
    }

    keys = GetArrayKeys(level.zombie_weapons);
    foreach (w in keys)
    {
        if (!isdefined(w))
        {
            continue;
        }
        if (zm_loadout::is_lethal_grenade(w) || zm_loadout::is_hero_weapon(w) || zm_equipment::is_equipment(w))
        {
            continue;
        }
        if (zm_weapons::is_weapon_upgraded(w))
        {
            continue;
        }
        pool[pool.size] = w;
    }
    return pool;
}

AAE_GetRandomPoolWeapon(excludeWeapon)
{
    pool = AAE_GetValidWeaponPool();
    if (pool.size <= 0)
    {
        return undefined;
    }

    for (i = 0; i < 8; i++)
    {
        candidate = pool[RandomInt(pool.size)];
        if (!isdefined(excludeWeapon) || candidate != excludeWeapon)
        {
            return candidate;
        }
    }
    return pool[RandomInt(pool.size)];
}

// ============================================================
// 1. Roamer Mode
// ============================================================
AAE_RoamerLoop()
{
    level endon(#"end_game", #"game_ended");

    iprintlnbold("^3Roamer Mode Active: Zombie spawning paused. Use ^2/nr^3 or ^2/nextround^3 to advance.");

    for (;;)
    {
        level flag::clear("spawn_zombies");
        level waittill(#"aae_next_round");
        level waittill(#"start_of_round");
        wait(0.25);
    }
}

// ============================================================
// 2. Weapon Roulette
// ============================================================
AAE_WeaponRouletteLoop()
{
    level endon(#"end_game", #"game_ended");

    for (;;)
    {
        level waittill(#"start_of_round");
        wait(0.5);

        foreach (player in getplayers())
        {
            if (!isdefined(player) || !isalive(player) || player laststand::player_is_in_laststand())
            {
                continue;
            }

            curr = player getcurrentweapon();
            newWep = AAE_GetRandomPoolWeapon(curr);
            if (!isdefined(newWep))
            {
                continue;
            }

            if (isdefined(curr) && !zm_loadout::is_hero_weapon(curr) && !zm_loadout::is_lethal_grenade(curr))
            {
                player takeweapon(curr);
            }
            else
            {
                primaries = player getweaponslistprimaries();
                if (primaries.size > 0)
                {
                    player takeweapon(primaries[0]);
                }
            }

            player giveweapon(newWep);
            player givemaxammo(newWep);
            player switchtoweapon(newWep);
            player iprintlnbold("^3Weapon Roulette: ^2New weapon assigned!");
        }
    }
}

// ============================================================
// 3. Gun Game
// ============================================================
AAE_GunGameSetup()
{
    level endon(#"end_game", #"game_ended");

    pool = AAE_GetValidWeaponPool();
    if (pool.size <= 0)
    {
        return;
    }

    // Build 15-tier ladder
    ladder = [];
    for (i = 0; i < 15; i++)
    {
        w = pool[RandomInt(pool.size)];
        if (i == 14)
        {
            upg = zm_weapons::get_upgrade_weapon(w);
            if (isdefined(upg))
            {
                w = upg;
            }
        }
        ladder[ladder.size] = w;
    }
    level.aae_gg_ladder = ladder;

    foreach (player in getplayers())
    {
        if (isdefined(player))
        {
            player.aae_gg_tier = 0;
            player thread AAE_GunGameGiveTierWeapon(0);
        }
    }

    iprintlnbold("^2Gun Game Started! ^7Reach Tier 15 to win. Taking damage demotes you!");
}

AAE_GunGameGiveTierWeapon(tier)
{
    self endon(#"disconnect", #"end_game");

    if (!isdefined(level.aae_gg_ladder) || tier < 0 || tier >= level.aae_gg_ladder.size)
    {
        return;
    }

    primaries = self getweaponslistprimaries();
    foreach (p in primaries)
    {
        if (isdefined(p))
        {
            self takeweapon(p);
        }
    }

    w = level.aae_gg_ladder[tier];
    self giveweapon(w);
    self givemaxammo(w);
    self switchtoweapon(w);
    self iprintlnbold("^3Gun Game Tier ^2" + (tier + 1) + " / " + level.aae_gg_ladder.size);
}

AAE_GunGameOnAIKilled(params)
{
    if (!GetDvarInt(#"shield_enh_aae_GunGame", 0) || !isdefined(level.aae_gg_ladder))
    {
        return;
    }

    if (!isdefined(params) || !isdefined(params.eattacker) || !isplayer(params.eattacker))
    {
        return;
    }

    player = params.eattacker;
    if (!isdefined(player.aae_gg_tier))
    {
        player.aae_gg_tier = 0;
    }

    player.aae_gg_tier++;
    if (player.aae_gg_tier >= level.aae_gg_ladder.size)
    {
        iprintlnbold("^2" + player.name + " ^7won Gun Game!");
        wait(3.0);
        level notify(#"end_game");
        return;
    }

    player thread AAE_GunGameGiveTierWeapon(player.aae_gg_tier);
}

AAE_GunGamePlayerDamage(eInflictor, eAttacker, iDamage, iDFlags, sMeansOfDeath, weapon, vPoint, vDir, sHitLoc, psOffsetTime)
{
    if (!GetDvarInt(#"shield_enh_aae_GunGame", 0) || !isdefined(level.aae_gg_ladder))
    {
        return -1;
    }

    if (iDamage > 0 && isdefined(eAttacker) && eAttacker != self)
    {
        now = gettime();
        if (!isdefined(self.aae_gg_demote_cd) || now - self.aae_gg_demote_cd > 1500)
        {
            self.aae_gg_demote_cd = now;
            if (isdefined(self.aae_gg_tier) && self.aae_gg_tier > 0)
            {
                self.aae_gg_tier--;
                self thread AAE_GunGameGiveTierWeapon(self.aae_gg_tier);
                self iprintln("^1Demoted to Tier " + (self.aae_gg_tier + 1) + "!");
            }
        }
    }
    return -1;
}

// ============================================================
// 4. Immortal Snail
// ============================================================
AAE_ImmortalSnailLoop()
{
    level endon(#"end_game", #"game_ended");

    wait(2.0);
    iprintlnbold("^1The Immortal Snail has spawned! Don't let it touch you!");

    for (;;)
    {
        if (!isdefined(level.zombie_spawners) || level.zombie_spawners.size <= 0)
        {
            wait(1.0);
            continue;
        }

        snail = zombie_utility::spawn_zombie(level.zombie_spawners[0]);
        if (!isdefined(snail))
        {
            wait(1.0);
            continue;
        }

        snail.aae_is_snail = true;
        snail.ignore_nuke = true;
        snail.no_powerups = true;
        snail.ignore_round_robbin_death = true;
        snail zombie_utility::set_zombie_run_cycle_override_value("walk");

        while (isdefined(snail) && isalive(snail))
        {
            foreach (player in getplayers())
            {
                if (!isdefined(player) || !isalive(player) || player laststand::player_is_in_laststand())
                {
                    continue;
                }

                if (distancesquared(player.origin, snail.origin) <= 1764) // 42^2
                {
                    player dodamage(player.health + 100, snail.origin, snail);
                    player iprintlnbold("^1The Immortal Snail caught you!");
                }
            }
            wait(0.15);
        }

        wait(3.0);
    }
}

AAE_SnailDamageCallback(inflictor, attacker, damage, flags, meansofdeath, weapon, vpoint, vdir, shitloc, psoffsettime, boneindex, surfacetype)
{
    if (isdefined(self.aae_is_snail) && self.aae_is_snail)
    {
        return 0;
    }
    return int(damage);
}

// ============================================================
// 5. Gambler Mode (/g or /gamble)
// ============================================================
AAE_CmdGambler()
{
    self endon(#"disconnect", #"end_game");

    if (!self EnhPlayerWantsGambler())
    {
        self iprintln("^1Gambler Mode is disabled in Mod Settings.");
        return;
    }

    eeRewards = self EnhPlayerWantsEERewards();
    eeCount = eeRewards ? AAE_GetPlayerEECount(self) : 0;
    cdMs = (eeCount >= 5) ? 10000 : 15000;
    cost = (eeCount >= 15) ? 10 : 1000;

    now = gettime();
    if (isdefined(self.aae_gamble_cd) && now - self.aae_gamble_cd < cdMs)
    {
        rem = int((cdMs - (now - self.aae_gamble_cd)) / 1000) + 1;
        self iprintln("^3Gambler on cooldown: ^1" + rem + "s");
        return;
    }

    if (!isdefined(self.score) || self.score < cost)
    {
        self iprintln("^1You need " + cost + " Points to gamble!");
        return;
    }

    self.aae_gamble_cd = now;
    self zm_score::minus_to_player_score(cost);

    roll = RandomInt(6);
    if (roll == 0)
    {
        self zm_score::add_to_player_score(2500);
        self iprintlnbold("^2Gambler Jackpot! ^3+2500 Points");
    }
    else if (roll == 1)
    {
        level thread zm_powerups::specific_powerup_drop("double_points", self.origin);
        self iprintlnbold("^2Gambler Roll: ^3Double Points!");
    }
    else if (roll == 2)
    {
        level thread zm_powerups::specific_powerup_drop("full_ammo", self.origin);
        self iprintlnbold("^2Gambler Roll: ^3Max Ammo!");
    }
    else if (roll == 3)
    {
        curr = self getcurrentweapon();
        upg = zm_weapons::get_upgrade_weapon(curr);
        if (isdefined(upg) && upg != curr)
        {
            self takeweapon(curr);
            self giveweapon(upg);
            self givemaxammo(upg);
            self switchtoweapon(upg);
            self iprintlnbold("^2Gambler Roll: ^3Free Pack-a-Punch!");
        }
        else
        {
            self zm_score::add_to_player_score(1500);
            self iprintlnbold("^2Gambler Roll: ^3+1500 Points!");
        }
    }
    else if (roll == 4)
    {
        if (eeCount >= 25)
        {
            self zm_score::add_to_player_score(500);
            self iprintlnbold("^2Gambler (EE 25+ Immunity): ^3+500 Points!");
        }
        else
        {
            loss = (self.score >= 500) ? 500 : self.score;
            if (loss > 0)
            {
                self zm_score::minus_to_player_score(loss);
            }
            self iprintlnbold("^1Gambler Bust! ^7Lost " + loss + " Points");
        }
    }
    else
    {
        players = getplayers();
        target = players[RandomInt(players.size)];
        if (isdefined(target) && isalive(target) && target != self)
        {
            self setorigin(target.origin + (0, 0, 8));
            self iprintlnbold("^3Gambler Roll: ^7Teleported to " + target.name + "!");
        }
        else
        {
            self zm_score::add_to_player_score(1000);
            self iprintlnbold("^3Gambler Roll: ^7Refunded 1000 Points!");
        }
    }
}

// ============================================================
// 6. Finish Round Command (/nextround or /nr)
// ============================================================
AAE_CmdNextRound()
{
    if (!GetDvarInt(#"shield_enh_aae_FinishRound", 0) && !GetDvarInt(#"shield_enh_aae_Roamer", 0))
    {
        self iprintln("^1Finish Round command is disabled in Mod Settings.");
        return;
    }

    level flag::set("spawn_zombies");
    level.zombie_total = 0;

    zombies = zombie_utility::get_zombie_array();
    foreach (z in zombies)
    {
        if (isdefined(z) && isalive(z) && !(isdefined(z.aae_is_snail) && z.aae_is_snail))
        {
            z dodamage(z.health + 666, z.origin);
        }
    }

    level notify(#"aae_next_round");
    iprintlnbold("^3Round Skipped by ^2" + self.name);
}

// ============================================================
// 7. Auto-End Challenge & /autoend <round>
// ============================================================
AAE_EndChallengeLoop()
{
    level endon(#"end_game", #"game_ended");

    if (isdefined(level.aae_end_challenge_running) && level.aae_end_challenge_running)
    {
        return;
    }
    level.aae_end_challenge_running = true;

    for (;;)
    {
        level waittill(#"start_of_round");
        if (isdefined(level.aae_autoend_round) && level.aae_autoend_round > 0)
        {
            if (zm_round_logic::get_round_number() >= level.aae_autoend_round)
            {
                iprintlnbold("^2Auto-End Challenge Complete! ^7Reached Round " + level.aae_autoend_round);
                wait(3.0);
                level notify(#"end_game");
                return;
            }
        }
    }
}

AAE_CmdAutoEnd(roundNum)
{
    if (!self IsHost())
    {
        self iprintln("^1Only the host can change Auto-End round.");
        return;
    }
    level.aae_autoend_round = roundNum;
    if (roundNum <= 0)
    {
        iprintlnbold("^3Auto-End Challenge ^1Disabled");
    }
    else
    {
        iprintlnbold("^3Auto-End Challenge set to ^2Round " + roundNum);
        level thread AAE_EndChallengeLoop();
    }
}

// ============================================================
// 8. Grief Rocket Jump & /rj <power>
// ============================================================
AAE_CmdRocketPower(power)
{
    self.aae_rj_power = power;
    self iprintlnbold("^3Rocket Jump Power set to ^2" + power);
}

AAE_GriefRocketDamageCallback(eInflictor, eAttacker, iDamage, iDFlags, sMeansOfDeath, weapon, vPoint, vDir, sHitLoc, psOffsetTime)
{
    if (!self EnhPlayerWantsGriefRocket())
    {
        return -1;
    }

    if (!isdefined(sMeansOfDeath))
    {
        return -1;
    }

    isSplash = (sMeansOfDeath == "MOD_EXPLOSIVE" || sMeansOfDeath == "MOD_GRENADE" || sMeansOfDeath == "MOD_GRENADE_SPLASH" || sMeansOfDeath == "MOD_PROJECTILE" || sMeansOfDeath == "MOD_PROJECTILE_SPLASH");
    if (!isSplash)
    {
        return -1;
    }

    if (isdefined(eAttacker) && eAttacker != self)
    {
        return -1;
    }

    power = isdefined(self.aae_rj_power) ? self.aae_rj_power : 650;
    dir = (0, 0, 0);
    if (isdefined(vPoint))
    {
        delta = self.origin - vPoint;
        flat = (delta[0], delta[1], 0);
        if (length(flat) > 1)
        {
            dir = vectornormalize(flat) * (power * 0.65);
        }
    }

    vel = self getvelocity();
    self setvelocity((vel[0] + dir[0], vel[1] + dir[1], power));
    earthquake(0.35, 0.5, self.origin, 64);
    return 0;
}

// ============================================================
// 9. Zombie Pace
// ============================================================
AAE_ZombiePaceLoop()
{
    level endon(#"end_game", #"game_ended");

    mode = GetDvarInt(#"shield_enh_aae_ZombiePace", 0);
    if (mode == 3 || mode == 4)
    {
        zombie_utility::set_zombie_var(#"zombie_between_round_time", 2);
        zombie_utility::set_zombie_var(#"zombie_spawn_delay", 0.1);
    }

    if (mode != 1 && mode != 2 && mode != 4)
    {
        return;
    }

    speed = (mode == 1) ? "sprint" : "super_sprint";
    for (;;)
    {
        zombies = zombie_utility::get_zombie_array();
        foreach (z in zombies)
        {
            if (isdefined(z) && isalive(z) && !isdefined(z.aae_pace_set) && !(isdefined(z.aae_is_snail) && z.aae_is_snail))
            {
                z.aae_pace_set = true;
                z zombie_utility::set_zombie_run_cycle_override_value(speed);
            }
        }
        wait(0.5);
    }
}
