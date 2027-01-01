// alpha omega directed mode

// last console use
detour zm_white_toast<scripts\zm\zm_white_toast.gsc>::function_3b0da1a8(str_hint)
{
    level.ao_final_console = 1;
    self [[ @zm_white_toast<scripts\zm\zm_white_toast.gsc>::function_3b0da1a8 ]](str_hint);
    level.ao_final_console = 2;
}

// nova 6 crawler spawns sooner
detour zm_white_main_quest<scripts\zm\zm_white_main_quest.gsc>::function_777fb794()
{
    if (!GetDvarInt(#"shield_enh_DirectedMode", 0) || BO4GetMap() != "AO")
    {
        level [[ @zm_white_main_quest<scripts\zm\zm_white_main_quest.gsc>::function_777fb794 ]]();
        return;
    }

    level.var_4d9eeedb = 0;
    level.var_86d0f5e7 = 0;
    level thread [[ @zm_white_main_quest<scripts\zm\zm_white_main_quest.gsc>::function_612f03f0 ]]();
    while (!level flag::get(#"crawler_step_complete"))
    {
        // pick the spot first
        str_zone = level [[ @zm_white_main_quest<scripts\zm\zm_white_main_quest.gsc>::function_a521b860 ]]();
        s_spawn_point = AO_CrawlerSpot(str_zone);
        while (!isdefined(s_spawn_point))
        {
            wait 1;
            str_zone = level [[ @zm_white_main_quest<scripts\zm\zm_white_main_quest.gsc>::function_a521b860 ]]();
            s_spawn_point = AO_CrawlerSpot(str_zone);
        }

        level.ao_crawler_spawn = s_spawn_point;
        wait 15;

        e_crawler = undefined;
        while (!isdefined(e_crawler))
        {
            e_crawler = zombie_utility::spawn_zombie(getent("the_wither", "targetname"), undefined, s_spawn_point);
            if (!isdefined(e_crawler))
                wait 1;
        }

        level.ao_crawler_spawn = undefined;
        level.var_69d5de93 = level.var_69d5de93 + 1;
        e_crawler.var_7f1f259d = 1;
        e_crawler.var_eb58e513 = 1;
        e_crawler.var_580ff2bd = str_zone;
        e_crawler zombie_utility::set_zombie_run_cycle("sprint");
        e_crawler waittill(#"completed_emerging_into_playable_area");
        e_crawler.ignoreme = 1;
        callback::on_ai_killed(@zm_white_main_quest<scripts\zm\zm_white_main_quest.gsc>::function_2cacde54);
        e_crawler thread [[ @zm_white_main_quest<scripts\zm\zm_white_main_quest.gsc>::function_4d8087fd ]]();
        e_crawler thread [[ @zm_white_main_quest<scripts\zm\zm_white_main_quest.gsc>::function_9b979e93 ]]();
        e_crawler thread [[ @zm_white_main_quest<scripts\zm\zm_white_main_quest.gsc>::function_c349b9ef ]]();
        e_crawler [[ @zm_white_main_quest<scripts\zm\zm_white_main_quest.gsc>::function_bf602089 ]]();
        level thread [[ @zm_white_main_quest<scripts\zm\zm_white_main_quest.gsc>::function_c15054f0 ]]();
        if (isdefined(e_crawler) && isdefined(e_crawler.var_74f97d1e) && e_crawler.var_74f97d1e)
        {
            level flag::set(#"crawler_step_complete");
            e_crawler delete();
        }
        else
        {
            // failed, try again
            level.var_48b5d413 = level.var_48b5d413 + 1;
            level thread [[ @zm_white_main_quest<scripts\zm\zm_white_main_quest.gsc>::function_4acd3e02 ]]();
            wait 5;
        }
    }
}

// crawler spot in any zone
AO_CrawlerSpot(str_zone)
{
    a_spots = [];
    if (isdefined(level.zones[str_zone]) && isdefined(level.zones[str_zone].a_loc_types) && isdefined(level.zones[str_zone].a_loc_types[#"zombie_location"]))
    {
        foreach (s_loc in level.zones[str_zone].a_loc_types[#"zombie_location"])
        {
            if (s_loc.var_683460c9 === 1)
                a_spots[a_spots.size] = s_loc;
        }
    }
    if (a_spots.size > 0)
        return array::random(a_spots);

    return [[ @zm_white_main_quest<scripts\zm\zm_white_main_quest.gsc>::function_a0351130 ]](str_zone);
}

AO_Code(n_code)
{
    str = "" + n_code;
    while (str.size < 4)
        str = "0" + str;

    return str;
}

// rushmore keypad or computer
AO_Keypad()
{
    if (isdefined(level.var_f13364b4) && isdefined(level.var_f13364b4.s_keypad))
        return level.var_f13364b4.s_keypad;

    return level.mq_computer;
}

AO_ServerWatch()
{
    level endon(#"end_game");
    level waittill(#"hash_67b3ecdd6e33f06b");
    level.ao_server_open = 1;
}

AO_StagePower()
{
    e_switch = getent("use_elec_switch", "targetname");
    while (!DOTN_Flag(#"power_on1"))
    {
        DOTN_Obj(1);
        DOTN_SyncMarks(array(DOTN_PosOf(e_switch)));
        wait 0.5;
    }
}

// pap vents
AO_StagePAP()
{
    while (!DOTN_Flag(#"pap_power_ready") && !DOTN_Flag(#"hash_1643995c3d7501b0"))
    {
        a_targets = [];
        if (!DOTN_Flag(#"hash_40856b65dff0f6eb"))
        {
            if (!DOTN_Flag(#"hash_639e8274a1b57729"))
            {
                DOTN_Obj(28);
                a_targets[0] = struct::get("crawler_switch", "targetname");
            }
            else
            {
                DOTN_Obj(29);
            }
        }
        else
        {
            // only the vents still to repair
            if (isdefined(level.var_d4a0b9f4))
            {
                foreach (a_gas in level.var_d4a0b9f4)
                {
                    if (a_gas[#"goo_state"] === #"active" && isdefined(a_gas[#"gas_cloud"]))
                        a_targets[a_targets.size] = a_gas[#"gas_cloud"];
                }
            }

            n_done = isdefined(level.var_bcaf8591) ? level.var_bcaf8591 : 0;
            DOTN_Obj(2, n_done, 4);
        }

        DOTN_SyncMarks(a_targets);
        wait 0.5;
    }
}

// each step starts at the computer
AO_NeedComputer()
{
    if (DOTN_Flag(#"mq_computer_activated"))
        return false;

    DOTN_Obj(4);
    if (isdefined(level.mq_computer))
        level.mq_computer.dotn_hint = undefined;
    DOTN_SyncMarks(array(level.mq_computer));
    return true;
}

// rushmore still talking
AO_StepDone(str_flag)
{
    if (!DOTN_Flag(str_flag))
        return false;

    DOTN_Obj(30);
    DOTN_SyncMarks(array(level.mq_computer));
    return true;
}

// free ray gun mk2 frames (4 tvs + rushmore code)
AO_StageRayGunMk2()
{
    has_ww_quest = isdefined(level.var_276bd207) && isarray(level.var_276bd207) && level.var_276bd207.size >= 4
        && isdefined(level.var_2fc3a917) && isarray(level.var_2fc3a917) && level.var_2fc3a917.size > 0
        && ((isdefined(level.var_2fc3a917[0]) && isdefined(level.var_2fc3a917[0].var_53d39cb3) && level.var_2fc3a917[0].var_53d39cb3 > 0) || DOTN_Flag(#"ww_code_acquired"));

    if (!has_ww_quest)
        return;

    n_code = (int(level.var_276bd207[0]) * 1000) + (int(level.var_276bd207[1]) * 100) + (int(level.var_276bd207[2]) * 10) + int(level.var_276bd207[3]);
    b_printed = 0;
    s_pad_last = undefined;

    while (!(isdefined(level.var_cb94d41d) && isdefined(level.var_cb94d41d.s_unitrigger))
        && !(isdefined(level.var_f13364b4) && isdefined(level.var_f13364b4.a_n_codes) && isdefined(level.var_f13364b4.a_n_codes[n_code]) && level.var_f13364b4.a_n_codes[n_code].var_544c05c6 <= 0)
        && AE_Step(#"zm_white_main_quest") <= 0
        && !DOTN_Flag(#"hash_58b6a09577af5b6d")
        && !DOTN_Flag(#"hash_63d6d5191ca09cae")
        && !DOTN_Flag("insanity_mode_triggered"))
    {
        if (!DOTN_Flag(#"ww_code_acquired"))
        {
            idx = isdefined(level.var_f36ca012) ? level.var_f36ca012 : 0;
            if (idx < level.var_2fc3a917.size && isdefined(level.var_2fc3a917[idx]))
            {
                s_tv = level.var_2fc3a917[idx];
                e_mark = isdefined(s_tv.e_tv) ? s_tv.e_tv : s_tv;
                if (isdefined(s_tv.var_53d39cb3) && s_tv.var_53d39cb3 == 2)
                {
                    n_req = (level.players.size > 2) ? 10 : ((level.players.size > 1) ? 8 : 6);
                    n_souls = isdefined(s_tv.var_7944be4a) ? s_tv.var_7944be4a : 0;
                    DOTN_Obj(47, n_souls, n_req);
                }
                else
                {
                    DOTN_Obj(46, idx, 4);
                }
                DOTN_SyncMarks(array(e_mark));
            }
        }
        else if (AE_Step(#"zm_white_main_quest") < 0)
        {
            DOTN_Obj(3);
            DOTN_SyncMarks([]);
        }
        else if (!DOTN_Flag(#"mq_computer_activated") || !isdefined(level.var_f13364b4) || !isdefined(level.var_f13364b4.s_keypad))
        {
            AO_NeedComputer();
        }
        else
        {
            if (!b_printed)
            {
                b_printed = 1;
                DOTN_Print("^3Ray Gun Mk II code: ^2" + AO_Code(n_code));
            }
            s_pad = AO_Keypad();
            if (isdefined(s_pad))
            {
                s_pad.dotn_hint = 90000 + n_code;
                s_pad_last = s_pad;
                DOTN_SyncMarks(array(s_pad));
            }
            DOTN_Obj(48);
        }

        wait 0.5;
    }

    if (isdefined(s_pad_last))
        s_pad_last.dotn_hint = undefined;
}

AO_StageWait()
{
    while (AE_Step(#"zm_white_main_quest") < 0)
    {
        DOTN_Obj(3);
        DOTN_SyncMarks([]);
        wait 0.5;
    }
}

// step 1
AO_StageClocks()
{
    while (AE_Step(#"zm_white_main_quest") == 0)
    {
        if (AO_StepDone(#"hash_63d6d5191ca09cae"))
        {
            wait 0.5;
            continue;
        }

        if (AO_NeedComputer())
        {
            wait 0.5;
            continue;
        }

        a_targets = [];
        if (!DOTN_Flag(#"hash_58b6a09577af5b6d"))
        {
            DOTN_Obj(5);
            if (isdefined(level.var_eac33019))
                a_targets[0] = level.var_eac33019;

            w_galva = getweapon(#"galvaknuckles_t8");
            if (!AE_AnyHasWeapon(array(w_galva)))
            {
                // wall buy
                a_buys = arraycombine(struct::get_array("weapon_upgrade", "targetname"), isdefined(level._spawned_wallbuys) ? level._spawned_wallbuys : [], 0, 0);
                foreach (s_wallbuy in a_buys)
                {
                    if (!isdefined(s_wallbuy) || isinarray(a_targets, s_wallbuy))
                        continue;
                    w_buy = isdefined(s_wallbuy.weapon) ? s_wallbuy.weapon : (isdefined(s_wallbuy.zombie_weapon_upgrade) ? getweapon(s_wallbuy.zombie_weapon_upgrade) : undefined);
                    if (isdefined(w_buy) && w_buy == w_galva)
                    {
                        s_wallbuy.dotn_offset = (0, 0, 8);
                        a_targets[a_targets.size] = s_wallbuy;
                        break;
                    }
                }
            }
        }
        else
        {
            // next clock
            s_next = undefined;
            n_best = 99;
            a_spare = [];
            if (isdefined(level.var_7c64053d))
            {
                foreach (s_clock in level.var_7c64053d)
                {
                    s_trig = s_clock.s_unitrigger;
                    if (!isdefined(s_trig))
                        continue;
                    if (s_trig.is_selected !== 1)
                    {
                        a_spare[a_spare.size] = s_clock;
                        continue;
                    }
                    if (s_trig.var_9c74d1b8 !== 1 && s_trig.n_position < n_best)
                    {
                        n_best = s_trig.n_position;
                        s_next = s_clock;
                    }
                }
            }

            if (isdefined(s_next))
            {
                DOTN_Obj(6);
                s_next.dotn_hint = 60000 + s_next.s_unitrigger.var_ab28dca * 100 + s_next.s_unitrigger.var_af1cfded;
                a_targets[0] = s_next;
            }
            else if (!isdefined(level.var_ebf9cb51))
            {
                DOTN_Obj(7);
                a_targets = a_spare;
            }
            else
            {
                DOTN_Obj(8);
                n_code = level.var_ebf9cb51[#"hour"] * 100 + level.var_ebf9cb51[#"minute"];
                str_code = AO_Code(n_code);
                // keypad code
                s_pad = AO_Keypad();
                s_pad.dotn_hint = 90000 + n_code;
                if (level.ao_code_shown !== str_code)
                {
                    level.ao_code_shown = str_code;
                    DOTN_Print("^3Rushmore code: ^7" + str_code);
                }
                a_targets[0] = s_pad;
            }
        }

        DOTN_SyncMarks(a_targets);
        wait 0.5;
    }
}

AO_StageCrawler()
{
    while (AE_Step(#"zm_white_main_quest") == 1)
    {
        if (AO_StepDone(#"crawler_step_complete"))
        {
            wait 0.5;
            continue;
        }

        if (AO_NeedComputer())
        {
            wait 0.5;
            continue;
        }

        a_targets = [];
        foreach (ai in getaiarray())
        {
            if (isalive(ai) && (isdefined(ai.var_7f1f259d) && ai.var_7f1f259d))
                a_targets[a_targets.size] = ai;
        }

        // where it's about to come out
        if (a_targets.size == 0 && isdefined(level.ao_crawler_spawn))
            a_targets[0] = level.ao_crawler_spawn;
        // lead the crawler out
        else if (a_targets.size > 0)
            a_targets[a_targets.size] = DOTN_PosOf(getent("wither_vol", "targetname"));
        // no spot yet
        if (isdefined(level.ao_crawler_spawn))
            DOTN_Obj(9);
        else if (a_targets.size == 0)
            DOTN_Obj(44);
        else
            DOTN_Obj(10);
        DOTN_SyncMarks(a_targets);
        wait 0.5;
    }
}

AO_StageCanister()
{
    while (AE_Step(#"zm_white_main_quest") == 2)
    {
        if (AO_StepDone(#"hash_6a79293e26344b0f"))
        {
            wait 0.5;
            continue;
        }

        if (AO_NeedComputer())
        {
            wait 0.5;
            continue;
        }

        a_targets = [];
        if (DOTN_Flag(#"hash_4ad92dd97af40a26"))
        {
            // canister on the shelf
            DOTN_Obj(14);
            if (isdefined(level.cornball_place))
                a_targets[0] = level.cornball_place;
            if (isdefined(level.marlton_scene) && isdefined(level.marlton_scene.scene_ents) && isdefined(level.marlton_scene.scene_ents[#"prop 1"]))
                a_targets[a_targets.size] = level.marlton_scene.scene_ents[#"prop 1"];
        }
        else if (DOTN_Flag(#"hash_8f3e7e5efab6d13"))
        {
            DOTN_Obj(13);
            if (isdefined(level.var_f1921b3))
                a_targets[0] = level.var_f1921b3;
        }
        else if (isdefined(level.mannequin_ally))
        {
            DOTN_Obj(12);
            a_targets[0] = level.mannequin_ally;
            a_targets[1] = struct::get("manny_deliver", "targetname");
        }
        else if (AE_Step(#"private_mannequin_program") == 0)
        {
            // adam codes
            s_codes = level.var_f13364b4;
            a_codes = array(s_codes.var_8deb4ed2, s_codes.var_a7450be4, s_codes.var_72c3e48c, s_codes.var_98e79e76);
            a_flags = array(#"hash_3ee874ebee843004", #"hash_315d0bf1d50724f0", #"hash_359cbec050523f4", #"hash_130656ec8ad5480d");
            n_next = 0;
            while (n_next < 3 && DOTN_Flag(a_flags[n_next]))
                n_next++;

            if (!isdefined(level.ao_adam_codes))
            {
                level.ao_adam_codes = 1;
                DOTN_Print("^3A.D.A.M. codes, in order: ^7" + AO_Code(a_codes[0]) + "  " + AO_Code(a_codes[1]) + "  " + AO_Code(a_codes[2]) + "  " + AO_Code(a_codes[3]));
            }

            DOTN_Obj(31, n_next, 4);
            s_pad = AO_Keypad();
            s_pad.dotn_hint = 90000 + a_codes[n_next];
            a_targets[0] = s_pad;
        }
        else
        {
            // adam
            DOTN_Obj(11);
            a_parts = getentarray("private_mannequin_parts", "targetname");
            a_targets[0] = a_parts.size ? a_parts[0] : getent("mannequin_ally_door", "targetname");
        }

        DOTN_SyncMarks(a_targets);
        wait 0.5;
    }
}

AO_StageServer()
{
    while (AE_Step(#"zm_white_main_quest") == 3)
    {
        if (AO_StepDone(#"hash_2f57ff102a73c0b5"))
        {
            wait 0.5;
            continue;
        }

        if (AO_NeedComputer())
        {
            wait 0.5;
            continue;
        }

        a_targets = [];
        if (DOTN_Flag(#"hash_595f26b382ef7867") || DOTN_Flag(#"hash_6899cc997afd5fac"))
        {
            AO_PaintingCodes();
            if (isdefined(level.a_e_paintings) && level.a_e_paintings.size > 0)
            {
                DOTN_Obj(18, 3 - level.a_e_paintings.size, 3);
                a_targets = level.a_e_paintings;
            }
            else if (!isdefined(level.ao_paintings_told))
            {
                // paintings not out yet
                DOTN_Obj(45);
            }
            else
            {
                n_entered = isdefined(level.var_e1b5b6fe) ? level.var_e1b5b6fe : 0;
                DOTN_Obj(19, n_entered, 3);
                a_targets[0] = AO_Keypad();
                a_targets[0].dotn_hint = undefined;
            }
        }
        else if (DOTN_Flag(#"hash_687dde640557a121"))
        {
            DOTN_Obj(17);
            a_targets[0] = struct::get("moss_home", "targetname");
        }
        else if (isdefined(level.ao_server_open) && level.ao_server_open)
        {
            // server needs telepads
            a_tele = AO_TelepadTargets();
            if (isdefined(a_tele))
            {
                a_targets = a_tele;
            }
            else
            {
                DOTN_Obj(16);
                a_targets[0] = struct::get("moss_work", "targetname");
            }
        }
        else
        {
            // ranged crawler
            DOTN_Obj(15);
            a_targets[0] = getent("moss_drive", "targetname");
            a_targets = arraycombine(a_targets, AO_RangedCrawlers(), 0, 0);
            if (!isdefined(level.ao_ranged_helper))
                level thread AO_RangedHelper();
        }

        DOTN_SyncMarks(a_targets);
        wait 0.5;
    }
}

AO_RangedCrawlers()
{
    a_out = [];
    foreach (ai in getaiarchetypearray(#"nova_crawler"))
    {
        if (isalive(ai) && ai.var_9fde8624 === #"ranged_nova_crawler")
            a_out[a_out.size] = ai;
    }

    return a_out;
}

// spawn a spitter
AO_RangedHelper()
{
    level endon(#"end_game", #"hash_67b3ecdd6e33f06b");
    level.ao_ranged_helper = 1;
    e_server = getent("moss_drive", "targetname");
    n_idle = 0;
    while (!(isdefined(level.ao_server_open) && level.ao_server_open) && AE_Step(#"zm_white_main_quest") == 3)
    {
        wait 1;
        if (AO_RangedCrawlers().size > 0)
        {
            n_idle = 0;
            continue;
        }

        n_idle++;
        if (n_idle < 20 || !isdefined(e_server) || !isdefined(level.ranged_nova_crawler_spawner))
            continue;

        a_locs = arraysortclosest(level.zm_loc_types[#"zombie_location"], e_server.origin, 1, 300, 1500);
        if (a_locs.size == 0)
            continue;

        ai = zombie_utility::spawn_zombie(level.ranged_nova_crawler_spawner);
        if (isdefined(ai))
        {
            ai forceteleport(a_locs[0].origin, a_locs[0].angles);
            ai [[ @zm_ai_white_nova_crawler<scripts\zm\ai\zm_ai_white_nova_crawler.gsc>::function_dc0238e4 ]]();
            n_idle = 0;
        }
    }
    level.ao_ranged_helper = undefined;
}

// telepads
AO_TelepadTargets()
{
    // server pad and center street pad
    a_need = [];
    s_work = struct::get("moss_work", "targetname");
    if (isdefined(s_work))
        a_need[a_need.size] = arraygetclosest(s_work.origin, struct::get_array("white_portal"));
    // center street pad
    s_holding = arraygetclosest((-76, -1234, -66), struct::get_array("white_portal"));
    if (isdefined(s_holding) && !isinarray(a_need, s_holding))
        a_need[a_need.size] = s_holding;

    a_unplaced = [];
    foreach (s_portal in a_need)
    {
        if (!(isdefined(s_portal.b_placed) && s_portal.b_placed))
            a_unplaced[a_unplaced.size] = s_portal;
    }
    if (a_unplaced.size == 0)
        return undefined;

    // amplifier not built yet
    if (!DOTN_Flag(#"hash_2120a14c5eeab590"))
    {
        a_parts = DOTN_BlueprintItems(#"hash_ef185e110c83ded");
        if (a_parts.size > 0)
        {
            DOTN_Obj(32, 3 - a_parts.size, 3);
            return a_parts;
        }

        DOTN_Obj(33);
        return DOTN_Tables(#"hash_33a1f55aa9d0ac8e");
    }

    // take the amplifiers
    n_held = isdefined(level.var_868c98df) ? level.var_868c98df : 0;
    n_placed = 0;
    foreach (s_portal in struct::get_array("white_portal"))
    {
        if (isdefined(s_portal.b_placed) && s_portal.b_placed)
            n_placed++;
    }
    if (n_held == 0 && n_placed == 0 && isdefined(level.var_279a11a3) && isdefined(level.var_279a11a3.origin))
    {
        DOTN_Obj(34);
        return array(level.var_279a11a3);
    }

    DOTN_Obj(35);
    return a_unplaced;
}

// painting codes
AO_PaintingCodes()
{
    s_codes = level.var_f13364b4;
    if (!isdefined(s_codes) || !isdefined(level.a_e_paintings))
        return;

    if (!isdefined(level.ao_paintings_told))
    {
        if (level.a_e_paintings.size == 0)
            return;
        level.ao_paintings_told = [];
    }

    a_display = [];
    a_display[0] = array(getent("mesh_code_display_05", "script_noteworthy"), s_codes.var_c8629019);
    a_display[1] = array(getent("mesh_code_display_06", "script_noteworthy"), s_codes.var_becc7ced);
    a_display[2] = array(getent("mesh_code_display_07", "script_noteworthy"), s_codes.var_5beab72b);

    foreach (e_painting in getentarray("server_painting", "targetname"))
    {
        if (!isdefined(e_painting) || isinarray(level.a_e_paintings, e_painting) || isinarray(level.ao_paintings_told, e_painting))
            continue;

        level.ao_paintings_told[level.ao_paintings_told.size] = e_painting;
        n_best = undefined;
        n_code = undefined;
        foreach (a_pair in a_display)
        {
            if (!isdefined(a_pair[0]))
                continue;
            n_dist = distancesquared(a_pair[0].origin, e_painting.origin);
            if (!isdefined(n_best) || n_dist < n_best)
            {
                n_best = n_dist;
                n_code = a_pair[1];
            }
        }

        if (isdefined(n_code))
            DOTN_Print("^3Painting code: ^7" + AO_Code(n_code));
    }
}

// breaker switches
AO_SwitchSolution()
{
    a_s_switch = [];
    for (i = 0; i < 6; i++)
        a_s_switch[i] = struct::get("beaker_trigger_" + i, "targetname");

    a_best = [];
    n_best = 99;
    for (n_mask = 0; n_mask < 64; n_mask++)
    {
        a_lights = [];
        for (j = 0; j < 6; j++)
            a_lights[j] = (isdefined(level.var_79551e8e) && level.var_79551e8e[j]) ? 1 : 0;

        a_flip = [];
        for (i = 0; i < 6; i++)
        {
            if (!(n_mask & (1 << i)))
                continue;
            s_switch = a_s_switch[i];
            if (!isdefined(s_switch) || !isdefined(s_switch.s_unitrigger) || !isdefined(s_switch.s_unitrigger.a_positions))
                continue;

            a_flip[a_flip.size] = s_switch;
            foreach (n_light in s_switch.s_unitrigger.a_positions)
                a_lights[n_light] = 1 - a_lights[n_light];
        }

        b_all = 1;
        foreach (n_on in a_lights)
        {
            if (!n_on)
                b_all = 0;
        }

        if (b_all && a_flip.size < n_best)
        {
            n_best = a_flip.size;
            a_best = a_flip;
        }
    }

    return a_best;
}

AO_StageSwitches()
{
    while (AE_Step(#"zm_white_main_quest") == 4)
    {
        if (AO_StepDone(#"circuit_step_complete"))
        {
            wait 0.5;
            continue;
        }

        if (AO_NeedComputer())
        {
            wait 0.5;
            continue;
        }

        a_targets = [];
        if (isdefined(level.var_775f8ab0) && level.var_775f8ab0 >= 6)
        {
            DOTN_Obj(21);
            if (isdefined(level.var_3bce2e41))
                a_targets[0] = level.var_3bce2e41;
        }
        else
        {
            DOTN_Obj(20);
            a_targets = AO_SwitchSolution();
        }

        DOTN_SyncMarks(a_targets);
        wait 0.5;
    }
}

AO_StageMannequins()
{
    while (AE_Step(#"zm_white_main_quest") == 5)
    {
        if (AO_StepDone(#"orb_path_completed"))
        {
            wait 0.5;
            continue;
        }

        if (AO_NeedComputer())
        {
            wait 0.5;
            continue;
        }

        a_targets = [];
        n_sub = AE_Step(#"zm_white_mq_mannequin");
        n_parts = isdefined(level.var_247a1d9f) ? level.var_247a1d9f : 0;
        if (n_sub >= 1)
        {
            a_targets = AO_OrbTargets();
        }
        else if (n_parts >= 3)
        {
            DOTN_Obj(23);
            a_targets[0] = struct::get("atlas_trigger", "targetname");
        }
        else
        {
            DOTN_Obj(22, n_parts, 3);
            if (isdefined(level.a_s_mannequins))
            {
                foreach (s_mannequin in level.a_s_mannequins)
                {
                    if (!isdefined(s_mannequin))
                        continue;
                    // mannequins
                    e_part = getent(s_mannequin.script_string + "_part", "targetname");
                    e_body = getent(s_mannequin.script_string + "_body", "script_noteworthy");
                    if (isdefined(s_mannequin.is_complete) && s_mannequin.is_complete)
                    {
                        if (isdefined(e_part))
                            a_targets[a_targets.size] = e_part;
                    }
                    else if (isdefined(s_mannequin.is_active) && s_mannequin.is_active && isdefined(e_body))
                        a_targets[a_targets.size] = e_body;
                }
            }
        }

        DOTN_SyncMarks(a_targets);
        wait 0.5;
    }
}

// orb escort
AO_OrbTargets()
{
    a_targets = [];
    e_orb = getent("denominator", "targetname");

    // orb not out yet
    if (!DOTN_Flag(#"hash_7c2ae917559738ec"))
    {
        DOTN_Obj(43);
        return a_targets;
    }

    // orb start
    if (!isdefined(level.ao_orb_start) && isdefined(e_orb))
    {
        for (i = 0; i < 3; i++)
        {
            nd_start = getvehiclenode("number_line_start_" + i, "targetname");
            if (isdefined(nd_start) && distancesquared(nd_start.origin, e_orb.origin) < 64 * 64)
                level.ao_orb_start = i;
        }
    }

    if (level.var_382a24b0 === 1)
    {
        level.ao_orb_running = 1;
        DOTN_Obj(24);
        a_targets[0] = e_orb;
        a_targets[1] = struct::get("atlas_trigger", "targetname");
        return a_targets;
    }

    if (isdefined(level.ao_orb_running))
    {
        level.ao_orb_running = undefined;
        level.ao_orb_fail_round = level.round_number;
    }

    if (isdefined(level.ao_orb_start))
    {
        a_targets[0] = getent("equation_" + level.ao_orb_start, "targetname");
        if (isdefined(e_orb) && distancesquared(e_orb.origin, a_targets[0].origin) < 512 * 512)
            a_targets[1] = e_orb;
    }
    else
    {
        for (i = 0; i < 3; i++)
            a_targets[a_targets.size] = getent("equation_" + i, "targetname");
    }

    if (isdefined(level.ao_orb_fail_round) && level.round_number <= level.ao_orb_fail_round)
        DOTN_Obj(37);
    else
        DOTN_Obj(36);

    return a_targets;
}

AO_StageBoss()
{
    while (!DOTN_Flag(#"hash_5aa1c9627e8626e0") && AE_Step(#"zm_white_main_quest") < 99)
    {
        n_step = AE_Step(#"zm_white_main_quest");
        if (n_step == 6 && AO_NeedComputer())
        {
            wait 0.5;
            continue;
        }

        a_targets = [];
        if (n_step == 6)
        {
            // apd console
            if (level.var_b2b15659 === 1)
            {
                DOTN_Obj(38);
                s_apd = struct::get("cp_toast_apd", "script_noteworthy");
                if (!(isdefined(s_apd.charged) && s_apd.charged))
                    a_targets[0] = s_apd;
            }
            else
            {
                DOTN_Obj(25);
                a_targets[0] = getent("vol_apd_console", "targetname");
            }
        }
        else if (n_step == 7)
        {
            // avogadro to the apd
            if (DOTN_Flag(#"toast_final_charge"))
            {
                e_trap = getent("vol_toast_trap", "targetname");
                if (isdefined(level.e_avogadro) && isdefined(e_trap) && level.e_avogadro istouching(e_trap))
                    level.ao_avog_caught = 1;

                if (level.ao_final_console === 2)
                {
                    DOTN_Obj(40);
                }
                else if (isdefined(level.e_avogadro) && !(isdefined(level.ao_avog_caught) && level.ao_avog_caught))
                {
                    DOTN_Obj(41);
                    a_targets[0] = e_trap;
                    a_targets[1] = level.e_avogadro;
                }
                else
                {
                    level.ao_avog_caught = 1;
                    DOTN_Obj(42);
                    a_targets[0] = getent("vol_apd_console", "targetname");
                }
                DOTN_SyncMarks(a_targets);
                wait 0.5;
                continue;
            }

            // boss canisters
            a_left = [];
            e_live = undefined;
            n_done = 0;
            foreach (str_can in array("cp_toast_lounge", "cp_toast_diner", "cp_toast_storage", "cp_toast_beds"))
            {
                s_can = struct::get(str_can, "script_noteworthy");
                if (!isdefined(s_can))
                    continue;

                // usable / full
                b_usable = isdefined(s_can.s_unitrigger);
                b_full = (isdefined(s_can.charged) && s_can.charged) || (b_usable && isdefined(s_can.n_captured) && s_can.n_captured >= 28);
                str_log = str_can + " usable " + b_usable + " charged " + (isdefined(s_can.charged) ? s_can.charged : "-") + " souls " + (isdefined(s_can.n_captured) ? s_can.n_captured : "-");
                if (s_can.ao_log !== str_log)
                {
                    s_can.ao_log = str_log;
                    ShieldLog("[directed] canister " + str_log);
                }

                if (b_full)
                {
                    n_done++;
                    continue;
                }
                if (!b_usable || (str_can == "cp_toast_beds" && n_done < 3))
                    continue;
                a_left[a_left.size] = s_can;
                if (DOTN_Flag(#"hash_56dcbeaf295dd09e") && isdefined(level.e_avogadro) && isdefined(level.e_avogadro.var_885c1824) && isdefined(s_can.target) && getent(s_can.target, "targetname") === level.e_avogadro.var_885c1824)
                    e_live = s_can;
            }
            n_total = 4;

            if (isdefined(e_live))
            {
                DOTN_Obj(39, n_done, n_total);
                a_targets[0] = e_live;
            }
            else
            {
                DOTN_Obj(26, n_done, n_total);
                a_targets = a_left;
            }
        }
        else if (n_step >= 8)
        {
            DOTN_Obj(27);
            if (isdefined(level.e_shard))
                a_targets[0] = level.e_shard;
        }

        DOTN_SyncMarks(a_targets);
        wait 0.5;
    }
}

AO_Skip(n_stage)
{
    if (n_stage <= 0)
        return;

    ShieldLog("[directed] AO skipping to stage " + n_stage);
    DOTN_Print("^3Directed Mode: skipping ahead, please wait...");

    // power
    DIR_PowerOn();
    level flag::wait_till_timeout(10, #"power_on1");
    if (!DOTN_Flag(#"power_on1"))
    {
        level flag::set("power_on");
        level flag::set("power_on1");
    }

    // gas lockdown end
    if (!DOTN_Flag(#"hash_40856b65dff0f6eb"))
    {
        level flag::set(#"hash_40856b65dff0f6eb");
        level notify(#"hash_7ae5a07827985e98");
        level [[ @zm_white_util<scripts\zm\zm_white_util.gsc>::function_364cd8c0 ]]("bunker_power_event_beds");
        zm_zonemgr::enable_zone("zone_bunker_storage");
        zm_zonemgr::enable_zone("zone_bunker_solitary");
        level [[ @zm_white_util<scripts\zm\zm_white_util.gsc>::function_364cd8c0 ]]("bunker_power_event_storage");
        level [[ @zm_white_util<scripts\zm\zm_white_util.gsc>::function_364cd8c0 ]]("bunker_power_event_solitary");
        level flag::set(#"hash_16b68e037e570465");
        level [[ @zm_power<scripts\zm_common\zm_power.gsc>::turn_power_on_and_open_doors ]](3);
        level [[ @zm_white_util<scripts\zm\zm_white_util.gsc>::function_612918d9 ]]("bunker_door_solitary_blocker");
        level [[ @zm_white_util<scripts\zm\zm_white_util.gsc>::function_612918d9 ]]("bunker_door_storage_blocker");
        zm_zonemgr::enable_zone("zone_bunker_apd");
        wait 1;
    }

    // pap gas groups
    if (!DOTN_Flag(#"hash_1643995c3d7501b0") && isdefined(level.var_d4a0b9f4))
    {
        a_done = [];
        foreach (a_gas in level.var_d4a0b9f4)
        {
            str_group = a_gas[#"group"];
            if (a_gas[#"goo_state"] !== #"complete" && !isinarray(a_done, str_group))
            {
                a_done[a_done.size] = str_group;
                level thread [[ @zm_white_special_rounds<scripts\zm\zm_white_special_rounds.gsc>::function_27a8604b ]](str_group);
                wait 0.5;
            }
        }
    }
    if (!DOTN_Flag(#"pap_power_ready"))
        level flag::set(#"pap_power_ready");

    // Rushmore's quest normally waits a round
    level [[ @zm_sq<scripts\zm_common\zm_sq.gsc>::start ]](#"zm_white_main_quest");

    if (n_stage == 1)
    {
        w_galva = getweapon(#"galvaknuckles_t8");
        foreach (player in getplayers())
            DIR_Give(player, w_galva);
    }

    DIR_EndSteps(#"zm_white_main_quest", n_stage - 1);
    DOTN_Print("^3Directed Mode: skip done.");
}

AODirectedMode()
{
    level thread AO_ServerWatch();

    wait 1;
    Directed_WaitForSave();

    level thread Directed_SetRoundCap(4);
    AO_StagePower();

    level thread Directed_SetRoundCap(7);
    AO_StagePAP();
    level thread Directed_SetRoundCap(8);
    AO_StageRayGunMk2();
    AO_StageWait();

    level thread Directed_SetRoundCap(10);
    AO_StageClocks();

    level thread Directed_SetRoundCap(12);
    AO_StageCrawler();
    AO_StageCanister();

    level thread Directed_SetRoundCap(16);
    AO_StageServer();

    level thread Directed_SetRoundCap(18);
    AO_StageSwitches();

    level thread Directed_SetRoundCap(20);
    AO_StageMannequins();

    level thread Directed_SetRoundCap(25);
    AO_StageBoss();

    DOTN_SyncMarks([]);
    level thread Directed_SetObjective(999);
    level thread Directed_Change_GameOver_Screen();
}
