// tag der toten directed mode

TAG_Step()
{
    return AE_Step(#"main_quest");
}

// sos spot hit
TAG_WatchSOS()
{
    self endon(#"death");
    self.dotn_watch = 1;
    while (true)
    {
        s_params = self waittill(#"damage");
        if ([[ @zm_orange_util<scripts\zm\zm_orange_util.gsc>::function_fe8ee9f0 ]](s_params.weapon, 0))
        {
            self.dotn_hit = 1;
            return;
        }
    }
}

// challenge targets
TAG_ChallengeTargets(s_station)
{
    s_ch = s_station.var_d6578e1f;
    if (!isdefined(s_ch) || !isdefined(s_ch.n_index))
        return undefined;

    // finished
    if (isdefined(s_ch.n_goal) && s_ch.n_current_progress >= s_ch.n_goal)
        return undefined;

    a_targets = [];
    switch (s_ch.n_index)
    {
        case 3:
            // sos
            e_host = getplayers()[0];
            a_groups = [];
            a_counts = [];
            foreach (a_group in array(s_ch.var_1d3eddd0, s_ch.var_4b11b975, s_ch.var_f99e168f))
            {
                a_left = [];
                if (isdefined(a_group))
                {
                    foreach (e_spot in a_group)
                    {
                        if (!isdefined(e_spot) || isdefined(e_spot.var_518da2ac) || (isdefined(e_spot.dotn_hit) && e_spot.dotn_hit))
                            continue;
                        if (!isdefined(e_spot.dotn_watch))
                            e_spot thread TAG_WatchSOS();
                        a_left[a_left.size] = e_spot;
                    }
                }
                a_counts[a_counts.size] = a_left.size;
                if (a_left.size)
                    a_groups[a_groups.size] = (isdefined(e_host) ? arraysortclosest(a_left, e_host.origin) : a_left);
            }

            str_counts = a_counts[0] + "/" + a_counts[1] + "/" + a_counts[2];
            if (level.tag_sos_logged !== str_counts)
            {
                level.tag_sos_logged = str_counts;
                ShieldLog("[directed] Tag SOS dots left " + str_counts);
            }

            n_best = 0;
            if (isdefined(e_host))
            {
                for (i = 1; i < a_groups.size; i++)
                {
                    if (distancesquared(a_groups[i][0].origin, e_host.origin) < distancesquared(a_groups[n_best][0].origin, e_host.origin))
                        n_best = i;
                }
            }
            for (i = 0; i < a_groups.size; i++)
            {
                if (i == n_best)
                    a_targets = arraycombine(a_targets, a_groups[i], 0, 0);
                else
                    a_targets[a_targets.size] = a_groups[i][0];
            }
            DOTN_Obj(26, s_ch.n_current_progress, 3);
            return a_targets;

        case 6:
            // soup
            n_have = isdefined(s_ch.var_e9a74caf) ? s_ch.var_e9a74caf : 0;
            if (n_have < 3)
            {
                if (isdefined(s_ch.a_s_ingredients))
                {
                    foreach (s_food in s_ch.a_s_ingredients)
                    {
                        if (isdefined(s_food.e_ingredient))
                            a_targets[a_targets.size] = s_food.e_ingredient;
                    }
                }
                DOTN_Obj(27, n_have, 3);
            }
            else if (s_ch.n_current_progress < 2)
            {
                DOTN_Obj(28);
                a_targets[0] = s_ch.var_db24b7da;
            }
            else
            {
                DOTN_Obj(29);
                a_targets[0] = s_ch.var_735249ac;
            }
            return a_targets;

        case 9:
            // bells
            if (!(isdefined(s_station.var_5ac3d786) && s_station.var_5ac3d786) || !isdefined(s_ch.a_n_sequence))
            {
                DOTN_Obj(30);
                return a_targets;
            }
            n_note = s_ch.n_current_progress;
            if (n_note < s_ch.a_n_sequence.size && isdefined(s_ch.var_2abe7ecb))
            {
                foreach (e_bell in s_ch.var_2abe7ecb)
                {
                    if (isdefined(e_bell) && e_bell.script_int === s_ch.a_n_sequence[n_note])
                        a_targets[0] = e_bell;
                }
            }
            DOTN_Obj(31, n_note, 5);
            return a_targets;

        case 12:
            // bottles
            e_carrier = undefined;
            foreach (player in getplayers())
            {
                if (isdefined(player.var_77d7715a) && player.var_77d7715a)
                    e_carrier = player;
            }
            if (isdefined(e_carrier) && isdefined(s_ch.var_c0620ae0))
            {
                // closest drop off
                DOTN_Obj(33, s_ch.n_current_progress, s_ch.n_goal);
                a_targets[0] = arraygetclosest(e_carrier.origin, s_ch.var_c0620ae0);
            }
            else
            {
                DOTN_Obj(32, s_ch.n_current_progress, s_ch.n_goal);
                a_targets[0] = s_ch.var_cfff7c87;
            }
            return a_targets;

        case 15:
            // whack a mole
            if (!(isdefined(s_ch.var_49201a73) && s_ch.var_49201a73))
            {
                DOTN_Obj(34, s_ch.n_current_progress, 3);
                a_targets[0] = s_ch.var_1ef4f1fa;
            }
            else
            {
                if (isdefined(s_ch.var_975e7731))
                {
                    foreach (e_target in s_ch.var_975e7731)
                    {
                        if (isdefined(e_target) && isdefined(e_target.b_is_up) && e_target.b_is_up)
                            a_targets[a_targets.size] = e_target;
                    }
                }
                DOTN_Obj(35, s_ch.n_current_progress, 3);
            }
            return a_targets;

        case 10:
            // headshots drop brains to pick up
            foreach (e_brain in getentarray("brain_item_drop", "targetname"))
                a_targets[a_targets.size] = e_brain;
            DOTN_Obj(36, s_ch.n_current_progress, s_ch.n_goal);
            return a_targets;
    }

    return undefined;
}

TAG_StageTotems()
{
    while (TAG_Step() < 0)
    {
        if (isdefined(level.var_97a44fdd))
        {
            a_ch = TAG_ChallengeTargets(level.var_97a44fdd);
            if (isdefined(a_ch))
            {
                DOTN_SyncMarks(a_ch);
                wait 0.5;
                continue;
            }
        }

        a_targets = [];
        if (isdefined(level.a_s_challenge_stations))
        {
            foreach (s_station in level.a_s_challenge_stations)
            {
                if (isdefined(level.var_97a44fdd) && level.var_97a44fdd != s_station)
                    continue;
                if (!(isdefined(s_station.var_6fb9ebb6) && s_station.var_6fb9ebb6) && isdefined(s_station.e_totem))
                    a_targets[a_targets.size] = s_station.e_totem;
            }
        }

        n_done = isdefined(level.var_a43a746d) ? level.var_a43a746d : 0;
        DOTN_Obj(1, n_done, 2);
        DOTN_SyncMarks(a_targets);
        wait 0.5;
    }
}

// docks power first
TAG_StageFirstPower()
{
    e_docks = arraygetclosest((1368, 3485, 27), getentarray("use_elec_switch", "targetname"));
    while (!isdefined(level.var_98138d6b) || level.var_98138d6b < 1)
    {
        DOTN_Obj(25);
        DOTN_SyncMarks(array(DOTN_PosOf(e_docks)));
        wait 0.5;
    }
}

TAG_StagePAP()
{
    while (AE_Step(#"pap_rock") >= 0 && AE_Step(#"pap_rock") < 99)
    {
        a_targets = [];
        if (AE_Step(#"pap_rock") == 0)
        {
            DOTN_Obj(2);
            if (isdefined(level.t_pap_rock_damage) && isdefined(level.t_pap_rock_damage.var_5d8f658e))
                a_targets[0] = level.t_pap_rock_damage.var_5d8f658e;
        }
        else
        {
            DOTN_Obj(3);
            a_targets[0] = struct::get("s_pap_rock_dropoff");
        }

        DOTN_SyncMarks(a_targets);
        wait 0.5;
    }
}

// dial turns
TAG_DialHint(s_dial)
{
    n_up = (s_dial.var_7bb4ff56 - s_dial.n_value + 10) % 10;
    n_down = (10 - n_up) % 10;
    if (n_up == 0)
        return 70200;
    if (n_up <= n_down)
        return 70000 + n_up;

    return 70100 + n_down;
}

TAG_StageDials()
{
    while (TAG_Step() == 0)
    {
        a_targets = [];
        if (!DOTN_Flag(#"dials_aquired"))
        {
            DOTN_Obj(4);
            if (isdefined(level.var_f45a0bfd))
                a_targets[0] = level.var_f45a0bfd;
        }
        else
        {
            DOTN_Obj(5);
            if (isdefined(level.var_4cf6900e))
            {
                foreach (s_dial in level.var_4cf6900e)
                {
                    if (!isdefined(s_dial))
                        continue;
                    s_dial.dotn_hint = (isdefined(s_dial.var_e5f66b29) && s_dial.var_e5f66b29) ? TAG_DialHint(s_dial) : undefined;
                    a_targets[a_targets.size] = s_dial;
                }
            }
        }

        DOTN_SyncMarks(a_targets);
        wait 0.25;
    }
}

TAG_StageVessel()
{
    while (TAG_Step() == 1)
    {
        a_targets = [];
        // offerings
        n_left = 0;
        e_next = undefined;
        if (isdefined(level.var_54d62431))
        {
            foreach (e_hint in level.var_54d62431)
            {
                if (!isdefined(e_hint))
                    continue;
                n_left++;
                if (!isdefined(e_next))
                    e_next = e_hint;
            }
        }

        if (n_left > 0)
        {
            if (DOTN_Flag(#"blood_hints"))
            {
                DOTN_Obj(6, 3 - n_left, 3);
                a_targets[0] = e_next;
            }
            else
            {
                DOTN_Obj(37, 3 - n_left, 3);
            }
        }
        else if (isdefined(level.var_d6513b72))
        {
            a_targets = TAG_SealTargets(level.var_d6513b72);
        }

        DOTN_SyncMarks(a_targets);
        wait 0.5;
    }
}

// dynamite workbench
TAG_DynamiteTables()
{
    a_all = arraycombine(DOTN_Tables(#"hash_2ca3c1e10bdf8cdb"), DOTN_Tables(#"hash_1255a9a8cf55727d"), 0, 0);
    a_out = [];
    foreach (s_table in a_all)
    {
        s_foundry = s_table.craftfoundry;
        if (!isdefined(s_foundry))
            continue;
        a_bps = isdefined(s_foundry.blueprints) ? s_foundry.blueprints : array(s_foundry);
        foreach (s_bp in a_bps)
        {
            if (isdefined(s_bp) && s_bp.name === #"zblueprint_orange_dynamite_bomb")
            {
                a_out[a_out.size] = s_table;
                break;
            }
        }
    }

    if (level.tag_dyn_tables_logged !== a_out.size)
    {
        level.tag_dyn_tables_logged = a_out.size;
        ShieldLog("[directed] Tag dynamite tables " + a_out.size + " of " + a_all.size);
    }
    return a_out.size ? a_out : a_all;
}

// cover broken
TAG_WatchCover(e_cover)
{
    level endon(#"end_game", #"vessel_found");
    t_cover = getent(e_cover.target, "targetname");
    if (!isdefined(t_cover))
        return;
    while (true)
    {
        s_result = t_cover waittill(#"damage");
        if (isplayer(s_result.attacker) && s_result.mod == "MOD_MELEE")
        {
            level.tag_cover_done = 1;
            return;
        }
    }
}

// seal of duality
TAG_SealTargets(s_safe)
{
    a_targets = [];
    if (!isdefined(level.tag_cover_watch) && isdefined(s_safe.e_cover))
    {
        level.tag_cover_watch = 1;
        level thread TAG_WatchCover(s_safe.e_cover);
    }

    // holding the bomb
    if (level.var_518d6e34 === 1)
        level.tag_bomb_held = 1;
    else if (isdefined(level.tag_bomb_held) && level.tag_bomb_held)
    {
        level.tag_bomb_held = 0;
        level.tag_bomb_placed = 1;
    }

    if (isdefined(s_safe.e_cover) && s_safe.e_cover.var_f0d6ee1f === 1)
        level.tag_cover_done = 1;

    b_cover = (isdefined(level.tag_cover_done) && level.tag_cover_done) || !isdefined(s_safe.e_cover);
    if (isdefined(level.tag_bomb_placed) && level.tag_bomb_placed)
    {
        DOTN_Obj(41);
        a_targets[0] = s_safe;
    }
    else if (level.var_518d6e34 === 1)
    {
        if (!b_cover)
        {
            DOTN_Obj(7);
            a_targets[0] = s_safe.e_cover;
        }
        else
        {
            DOTN_Obj(40);
            a_targets[0] = s_safe;
        }
    }
    else if (isdefined(level.var_1f17f9bb) && level.var_1f17f9bb.size > 0)
    {
        // dynamite parts
        foreach (ai in getaiteamarray(level.zombie_team))
        {
            if (isalive(ai) && ai.var_f3908ae9 === 1)
                a_targets[a_targets.size] = ai;
        }
        a_drops = getentarray("dynamite_item_drop", "targetname");
        a_targets = arraycombine(a_targets, a_drops, 0, 0);

        if (a_targets.size == 0 && level.var_1daa43ee === 1)
            level flag::set(#"hash_98e32feb5b8ac79");

        DOTN_Obj(38, 3 - level.var_1f17f9bb.size, 3);
    }
    else
    {
        DOTN_Obj(39);
        a_targets = TAG_DynamiteTables();
    }

    return a_targets;
}

TAG_StageBlood(n_step)
{
    while (TAG_Step() == n_step)
    {
        a_targets = [];
        if (DOTN_Flag(#"blood_active"))
        {
            DOTN_Obj(9);
            if (isdefined(level.var_4adebdfc))
            {
                a_targets[0] = level.var_4adebdfc;
                if (isdefined(level.var_4adebdfc.a_wisps))
                {
                    foreach (e_wisp in level.var_4adebdfc.a_wisps)
                    {
                        if (isdefined(e_wisp))
                            a_targets[a_targets.size] = e_wisp;
                    }
                }
            }
        }
        else
        {
            // blood orbs
            a_wisps = [];
            if (isdefined(level.var_4adebdfc) && isdefined(level.var_4adebdfc.a_wisps))
            {
                foreach (e_wisp in level.var_4adebdfc.a_wisps)
                {
                    if (isdefined(e_wisp))
                        a_wisps[a_wisps.size] = e_wisp;
                }
            }

            n_done = isdefined(level.var_64f7b41e) ? level.var_64f7b41e : 0;
            if (a_wisps.size > 0 && n_done < 3)
            {
                DOTN_Obj(42, n_done, 3);
                a_targets = a_wisps;
            }
            else
            {
                DOTN_Obj(8);
                a_targets[0] = level.s_mq_blood_vessel_loc;
            }
        }

        DOTN_SyncMarks(a_targets);
        wait 0.5;
    }
}

// campfire used
TAG_WatchCampfire()
{
    level endon(#"end_game");
    level.var_f1907c72 waittill(#"trigger_activated");
    level.tag_camp_placed = 1;
}

// campfire
TAG_StageCampfire(n_step)
{
    level.tag_camp_placed = 0;
    level.tag_camp_heard = 0;
    level thread TAG_WatchCampfire();
    w_box = getweapon(#"music_box");
    while (TAG_Step() == n_step)
    {
        a_targets = [];
        if (DOTN_Flag(#"hash_e8247a060147428"))
        {
            level.tag_camp_heard = 1;
            DOTN_Obj(50);
            a_targets[0] = level.var_f1907c72;
        }
        else if (level.tag_camp_heard)
        {
            DOTN_Obj(51);
            a_targets[0] = level.var_f1907c72;
        }
        else if (!level.tag_camp_placed)
        {
            DOTN_Obj(10);
            a_targets[0] = level.var_f1907c72;
        }
        else if (!AE_AnyHasWeapon(array(w_box)))
        {
            a_targets = TAG_SamsBoxTargets();
        }
        else
        {
            DOTN_Obj(49);
            a_targets[0] = level.var_f1907c72;
        }

        DOTN_SyncMarks(a_targets);
        wait 0.5;
    }
}

// samantha's box
TAG_SamsBoxTargets()
{
    a_targets = [];
    s_box = level.var_79260935;
    if (!isdefined(s_box))
        return a_targets;

    switch (AE_Step(#"sams_box"))
    {
        case 0:
            if (isdefined(s_box.a_s_keycards))
            {
                foreach (s_card in s_box.a_s_keycards)
                {
                    if (isdefined(s_card.e_keycard))
                        a_targets[a_targets.size] = s_card.e_keycard;
                }
            }
            if (a_targets.size > 0)
            {
                DOTN_Obj(52, 2 - a_targets.size, 2);
                return a_targets;
            }
            if (s_box.var_30df7623 > 0)
                DOTN_Obj(54);
            else
                DOTN_Obj(53);
            a_targets[0] = s_box.var_6388e36f;
            return a_targets;

        case 1:
            DOTN_Obj(54);
            a_targets[0] = s_box.var_6388e36f;
            return a_targets;

        case 2:
            DOTN_Obj(55);
            return isdefined(s_box.a_s_vault_keyholes) ? s_box.a_s_vault_keyholes : a_targets;

        case 3:
            DOTN_Obj(56);
            a_targets[0] = s_box.s_vault_reward;
            return a_targets;

        case 4:
            DOTN_Obj(57);
            return a_targets;
    }

    DOTN_Obj(58);
    a_targets[0] = s_box.s_vault_reward;
    return a_targets;
}

// soapstones
TAG_SoapstoneTargets()
{
    a_targets = [];
    s_soap = level.s_soapstone;
    n_need = -1;
    if (DOTN_Flag(#"hash_238e5c8b416f855"))
        n_need = 1;
    else if (DOTN_Flag(#"hash_57d2cbf7d6c2035a"))
        n_need = 0;

    b_charged = isdefined(s_soap.is_charged) && s_soap.is_charged;
    b_hot = isdefined(s_soap.is_hot) && s_soap.is_hot;
    b_ok = b_charged && (n_need == -1 || b_hot == (n_need == 1));
    a_freeze = (isdefined(level.s_freeze_trap) && isdefined(level.s_freeze_trap.a_s_buttons)) ? level.s_freeze_trap.a_s_buttons : [];
    s_spot = s_soap.s_placement;
    if (isdefined(s_spot))
    {
        b_cold_spot = s_spot == level.var_6b37a126;
        a_targets[0] = s_spot;
        if (b_ok || (n_need == 1 && b_cold_spot) || (n_need == 0 && !b_cold_spot))
        {
            DOTN_Obj(61);
        }
        else if (b_cold_spot)
        {
            DOTN_Obj(60);
            a_targets = arraycombine(a_targets, a_freeze, 0, 0);
        }
        else
        {
            // trap switch for this spot
            DOTN_Obj(59);
            if (isdefined(level.var_f92c8836))
            {
                s_best = undefined;
                n_best = undefined;
                foreach (s_switch in level.var_f92c8836)
                {
                    if (!isdefined(s_switch.var_223285b1))
                        continue;
                    n_dist = distancesquared(s_switch.var_223285b1.origin, s_spot.origin);
                    if (!isdefined(n_best) || n_dist < n_best)
                    {
                        n_best = n_dist;
                        s_best = s_switch;
                    }
                }
                if (isdefined(s_best))
                    a_targets[a_targets.size] = s_best;
            }
        }
        return a_targets;
    }

    if (b_ok)
    {
        DOTN_Obj(62, 2 - (isdefined(s_soap.var_b6e5b65f) ? s_soap.var_b6e5b65f : 2), 2);
        foreach (str_bear in array("papa_bear", "mama_bear"))
        {
            e_bear = getent(str_bear, "targetname");
            if (isdefined(e_bear) && e_bear.is_placed !== 1)
                a_targets[a_targets.size] = e_bear;
        }
        return a_targets;
    }

    if (n_need == 0)
    {
        DOTN_Obj(60);
        a_targets[0] = level.var_6b37a126;
        return arraycombine(a_targets, a_freeze, 0, 0);
    }

    DOTN_Obj(59);
    return isdefined(level.var_9369090c) ? level.var_9369090c : a_targets;
}

TAG_StageSoapstone()
{
    while (TAG_Step() == 4)
    {
        a_targets = [];
        if (!DOTN_Flag(#"hash_710c2f40baf302c8"))
        {
            DOTN_Obj(11);
            if (isdefined(level.var_f45a0bfd))
                a_targets[0] = level.var_f45a0bfd;
        }
        else if (!DOTN_Flag(#"hash_3a8a317fc0b5e5b0"))
        {
            a_targets = TAG_SoapstoneTargets();
        }
        else
        {
            DOTN_Obj(13);
            a_targets[0] = getent("porridge", "targetname");
        }

        DOTN_SyncMarks(a_targets);
        wait 0.5;
    }
}

// fuse placed
TAG_WaffeTargets()
{
    a_targets = [];
    s_ww = level.s_ww_quest;
    if (!isdefined(s_ww))
        return a_targets;

    switch (AE_Step(#"ww_quest"))
    {
        case 0:
            DOTN_Obj(67);
            a_targets[0] = s_ww.e_icicle;
            break;
        case 1:
            DOTN_Obj(68);
            a_targets[0] = s_ww.s_campfire;
            break;
        case 2:
            DOTN_Obj(69);
            a_targets[0] = s_ww.s_campfire;
            break;
        case 3:
            DOTN_Obj(70);
            a_targets[0] = s_ww.s_safe;
            break;
        case 4:
            n_have = (isdefined(s_ww.var_e0942fa0) && isdefined(s_ww.var_e0942fa0.var_7944be4a)) ? s_ww.var_e0942fa0.var_7944be4a : 0;
            n_need = getplayers().size > 2 ? 20 : (getplayers().size > 1 ? 15 : 10);
            DOTN_Obj(71, n_have, n_need);
            a_targets[0] = s_ww.var_e0942fa0;
            break;
        case 5:
            DOTN_Obj(72);
            a_targets[0] = s_ww.s_safe;
            break;
        case 6:
            DOTN_Obj(73);
            a_targets[0] = level.var_f45a0bfd;
            break;
        case 7:
            DOTN_Obj(74);
            a_targets[0] = level.var_f45a0bfd;
            break;
        case 8:
            DOTN_Obj(75);
            a_targets[0] = s_ww.var_16c37c7f;
            break;
        case 9:
            DOTN_Obj(76);
            a_targets[0] = s_ww.var_16c37c7f;
            break;
        default:
            DOTN_Obj(63);
            if (isdefined(level.chests) && isdefined(level.chest_index) && level.chest_index >= 0)
                a_targets[0] = level.chests[level.chest_index];
            break;
    }

    return a_targets;
}

TAG_WatchFuse()
{
    level endon(#"end_game");
    level.s_fuse waittill(#"trigger_activated");
    level.tag_fuse_placed = 1;
}

// fuse, transformers, generators
TAG_StageFuse()
{
    w_waffe = getweapon(#"ww_tesla_sniper_t8");
    w_waffe_up = getweapon(#"ww_tesla_sniper_upgraded_t8");
    if (TAG_Step() == 5)
    {
        level.tag_fuse_placed = 0;
        level thread TAG_WatchFuse();
    }

    while (TAG_Step() == 5 || TAG_Step() == 6)
    {
        a_targets = [];
        if (TAG_Step() == 5)
        {
            if (!(isdefined(level.tag_fuse_placed) && level.tag_fuse_placed))
            {
                DOTN_Obj(14);
                a_targets[0] = level.s_fuse;
            }
            else if (!AE_AnyHasWeapon(array(w_waffe, w_waffe_up)))
            {
                a_targets = TAG_WaffeTargets();
            }
            else
            {
                n_left = isdefined(level.var_d02bca0) ? level.var_d02bca0 : 2;
                DOTN_Obj(15, 2 - n_left, 2);
                a_targets[0] = level.var_9d5b2598;
                a_targets[1] = level.var_e48733ef;
            }
        }
        else
        {
            n_left = isdefined(level.var_6b43507a) ? level.var_6b43507a : 3;
            if (n_left > 0)
            {
                if (isdefined(level.a_s_generators))
                {
                    foreach (s_gen in level.a_s_generators)
                    {
                        if (!isdefined(s_gen.var_7944be4a) || s_gen.var_7944be4a < 1)
                            a_targets[a_targets.size] = s_gen;
                    }
                }
                foreach (ai in getaiteamarray(level.zombie_team))
                {
                    if (isalive(ai) && ai.var_9fde8624 === #"zombie_electric")
                        a_targets[a_targets.size] = ai;
                }
                DOTN_Obj(16, 3 - n_left, 3);
            }
            else if (!DOTN_Flag(#"hash_778a2b8282d704f"))
            {
                DOTN_Obj(66);
                a_targets[0] = level.s_fuse;
            }
            else
            {
                DOTN_Obj(17);
                a_targets[0] = getent("chicken_nugget", "targetname");
            }
        }

        DOTN_SyncMarks(a_targets);
        wait 0.5;
    }
}

// hermit and pap charge
TAG_StageDevice()
{
    while (TAG_Step() == 9 || TAG_Step() == 10)
    {
        a_targets = [];
        if (TAG_Step() == 9)
        {
            DOTN_Obj(DOTN_Flag(#"hash_7b6c32b9937aee62") ? 64 : 18);
            if (isdefined(level.var_f45a0bfd))
                a_targets[0] = level.var_f45a0bfd;
        }
        else
        {
            n_done = isdefined(level.var_d7374603) ? level.var_d7374603 : 0;
            if (DOTN_Flag(#"hash_11d64d1f93c196cc"))
            {
                e_pap = level.var_7d8bf93f;
                if (isdefined(e_pap) && isdefined(level.var_4d8e32c8) && isinarray(level.var_4d8e32c8, e_pap))
                {
                    DOTN_Obj(19, n_done, 4);
                    a_targets[0] = e_pap;
                }
                else
                {
                    DOTN_Obj(77, n_done, 4);
                }
            }
            else
            {
                DOTN_Obj(65, n_done, 4);
            }
        }

        DOTN_SyncMarks(a_targets);
        wait 0.5;
    }
}

// zipline
TAG_ZiplineTargets()
{
    a_targets = [];
    a_empty = [];
    a_turn = [];
    if (isdefined(level.a_s_zipline_cranks))
    {
        foreach (s_post in level.a_s_zipline_cranks)
        {
            if (isdefined(s_post.var_68a09be4) && s_post.var_68a09be4)
                continue;
            if (isdefined(s_post.var_2e77da49) && s_post.var_2e77da49)
                a_turn[a_turn.size] = s_post;
            else
                a_empty[a_empty.size] = s_post;
        }
    }

    if (a_turn.size > 0)
    {
        DOTN_Obj(46);
        return a_turn;
    }
    if (a_empty.size > 0 && isdefined(level.var_1537d233) && level.var_1537d233 > 0)
    {
        DOTN_Obj(45);
        return a_empty;
    }
    if (a_empty.size > 0)
    {
        w_crank_1 = getweapon(#"hash_7ca6dc6b2bfb8745");
        w_crank_2 = getweapon(#"hash_7ca6d96b2bfb822c");
        foreach (item in getitemarray())
        {
            if (isdefined(item) && isdefined(item.item) && (item.item == w_crank_1 || item.item == w_crank_2))
                a_targets[a_targets.size] = item;
        }
        DOTN_Obj(44, 2 - a_empty.size, 2);
        return a_targets;
    }

    DOTN_Obj(47);
    a_targets[0] = level.var_f45a0bfd;
    return a_targets;
}

// power switches
TAG_StagePower()
{
    while (!(DOTN_Flag(#"power_on1") && DOTN_Flag(#"power_on2") && DOTN_Flag(#"power_on3")))
    {
        a_targets = [];
        e_infusion = undefined;
        n_on = 0;
        foreach (e_switch in getentarray("use_elec_switch", "targetname"))
        {
            str_flag = isdefined(e_switch.script_int) ? "power_on" + e_switch.script_int : "power_on";
            if (DOTN_Flag(str_flag))
            {
                n_on++;
                continue;
            }
            if (str_flag == "power_on3")
                e_infusion = e_switch;
            else
                a_targets[a_targets.size] = DOTN_PosOf(e_switch);
        }

        if (a_targets.size > 0)
            DOTN_Obj(24, n_on, 3);
        else if (!DOTN_Flag(#"facility_available"))
            a_targets = TAG_ZiplineTargets();
        else
        {
            DOTN_Obj(48);
            if (isdefined(e_infusion))
                a_targets[0] = DOTN_PosOf(e_infusion);
        }

        DOTN_SyncMarks(a_targets);
        wait 0.5;
    }
}

TAG_WatchSendoff()
{
    level endon(#"end_game");
    level waittill(#"sendoff_started");
    level.tag_sendoff = 1;
}

// send off device
TAG_SendoffDevice()
{
    fn_pickup = @zm_orange_mq_sendoff<scripts\zm\zm_orange_mq_sendoff.gsc>::pickup_device;
    foreach (e_model in getentarray("script_model", "classname"))
    {
        if (isdefined(e_model.var_b4a870af) && e_model.var_b4a870af == fn_pickup)
            return e_model;
    }

    return undefined;
}

TAG_StageFinale()
{
    // stop before the outro
    while (TAG_Step() >= 13 && TAG_Step() < 16)
    {
        a_targets = [];
        switch (TAG_Step())
        {
            case 13:
                DOTN_Obj(20);
                if (isdefined(level.var_9d121dce))
                    a_targets[0] = level.var_9d121dce;
                break;
            case 14:
                DOTN_Obj(21);
                if (isdefined(level.var_5d5b7e8e) && isdefined(level.var_5d5b7e8e.var_a41818b5))
                    a_targets[0] = level.var_5d5b7e8e.var_a41818b5;
                break;
            case 15:
                // send off
                if (!isdefined(level.tag_sendoff_watch))
                {
                    level.tag_sendoff_watch = 1;
                    level thread TAG_WatchSendoff();
                }
                if (!(isdefined(level.tag_sendoff) && level.tag_sendoff))
                {
                    DOTN_Obj(22);
                    if (isdefined(level.var_f45a0bfd))
                        a_targets[0] = level.var_f45a0bfd;
                }
                else
                {
                    e_device = TAG_SendoffDevice();
                    if (isdefined(e_device))
                    {
                        DOTN_Obj(79);
                        a_targets[0] = e_device;
                    }
                    else
                    {
                        DOTN_Obj(78);
                    }
                }
                break;
            default:
                DOTN_Obj(23);
                break;
        }

        DOTN_SyncMarks(a_targets);
        wait 0.5;
    }
}

TAG_Skip(n_stage)
{
    if (n_stage <= 0)
        return;

    ShieldLog("[directed] Tag skipping to stage " + n_stage);
    DOTN_Print("^3Directed Mode: skipping ahead, please wait...");

    DIR_EndSteps(#"pap_rock", 99);
    if (!isdefined(level.var_a43a746d) || level.var_a43a746d < 2)
        level.var_a43a746d = 2;

    if (n_stage >= 6)
        DIR_PowerOn();

    if (n_stage == 4)
    {
        w_waffe = getweapon(#"ww_tesla_sniper_t8");
        foreach (player in getplayers())
            DIR_Give(player, w_waffe);
    }

    a_steps = array(0, 0, 1, 4, 5, 9, 13, 14, 15);
    DIR_EndSteps(#"main_quest", a_steps[n_stage]);
    DOTN_Print("^3Directed Mode: skip done.");
}

TagDirectedMode()
{
    level thread DOTN_BlueprintWatcher();

    wait 1;
    Directed_WaitForSave();

    level thread Directed_SetRoundCap(4);
    TAG_StageFirstPower();
    TAG_StagePAP();

    level thread Directed_SetRoundCap(6);
    TAG_StagePower();

    level thread Directed_SetRoundCap(7);
    TAG_StageTotems();

    level thread Directed_SetRoundCap(10);
    TAG_StageDials();
    TAG_StageVessel();

    level thread Directed_SetRoundCap(12);
    TAG_StageBlood(2);
    TAG_StageCampfire(3);
    TAG_StageSoapstone();

    level thread Directed_SetRoundCap(16);
    TAG_StageFuse();
    TAG_StageBlood(7);
    TAG_StageCampfire(8);

    level thread Directed_SetRoundCap(18);
    TAG_StageDevice();
    TAG_StageBlood(11);
    TAG_StageCampfire(12);

    level thread Directed_SetRoundCap(25);
    TAG_StagePower();
    TAG_StageFinale();

    DOTN_SyncMarks([]);
    level thread Directed_SetObjective(999);
    level thread Directed_Change_GameOver_Screen();
}
