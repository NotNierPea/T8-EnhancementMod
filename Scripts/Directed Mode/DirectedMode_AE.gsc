// ancient evil directed mode

// hit your marks spotlights
detour zm_red_main_quest<scripts\zm\zm_red_main_quest.gsc>::function_9cb5a6ac(str_ww, str_task, n_act, n_spotlight, var_d8d4faff)
{
    if (BO4GetMap() == "AE" && isdefined(level.var_28dcf408))
    {
        a_s_spotlights = level.var_28dcf408.a_s_spotlights;
        if (str_task === #"return")
            self.ae_spot = a_s_spotlights[str_ww];
        else if (isdefined(n_spotlight))
            self.ae_spot = a_s_spotlights[n_spotlight];
    }

    self [[ @zm_red_main_quest<scripts\zm\zm_red_main_quest.gsc>::function_9cb5a6ac ]](str_ww, str_task, n_act, n_spotlight, var_d8d4faff);
}

// cogs
detour zm_red_main_quest<scripts\zm\zm_red_main_quest.gsc>::function_a0e1ae36(var_99fea1a4)
{
    if (BO4GetMap() == "AE")
    {
        if (!isdefined(level.ae_gears))
            level.ae_gears = [];
        self.ae_partner = var_99fea1a4;
        level.ae_gears[level.ae_gears.size] = self;
    }

    self [[ @zm_red_main_quest<scripts\zm\zm_red_main_quest.gsc>::function_a0e1ae36 ]](var_99fea1a4);
}

// pap cage locks are in ClassicMode_Detours

// pap cage
detour zm_red_pap_quest<scripts\zm\zm_red_pap_quest.gsc>::function_bb898a46()
{
    if (BO4GetMap() == "AE" && isdefined(self.model) && self.model != "")
        level.ae_cage = self;

    self [[ @zm_red_pap_quest<scripts\zm\zm_red_pap_quest.gsc>::function_bb898a46 ]]();
}

// ouranos feather
detour zm_red_ww_quests<scripts\zm\zm_red_ww_quests.gsc>::function_6d466962(var_8290a028, s_original, mdl_feather, e_player)
{
    if (BO4GetMap() == "AE")
        level.ae_feather = mdl_feather;

    self [[ @zm_red_ww_quests<scripts\zm\zm_red_ww_quests.gsc>::function_6d466962 ]](var_8290a028, s_original, mdl_feather, e_player);
}

AE_Step(str_quest)
{
    if (!isdefined(level._ee) || !isdefined(level._ee[str_quest]))
        return -1;

    s_ee = level._ee[str_quest];
    if (s_ee.completed)
        return 99;
    if (!s_ee.started)
        return -1;

    return s_ee.current_step;
}

AE_EntFlag(ent, str_flag)
{
    return isdefined(ent) && ent flag::exists(str_flag) && ent flag::get(str_flag);
}

AE_AnyHasWeapon(a_weapons)
{
    foreach (player in getplayers())
    {
        foreach (w_weapon in a_weapons)
        {
            if (isdefined(w_weapon) && player hasweapon(w_weapon))
                return true;
        }
    }

    return false;
}

AE_Alive(a_ai)
{
    a_out = [];
    foreach (ai in a_ai)
    {
        if (isalive(ai))
            a_out[a_out.size] = ai;
    }

    return a_out;
}

// blueprint of a weapon
AE_BlueprintFor(w_weapon)
{
    a_s_blueprints = isdefined(level.var_5df2581a) ? level.var_5df2581a : [];
    foreach (s_blueprint in a_s_blueprints)
    {
        if (isdefined(s_blueprint.var_54a97edd) && s_blueprint.var_54a97edd == w_weapon)
            return s_blueprint.name;
    }

    return undefined;
}

// pegasus strike blueprint
AE_StrikeBlueprint()
{
    str_found = undefined;
    a_s_blueprints = isdefined(level.var_5df2581a) ? level.var_5df2581a : [];
    foreach (s_blueprint in a_s_blueprints)
    {
        w_result = s_blueprint.var_54a97edd;
        b_shield = isdefined(w_result) && isdefined(w_result.isriotshield) && w_result.isriotshield;
        if (!isdefined(level.ae_bp_logged))
            ShieldLog("[directed] AE blueprint, shield " + b_shield + ", parts " + (isdefined(s_blueprint.components) ? s_blueprint.components.size : -1));
        if (!b_shield && !isdefined(str_found))
            str_found = s_blueprint.name;
    }

    level.ae_bp_logged = 1;
    return str_found;
}

// pegasus strike parts / workbench
AE_StrikeCraftTargets()
{
    str_bp = AE_StrikeBlueprint();
    if (!isdefined(str_bp) || DOTN_BlueprintDone(str_bp))
        return undefined;

    a_weapons = array(getweapon(#"thunderstorm"));
    s_bp = level.var_5df2581a[str_bp];
    if (isdefined(s_bp) && isdefined(s_bp.var_54a97edd))
        a_weapons[a_weapons.size] = s_bp.var_54a97edd;
    if (AE_AnyHasWeapon(a_weapons))
        return undefined;

    a_parts = DOTN_BlueprintItems(str_bp);
    if (a_parts.size > 0)
    {
        DOTN_Obj(70, 3 - a_parts.size, 3);
        return a_parts;
    }

    DOTN_Obj(71);
    return DOTN_Tables(str_bp);
}

AE_StageBlueprint(w_weapon, n_obj_parts, n_obj_build, str_bp)
{
    if (!isdefined(str_bp))
        str_bp = AE_BlueprintFor(w_weapon);
    if (!isdefined(str_bp))
        return;

    while (!DOTN_BlueprintDone(str_bp) && !AE_AnyHasWeapon(array(w_weapon)))
    {
        a_parts = DOTN_BlueprintItems(str_bp);
        if (a_parts.size > 0)
        {
            DOTN_Obj(n_obj_parts, 3 - a_parts.size, 3);
            DOTN_SyncMarks(a_parts);
        }
        else
        {
            DOTN_Obj(n_obj_build);
            DOTN_SyncMarks(DOTN_Tables(str_bp));
        }

        wait 0.5;
    }
}

// shield blueprint
AE_ShieldBlueprint(w_shield, w_part)
{
    a_names = [];
    if (isdefined(level.var_5df2581a))
        a_names = getarraykeys(level.var_5df2581a);
    if (isdefined(level.var_4fe2f84d))
        a_names = arraycombine(a_names, getarraykeys(level.var_4fe2f84d), 0, 0);

    foreach (str_name in a_names)
    {
        s_bp = [[ @zm_crafting<scripts\zm_common\zm_crafting.gsc>::function_b18074d0 ]](str_name);
        if (!isdefined(s_bp))
            continue;
        if (isdefined(s_bp.var_54a97edd) && s_bp.var_54a97edd == w_shield)
            return str_name;
        if (isdefined(s_bp.components) && isinarray(s_bp.components, w_part))
            return str_name;
    }

    return undefined;
}

// items on the ground
AE_ItemsOf(a_weapons)
{
    a_found = [];
    foreach (item in getitemarray())
    {
        if (isdefined(item) && isdefined(item.item) && isinarray(a_weapons, item.item))
            a_found[a_found.size] = item;
    }

    return a_found;
}

// shield holders for the log
AE_ShieldHolders(w_shield)
{
    str_out = "";
    foreach (player in getplayers())
    {
        if (player hasweapon(w_shield))
            str_out += player.name + (isbot(player) ? "(bot) " : " ");
    }

    return str_out;
}

// shield parts, third one drops from a gegenees
AE_ShieldTargets()
{
    w_shield = getweapon(#"zhield_zpear_dw");
    a_w_parts = array(getweapon(#"hash_fb7df72cfdf8492"), getweapon(#"hash_fb7de72cfdf82df"), getweapon(#"hash_fb7dd72cfdf812c"));
    if (!isdefined(level.ae_shield_bp))
        level.ae_shield_bp = AE_ShieldBlueprint(w_shield, a_w_parts[0]);
    str_bp = level.ae_shield_bp;
    a_parts = AE_ItemsOf(a_w_parts);
    b_dropped = DOTN_Flag(#"hash_1b6616e730b1235b");

    if (!isdefined(level.ae_shield_logged))
    {
        level.ae_shield_logged = 1;
        ShieldLog("[directed] AE shield blueprint " + (isdefined(str_bp) ? "found" : "missing") + ", done " + (isdefined(str_bp) && DOTN_BlueprintDone(str_bp)) + ", holders " + AE_ShieldHolders(w_shield) + ", parts on ground " + a_parts.size);
    }

    // done only once built (shields up gives one)
    if (!isdefined(str_bp) || DOTN_BlueprintDone(str_bp))
        return undefined;

    n_have = 3 - a_parts.size - (b_dropped ? 0 : 1);
    if (!b_dropped)
    {
        DOTN_Obj(77, n_have, 3);
        return arraycombine(a_parts, AE_Alive(getaiarchetypearray(#"gegenees")), 0, 0);
    }
    if (a_parts.size > 0)
    {
        DOTN_Obj(10, n_have, 3);
        return a_parts;
    }

    DOTN_Obj(11);
    a_tables = [];
    if (isdefined(str_bp))
        a_tables = DOTN_Tables(str_bp);
    return a_tables;
}

// fallback after pap
AE_StageShield()
{
    while (true)
    {
        a_targets = AE_ShieldTargets();
        if (!isdefined(a_targets))
            return;

        DOTN_SyncMarks(a_targets);
        wait 0.5;
    }
}

// stages
AE_StagePower()
{
    mdl_artifact = getent("mdl_sentinel_artifact", "targetname");
    while (!DOTN_Flag("power_on"))
    {
        DOTN_Obj(1);
        DOTN_SyncMarks(array(mdl_artifact));
        wait 0.5;
    }
}

AE_StagePAP()
{
    while (!DOTN_Flag(#"pap_quest_completed"))
    {
        a_targets = [];
        // shield after the gegenees drop
        a_shield = undefined;
        if (DOTN_Flag(#"hash_1b6616e730b1235b"))
            a_shield = AE_ShieldTargets();

        if (isdefined(a_shield))
        {
            a_targets = a_shield;
        }
        else if (!DOTN_Flag(#"hash_3764b0cb106568ec"))
        {
            // the Golden Bridle
            DOTN_Obj(2);
            if (isdefined(level.var_51e9c177))
                a_targets[0] = level.var_51e9c177;
        }
        else if (!DOTN_Flag(#"hash_1b6616e730b1235b"))
        {
            DOTN_Obj(3);
            a_targets = AE_Alive(getaiarchetypearray(#"gegenees"));
        }
        else if (!DOTN_Flag(#"hash_32ff7a456732ef09"))
        {
            // Pegasus lands at Spartan Monument
            DOTN_Obj(4);
            if (isdefined(level.var_7dab4a52) && isdefined(level.var_7dab4a52.var_10d4f67d))
                a_targets[0] = level.var_7dab4a52.var_10d4f67d;
        }
        else if (!DOTN_Flag(#"hash_67695ee69c57c0b2") || !DOTN_Flag(#"hash_61de3b8fe6f6a35"))
        {
            if (!DOTN_Flag(#"pegasus_ride") && !DOTN_Flag(#"hash_67695ee69c57c0b2") && !DOTN_Flag(#"hash_61de3b8fe6f6a35"))
            {
                DOTN_Obj(5);
                a_targets[0] = struct::get("zm_red_p_t_l_l_s_m");
            }
            else if (!DOTN_Flag(#"cage_dropped"))
            {
                DOTN_Obj(6);
                if (isdefined(level.ae_cage))
                    a_targets[0] = level.ae_cage;
            }
            else if (DOTN_Flag(#"defend_cage") && !DOTN_Flag(#"hash_61de3b8fe6f6a35"))
            {
                DOTN_Obj(8);
                a_targets = AE_Alive(getaiarchetypearray(#"gegenees"));
            }
            else
            {
                // specialist on whichever locks are left
                DOTN_Obj(7);
                if (isdefined(level.ae_cage_locks))
                {
                    if (!DOTN_Flag(#"hash_67695ee69c57c0b2") && isdefined(level.ae_cage_locks["serpent_pass"]))
                        a_targets[a_targets.size] = level.ae_cage_locks["serpent_pass"];
                    if (!DOTN_Flag(#"defend_cage") && isdefined(level.ae_cage_locks["cliff_tombs"]))
                        a_targets[a_targets.size] = level.ae_cage_locks["cliff_tombs"];
                }
            }
        }
        else
        {
            DOTN_Obj(9);
            a_targets[0] = DOTN_PosOf(getent("trigger_pap_arena", "targetname"));
        }

        DOTN_SyncMarks(a_targets);
        wait 0.5;
    }
}

// tributes
AE_StageOracle()
{
    while (!DOTN_Flag("fl_oracle_unlocked"))
    {
        n_level = isdefined(level.var_705db276) ? level.var_705db276 : 1;
        a_targets = [];
        a_holders = [];
        foreach (player in getplayers())
        {
            if (isdefined(player.var_9e09931e) && player.var_9e09931e > 0 && isdefined(player.s_tribute_bowl))
                a_holders[a_holders.size] = player.s_tribute_bowl.s_interact;
        }

        if (a_holders.size > 0)
        {
            DOTN_Obj(39, n_level, 5);
            a_targets = a_holders;
        }
        else if (isdefined(level.s_active_challenge))
        {
            DOTN_Obj(38, n_level, 5);
        }
        else
        {
            DOTN_Obj(37, n_level, 5);
            if (isdefined(level.var_ead4c5d4))
                a_targets = level.var_ead4c5d4;
        }

        DOTN_SyncMarks(a_targets);
        wait 0.5;
    }
}

AE_AnyLitSpear()
{
    foreach (player in getplayers())
    {
        if ((isdefined(player.var_b4f85096) && player.var_b4f85096))
            return true;
    }

    return false;
}

AE_StageOil()
{
    while (AE_Step(#"main_quest") <= 0)
    {
        a_targets = [];
        if (!AE_AnyLitSpear())
        {
            DOTN_Obj(13);
            a_targets[0] = struct::get(#"hash_11e79ab8fb768baa");
        }
        else
        {
            n_done = 0;
            for (i = 1; i <= 3; i++)
            {
                if (isdefined(level.var_38ee0d9e) && level.var_38ee0d9e[i - 1])
                {
                    n_done++;
                    continue;
                }

                e_rune = getent("rune_" + i, "targetname");
                if (isdefined(e_rune))
                    a_targets[a_targets.size] = struct::get(e_rune.target);
            }

            DOTN_Obj(14, n_done, 3);
        }

        DOTN_SyncMarks(a_targets);
        wait 0.5;
    }
}

// God hands
AE_HandRedeemed(str_ww)
{
    switch (str_ww)
    {
        case #"death":
            return array(level.w_hand_charon, level.w_hand_charon_charged, level.w_hand_charon_upgraded);
        case #"earth":
            return array(level.w_hand_gaia, level.w_hand_gaia_charged, level.w_hand_gaia_upgraded);
        case #"air":
            return array(level.w_hand_ouranos, level.w_hand_ouranos_charged, level.w_hand_ouranos_upgraded);
        case #"light":
            return array(level.w_hand_hemera, level.w_hand_hemera_charged, level.w_hand_hemera_upgraded);
    }

    return [];
}

AE_HandFallen(str_ww)
{
    switch (str_ww)
    {
        case #"death":
            return level.w_hand_charon_uncharged;
        case #"earth":
            return level.w_hand_gaia_uncharged;
        case #"air":
            return level.w_hand_ouranos_uncharged;
        case #"light":
            return level.w_hand_hemera_uncharged;
    }

    return undefined;
}

// hand redeemed
AE_HandDone(str_ww)
{
    if (!isdefined(level.ae_hand_done))
        level.ae_hand_done = [];

    if (isdefined(level.ae_hand_done[str_ww]) && level.ae_hand_done[str_ww])
        return true;

    s_quest = isdefined(level.var_d225ea18) ? level.var_d225ea18[str_ww] : undefined;
    if (isdefined(s_quest) && isdefined(s_quest.var_c2f7f323) && DOTN_Flag(s_quest.var_c2f7f323))
    {
        level.ae_hand_done[str_ww] = 1;
        return true;
    }

    return false;
}

AE_HandBase(str_ww)
{
    switch (str_ww)
    {
        case #"death":
            return 16;
        case #"earth":
            return 22;
        case #"light":
            return 27;
        case #"air":
            return 32;
    }

    return 16;
}

// hand spots
AE_DormantHands()
{
    a_spots = arraycombine(getentarray("s_ww_quests_dormant_hand", "script_noteworthy"), struct::get_array(#"s_ww_quests_dormant_hand", "script_noteworthy"), 0, 0);
    if (isdefined(level.var_f9a57be7))
        a_spots = arraycombine(a_spots, level.var_f9a57be7, 0, 0);

    a_out = [];
    foreach (hand in a_spots)
    {
        if (!isdefined(hand) || isinarray(a_out, hand))
            continue;
        if (!hand flag::exists(#"hash_35c0d9f1ff884fce") || hand flag::get(#"hash_35c0d9f1ff884fce"))
            continue;

        // broken open
        a_out[a_out.size] = hand;
    }

    if (a_out.size == 0 && !isdefined(level.ae_hands_logged))
    {
        level.ae_hands_logged = 1;
        ShieldLog("[directed] AE no dormant hands: spots " + a_spots.size + " list " + (isdefined(level.var_f9a57be7) ? level.var_f9a57be7.size : -1));
    }

    return a_out;
}

// altars of held hands
AE_HeldHandAltars()
{
    a_altars = [];
    foreach (player in getplayers())
    {
        b_holding = 0;
        foreach (str_ww in array(#"death", #"earth", #"light", #"air"))
        {
            a_weapons = AE_HandRedeemed(str_ww);
            a_weapons[a_weapons.size] = AE_HandFallen(str_ww);
            foreach (w_hand in a_weapons)
            {
                if (isdefined(w_hand) && player hasweapon(w_hand))
                {
                    b_holding = 1;
                    s_quest = level.var_d225ea18[str_ww];
                    if (isdefined(s_quest) && !isinarray(a_altars, s_quest.var_a1327d58))
                        a_altars[a_altars.size] = s_quest.var_a1327d58;
                    break;
                }
            }
        }

        if (!b_holding)
            return undefined;
    }

    return a_altars;
}

// mark the hand's altar if nobody has it
AE_WithHand(a_targets, str_ww)
{
    a_weapons = AE_HandRedeemed(str_ww);
    if (AE_AnyHasWeapon(a_weapons))
        return a_targets;

    s_quest = isdefined(level.var_d225ea18) ? level.var_d225ea18[str_ww] : undefined;
    if (!isdefined(s_quest) || !isdefined(s_quest.var_a1327d58))
        return a_targets;

    a_hint = [];
    a_hint[#"death"] = 50010;
    a_hint[#"earth"] = 50011;
    a_hint[#"light"] = 50012;
    a_hint[#"air"] = 50013;
    s_quest.var_a1327d58.dotn_hint = a_hint[str_ww];
    a_targets[a_targets.size] = s_quest.var_a1327d58;
    return a_targets;
}

AE_AnyPlayerFlag(str_flag)
{
    foreach (player in getplayers())
    {
        if (AE_EntFlag(player, str_flag))
            return player;
    }

    return undefined;
}

AE_StageHand(str_ww)
{
    n_base = AE_HandBase(str_ww);
    w_fallen = AE_HandFallen(str_ww);
    while (!AE_HandDone(str_ww))
    {
        s_quest = isdefined(level.var_d225ea18) ? level.var_d225ea18[str_ww] : undefined;
        if (!isdefined(s_quest))
        {
            wait 0.5;
            continue;
        }

        s_altar = s_quest.var_a1327d58;
        a_targets = [];
        if (AE_AnyHasWeapon(AE_HandRedeemed(str_ww)))
        {
            // inside the portal: survive its challenge
            DOTN_Obj(72);
            DOTN_SyncMarks(a_targets);
        }
        else if (AE_AnyHasWeapon(array(w_fallen)))
        {
            AE_HandUpgrade(str_ww, s_quest, n_base, a_targets);
        }
        else if (AE_EntFlag(s_altar, #"hash_19f136c3e517eb81"))
        {
            // fallen hand on its altar
            DOTN_Obj(n_base + 1);
            a_targets[0] = s_altar;
            DOTN_SyncMarks(a_targets);
        }
        else if (isdefined(AE_AnyPlayerFlag(#"hash_664c4b8d9b3d0237")) || AE_EntFlag(s_altar, #"hash_58c0761173ca055"))
        {
            DOTN_Obj(n_base);
            a_targets[0] = s_altar;
            DOTN_SyncMarks(a_targets);
        }
        else
        {
            // put your hand back first
            a_altars = AE_HeldHandAltars();
            if (isdefined(a_altars))
            {
                DOTN_Obj(73);
                DOTN_SyncMarks(arraycombine(a_altars, AE_DormantHands(), 0, 0));
            }
            else
            {
                DOTN_Obj(15);
                DOTN_SyncMarks(AE_DormantHands());
            }
        }

        wait 0.5;
    }
}

AE_HandUpgrade(str_ww, s_quest, n_base, a_targets)
{
    s_altar = s_quest.var_a1327d58;

    // upgrade done
    if (AE_EntFlag(s_altar, #"hash_582906087b67b7c6"))
    {
        a_portal = [];
        a_portal[#"death"] = n_base + 5;
        a_portal[#"earth"] = n_base + 4;
        a_portal[#"light"] = 36;
        a_portal[#"air"] = n_base + 3;
        DOTN_Obj(a_portal[str_ww]);
        a_targets[0] = isdefined(s_quest.var_40af6972) ? s_quest.var_40af6972 : s_altar;
        DOTN_SyncMarks(a_targets);
        return;
    }

    switch (str_ww)
    {
        case #"death":
            if (isdefined(s_quest.var_40af6972))
            {
                DOTN_Obj(n_base + 5);
                a_targets[0] = s_quest.var_40af6972;
            }
            else if (!AE_EntFlag(s_quest, "river_styx_filled"))
            {
                DOTN_Obj(n_base + 2);
                a_targets[0] = struct::get("s_ww_death_drink", "targetname");
            }
            else
            {
                // real coins only
                n_held = 0;
                foreach (player in getplayers())
                {
                    if (!isdefined(player.a_b_coins))
                        continue;
                    foreach (b_coin in player.a_b_coins)
                    {
                        if ((isdefined(b_coin) && b_coin))
                            n_held++;
                    }
                }

                if (!isdefined(AE_AnyPlayerFlag(#"hash_8cdde8e6a8607f1")))
                {
                    DOTN_Obj(n_base + 3, n_held, 3);
                    a_targets[0] = struct::get("s_ww_death_drink", "targetname");
                }
                else if (n_held >= 3)
                {
                    DOTN_Obj(n_base + 4);
                    a_targets[0] = s_altar;
                }
                else
                {
                    DOTN_Obj(n_base + 3, n_held, 3);
                    if (isdefined(s_quest.var_18fd25ab))
                    {
                        foreach (s_coin in s_quest.var_18fd25ab)
                        {
                            if (isdefined(s_coin) && !(isdefined(s_coin.b_picked_up) && s_coin.b_picked_up))
                                a_targets[a_targets.size] = s_coin;
                        }
                    }
                }
            }
            break;

        case #"earth":
            n_placed = isdefined(s_quest.var_8baa00ae) ? s_quest.var_8baa00ae : 0;
            if (n_placed >= 3)
            {
                DOTN_Obj(n_base + 4);
                a_targets[0] = isdefined(s_quest.mdl_portal) ? s_quest.mdl_portal : s_altar;
            }
            else if (AE_AnyHasWeapon(array(level.var_3eccc872)))
            {
                DOTN_Obj(n_base + 3, n_placed, 3);
                a_targets[0] = s_altar;
            }
            else
            {
                DOTN_Obj(n_base + 2, n_placed, 3);
                foreach (s_tree in struct::get_array("s_ww_earth_tree", "targetname"))
                {
                    if (AE_EntFlag(s_tree, #"seedling_available"))
                    {
                        a_targets[a_targets.size] = s_tree;
                        continue;
                    }

                    // the tree's crystals to shoot
                    e_tree = getent(s_tree.script_noteworthy, "targetname");
                    if (isdefined(e_tree) && isdefined(e_tree.target) && (!isdefined(s_tree.var_c2f1923d) || s_tree.var_c2f1923d < 3))
                    {
                        foreach (e_pod in getentarray(e_tree.target, "targetname"))
                            a_targets[a_targets.size] = e_pod;
                    }
                }
            }
            break;

        case #"light":
            n_shrine = isdefined(s_quest.var_20a6106d) ? s_quest.var_20a6106d.size : 3;
            if (isdefined(AE_AnyPlayerFlag("carrying_light_energy")))
            {
                // melee the altar
                DOTN_Obj(n_base + 3, 3 - n_shrine, 3);
                a_targets[0] = s_altar;
            }
            else
            {
                b_lit = 0;
                foreach (s_brazier in struct::get_array("s_ww_light_source_brazier", "targetname"))
                {
                    if (AE_EntFlag(s_brazier, "light_source_brazier_lit"))
                    {
                        b_lit = 1;
                        a_targets[a_targets.size] = s_brazier;
                        continue;
                    }

                    // used up
                    b_used = isdefined(s_brazier.var_a7a96a2) && !isdefined(s_brazier.var_e5c25ff9);
                    e_mirror = getent(s_brazier.target, "targetname");
                    if (!b_used && isdefined(e_mirror))
                    {
                        // 5 steps per turn
                        n_turns = isdefined(e_mirror.n_index) ? (5 - e_mirror.n_index) % 5 : 0;
                        e_mirror.dotn_hint = n_turns > 0 ? 50100 + n_turns : 50020;
                        a_targets[a_targets.size] = e_mirror;
                    }
                }

                DOTN_Obj(b_lit ? n_base + 4 : n_base + 2, 3 - n_shrine, 3);
            }
            break;

        case #"air":
            n_feathers = isdefined(s_quest.var_267d1e6) ? s_quest.var_267d1e6 : 0;
            if (n_feathers >= 3)
            {
                DOTN_Obj(n_base + 3);
                a_targets[0] = s_altar;
            }
            else if (isdefined(level.ae_feather))
            {
                // shoot the feather
                DOTN_Obj(74, n_feathers, 3);
                a_targets[0] = level.ae_feather;
            }
            else
            {
                DOTN_Obj(n_base + 2, n_feathers, 3);
                foreach (s_arrow in array(level.var_46c8296a, level.var_d162b086, level.var_90ac03cc))
                {
                    if (isdefined(s_arrow) && (isdefined(s_arrow.var_688d8a36) && s_arrow.var_688d8a36))
                        a_targets[a_targets.size] = s_arrow;
                }
            }
            break;
    }

    DOTN_SyncMarks(a_targets);
}

AE_StageReflect()
{
    while (AE_Step(#"main_quest") == 1)
    {
        a_targets = [];
        if (DOTN_Flag(#"monument_changed") && isdefined(level.var_67c7040c))
            a_targets[0] = level.var_67c7040c;

        // where to stand
        a_targets[a_targets.size] = DOTN_PosOf(getent("vol_reflect", "targetname"));
        a_targets = AE_WithHand(a_targets, #"death");
        DOTN_Obj(40);
        DOTN_SyncMarks(a_targets);
        wait 0.5;
    }
}

AE_StageCogs()
{
    while (AE_Step(#"main_quest") == 2)
    {
        a_targets = [];
        n_done = isdefined(level.var_eb5ed779) ? level.var_eb5ed779.size : 0;
        if (n_done >= 3)
        {
            DOTN_Obj(43);
            if (isdefined(level.var_20622c6))
                a_targets[0] = level.var_20622c6;
        }
        else
        {
            b_gear = 0;
            a_broken = [];
            if (isdefined(level.ae_gears))
            {
                foreach (e_small in level.ae_gears)
                {
                    if (!isdefined(e_small))
                        continue;
                    a_broken[a_broken.size] = e_small;
                    if (!AE_EntFlag(e_small, #"gear_connected"))
                    {
                        a_targets[a_targets.size] = e_small;
                        b_gear = 1;
                    }
                }
            }

            // walls not shot open yet
            foreach (s_crack in struct::get_array(#"split_circle"))
            {
                b_open = 0;
                foreach (e_small in a_broken)
                {
                    if (distancesquared(e_small.origin, s_crack.origin) < 64 * 64)
                        b_open = 1;
                }

                if (!b_open)
                {
                    s_wall = isdefined(s_crack.script_string) ? struct::get(s_crack.script_string) : undefined;
                    a_targets[a_targets.size] = isdefined(s_wall) ? s_wall : s_crack;
                }
            }

            DOTN_Obj(b_gear ? 42 : 41, n_done, 3);
        }

        DOTN_SyncMarks(a_targets);
        wait 0.5;
    }
}

AE_ActiveRoots()
{
    a_out = [];
    s_prophecy = level.var_cc9c60d2;
    if (!isdefined(s_prophecy) || !isdefined(s_prophecy.a_mdl_targets))
        return a_out;

    foreach (str_difficulty, a_s_roots in s_prophecy.a_s_roots)
    {
        a_mdl = s_prophecy.a_mdl_targets[str_difficulty];
        if (!isdefined(a_mdl))
            continue;
        for (i = 0; i < a_s_roots.size; i++)
        {
            if (isdefined(a_s_roots[i]) && (isdefined(a_s_roots[i].var_24e08b15) && a_s_roots[i].var_24e08b15) && isdefined(a_mdl[i]))
                a_out[a_out.size] = a_mdl[i];
        }
    }

    return a_out;
}

// prophecy and light
AE_StageProphecyLight()
{
    level thread AE_SundialHelper();
    while (AE_Step(#"main_quest") == 3)
    {
        a_targets = [];
        n_prophecy = AE_Step(#"prophecy");
        n_light = AE_Step(#"light");
        s_prophecy = level.var_cc9c60d2;
        s_light = level.var_5299790a;

        if (n_prophecy >= 0 && n_prophecy < 99)
        {
            switch (n_prophecy)
            {
                case 0:
                    DOTN_Obj(44);
                    a_targets = AE_WithHand(AE_ActiveRoots(), #"earth");
                    break;
                case 1:
                    DOTN_Obj(45);
                    if (isdefined(s_prophecy) && isalive(s_prophecy.ai_gegenees))
                        a_targets[0] = s_prophecy.ai_gegenees;
                    break;
                case 2:
                    DOTN_Obj(46);
                    if (isdefined(s_prophecy))
                        a_targets[0] = s_prophecy.var_eb37cc87;
                    break;
                case 3:
                    DOTN_Obj(47);
                    a_targets[0] = struct::get(#"hash_1deabdaf47d6a78");
                    break;
                case 4:
                    DOTN_Obj(48);
                    s_dial = struct::get(#"hash_1deabdaf47d6a78");
                    if (isdefined(s_dial))
                    {
                        a_targets[0] = s_dial;
                        level.ae_sundial = s_dial;
                    }
                    a_targets = arraycombine(a_targets, AE_ElectricCatalysts(), 0, 0);
                    break;
            }
        }
        else if (n_light >= 0 && n_light < 99)
        {
            switch (n_light)
            {
                case 0:
                    DOTN_Obj(50);
                    a_targets = AE_Alive(getaiarchetypearray(#"gegenees"));
                    a_targets[a_targets.size] = struct::get(#"hash_2419db3559d2bbcb");
                    break;
                case 1:
                    DOTN_Obj(51);
                    a_targets[0] = struct::get(#"hash_6812ea5a7f9fdf21");
                    break;
                case 2:
                    DOTN_Obj(52);
                    a_targets[0] = struct::get(#"hash_68e5680a6c84cf71");
                    break;
                case 3:
                    if (isdefined(s_light) && isdefined(s_light.var_24a1abd7))
                    {
                        DOTN_Obj(54);
                        foreach (ai in getaiarchetypearray(#"skeleton"))
                        {
                            if (isalive(ai) && isdefined(ai.var_67faa700))
                                a_targets[a_targets.size] = ai;
                        }
                    }
                    else
                    {
                        DOTN_Obj(53);
                        a_targets[0] = struct::get(#"hash_56ba037bba790648");
                        a_targets = AE_WithHand(a_targets, #"light");
                    }
                    break;
                case 4:
                    DOTN_Obj(55);
                    a_targets[0] = struct::get(#"hash_1ab7c0d94efd8f5b");
                    break;
                case 5:
                    DOTN_Obj(56);
                    a_targets[0] = struct::get(#"hash_56ba037bba790648");
                    break;
            }
        }

        DOTN_SyncMarks(a_targets);
        wait 0.5;
    }

    level notify(#"ae_sundial_done");
}

AE_ElectricCatalysts()
{
    a_out = [];
    foreach (ai in getaiarchetypearray(#"catalyst"))
    {
        if (isalive(ai) && ai.var_9fde8624 === #"catalyst_electric")
            a_out[a_out.size] = ai;
    }

    return a_out;
}

// sundial
AE_SundialHelper()
{
    level endon(#"end_game", #"ae_sundial_done");
    while (true)
    {
        waitframe(1);
        s_prophecy = level.var_cc9c60d2;
        s_dial = level.ae_sundial;
        if (!isdefined(s_prophecy) || !isdefined(s_dial) || !isdefined(s_dial.dotn_mdl))
            continue;

        n_hint = 50000;
        if ((isdefined(s_prophecy.var_3dd6bbe9) && s_prophecy.var_3dd6bbe9) && (isdefined(s_prophecy.var_4bd614ab) && s_prophecy.var_4bd614ab))
            n_hint = 50001;

        // new marker needs the hint
        if (s_dial.ae_hint_mdl !== s_dial.dotn_mdl)
        {
            s_dial.ae_hint_mdl = s_dial.dotn_mdl;
            s_dial.ae_hint_now = undefined;
        }

        if (s_dial.ae_hint_now !== n_hint)
        {
            s_dial.ae_hint_now = n_hint;
            s_dial.dotn_mdl directed_update_objective(n_hint);
        }
    }
}

AE_StagePlay()
{
    while (AE_Step(#"main_quest") == 4)
    {
        a_targets = [];
        s_play = level.var_28dcf408;
        if (isdefined(s_play) && isdefined(s_play.a_e_participants) && level flag::get("hold_round_end"))
        {
            // trial running: each player's current mark
            DOTN_Obj(58);
            foreach (player in getplayers())
            {
                if (isdefined(player.ae_spot))
                    a_targets[a_targets.size] = player.ae_spot;
            }
        }
        else if (isdefined(s_play))
        {
            DOTN_Obj(57);
            a_hint = [];
            a_hint[#"death"] = 50010;
            a_hint[#"earth"] = 50011;
            a_hint[#"light"] = 50012;
            a_hint[#"air"] = 50013;
            foreach (str_ww in array(#"death", #"earth", #"light", #"air"))
            {
                s_spot = s_play.a_s_spotlights[str_ww];
                if (isdefined(s_spot))
                {
                    s_spot.dotn_hint = a_hint[str_ww];
                    a_targets[a_targets.size] = s_spot;
                }
            }
        }

        DOTN_SyncMarks(a_targets);
        wait 0.5;
    }
}

AE_StageBlood()
{
    while (AE_Step(#"main_quest") == 5)
    {
        a_targets = [];
        s_blood = level.var_d16c3b5;
        if (isdefined(s_blood) && isdefined(s_blood.var_8cdb3dc1) && isdefined(s_blood.var_27dc3a2f))
        {
            // only the next rune
            v_next = s_blood.var_8cdb3dc1[s_blood.var_27dc3a2f];
            if (isdefined(v_next))
            {
                if (!isdefined(level.ae_blood_next) || level.ae_blood_next.origin != v_next)
                {
                    level.ae_blood_next = spawnstruct();
                    level.ae_blood_next.origin = v_next;
                    level.ae_blood_next.dotn_offset = (0, 0, 0);
                }
                a_targets[0] = level.ae_blood_next;
            }
            DOTN_Obj(59, s_blood.var_27dc3a2f, 6);
        }
        else
        {
            DOTN_Obj(59, 0, 6);
        }

        DOTN_SyncMarks(a_targets);
        wait 0.25;
    }
}

AE_StageDoor()
{
    while (AE_Step(#"main_quest") == 6)
    {
        DOTN_Obj(60);
        DOTN_SyncMarks(array(struct::get(#"hash_4054acecbf766067")));
        wait 0.5;
    }
}

AE_StageBallista()
{
    while (AE_Step(#"main_quest") >= 7 && AE_Step(#"main_quest") <= 11)
    {
        a_targets = [];
        s_cleanse = level.var_29e8cce2;
        switch (AE_Step(#"main_quest"))
        {
            case 7:
                DOTN_Obj(61);
                break;
            case 8:
                // build the strike first
                a_craft = AE_StrikeCraftTargets();
                if (isdefined(a_craft))
                {
                    a_targets = a_craft;
                    break;
                }
                DOTN_Obj(63);
                if (isdefined(s_cleanse) && isdefined(s_cleanse.var_740e1e0e))
                    a_targets[0] = s_cleanse.var_740e1e0e;
                break;
            case 9:
                DOTN_Obj(64);
                if (isdefined(s_cleanse) && isdefined(s_cleanse.var_19a09d0c))
                    a_targets[0] = s_cleanse.var_19a09d0c;
                a_targets = AE_WithHand(a_targets, #"air");
                break;
            case 10:
                b_ready = 0;
                foreach (player in getplayers())
                {
                    if ((isdefined(player.var_b0cde18d) && player.var_b0cde18d))
                        b_ready = 1;
                }

                if (b_ready)
                {
                    // ballista
                    DOTN_Obj(66);
                    if (isdefined(s_cleanse) && isdefined(s_cleanse.var_19a09d0c))
                        a_targets[a_targets.size] = s_cleanse.var_19a09d0c;
                    s_stand = struct::get(#"hash_3e111145a5afc255");
                    if (isdefined(s_stand))
                        a_targets[a_targets.size] = s_stand;
                }
                else if (AE_AnyLitSpear())
                {
                    // venom trap
                    t_trap = getent("venom_spray", "script_noteworthy");
                    if (isdefined(t_trap) && isdefined(t_trap.var_67dd3af6) && t_trap.var_67dd3af6)
                    {
                        DOTN_Obj(75);
                        a_targets[0] = DOTN_PosOf(t_trap);
                    }
                    else
                    {
                        DOTN_Obj(65);
                        if (isdefined(t_trap) && isdefined(t_trap._trap_switches) && t_trap._trap_switches.size > 0)
                        {
                            foreach (e_switch in t_trap._trap_switches)
                                a_targets[a_targets.size] = e_switch;
                        }
                        else if (isdefined(t_trap) && isdefined(t_trap._trap_use_trigs))
                        {
                            foreach (t_use in t_trap._trap_use_trigs)
                                a_targets[a_targets.size] = DOTN_PosOf(t_use);
                        }
                    }
                }
                else
                {
                    DOTN_Obj(13);
                    a_targets[0] = struct::get(#"hash_11e79ab8fb768baa");
                }
                break;
            case 11:
                DOTN_Obj(67);
                a_targets[0] = struct::get(#"hash_5112e768ad998b70");
                break;
        }

        DOTN_SyncMarks(a_targets);
        wait 0.5;
    }
}

AE_StageBoss()
{
    while (!DOTN_Flag(#"boss_battle_complete") && !DOTN_Flag(#"hash_1c0b421abe38d4e0"))
    {
        a_targets = [];

        // perseus key
        if (isdefined(level.var_92830991) || isdefined(level.ae_key_seen))
        {
            level.ae_key_seen = 1;
            DOTN_Obj(999);
            if (isdefined(level.var_92830991))
                a_targets[0] = level.var_92830991;
        }
        else
        {
            // pegasus done
            if (DOTN_Flag(#"hash_7be183aa6a4cbe7") || (isdefined(level.s_boss_battle) && level.s_boss_battle.n_stage === 3))
                level.ae_pegasus_done = 1;

            if (!DOTN_Flag(#"hash_315fae99adaebfb4") && !isdefined(level.ae_pegasus_done))
                DOTN_Obj(76);
            else if (!isdefined(level.ae_pegasus_done))
                DOTN_Obj(68);
            else
                DOTN_Obj(69);
        }

        DOTN_SyncMarks(a_targets);
        wait 0.5;
    }
}

// hands per stage
AE_SkipHands(n_stage)
{
    a_need = [];
    if (n_stage == 2 || n_stage == 3)
        a_need = array(#"death");
    else if (n_stage == 4)
        a_need = array(#"earth", #"light");
    else if (n_stage == 5 || n_stage == 6)
        a_need = array(#"death", #"earth", #"light", #"air");
    else if (n_stage == 7)
        a_need = array(#"air");

    if (!isdefined(level.ae_hand_done))
        level.ae_hand_done = [];
    if (n_stage >= 2)
        level.ae_hand_done[#"death"] = 1;
    if (n_stage >= 4)
    {
        level.ae_hand_done[#"earth"] = 1;
        level.ae_hand_done[#"light"] = 1;
    }
    if (n_stage >= 5)
        level.ae_hand_done[#"air"] = 1;

    a_players = getplayers();
    if (a_need.size == 0 || a_players.size == 0)
        return;

    // two hands each
    a_give = [];
    for (i = 0; i < a_need.size && i < a_players.size * 2; i++)
    {
        n_player = i % a_players.size;
        if (!isdefined(a_give[n_player]))
            a_give[n_player] = [];
        a_give[n_player][a_give[n_player].size] = a_need[i];
    }

    foreach (n_player, a_hands in a_give)
    {
        player = a_players[n_player];
        if (a_hands.size > 1)
        {
            foreach (w_weapon in player getweaponslistprimaries())
                player zm_weapons::weapon_take(w_weapon);
        }

        foreach (str_ww in a_hands)
            DIR_Give(player, AE_HandRedeemed(str_ww)[0]);
    }
}

AE_Skip(n_stage)
{
    if (n_stage <= 0)
        return;

    ShieldLog("[directed] AE skipping to stage " + n_stage);
    DOTN_Print("^3Directed Mode: skipping ahead, please wait...");

    // power, Pack-a-Punch, shield, Oracle
    level flag::set("power_on");
    level flag::set(#"pap_quest_completed");
    level flag::set(#"zm_red_fasttravel_open");
    level flag::set("fl_oracle_unlocked");

    w_shield = getweapon(#"zhield_zpear_dw");
    foreach (player in getplayers())
        DIR_Give(player, w_shield);
    str_bp = AE_BlueprintFor(w_shield);
    if (isdefined(str_bp))
        level.dotn_bp_done[level.dotn_bp_done.size] = str_bp;

    AE_SkipHands(n_stage);

    if (n_stage >= 7)
    {
        w_strike = getweapon(#"thunderstorm");
        foreach (player in getplayers())
            DIR_Give(player, w_strike);
        str_bp = AE_StrikeBlueprint();
        if (isdefined(str_bp))
            level.dotn_bp_done[level.dotn_bp_done.size] = str_bp;
    }

    a_steps = array(0, 0, 1, 2, 3, 4, 5, 8, 11);
    DIR_EndSteps(#"main_quest", a_steps[n_stage]);
    DOTN_Print("^3Directed Mode: skip done.");
}

AEDirectedMode()
{
    level thread DOTN_BlueprintWatcher();

    wait 1;
    Directed_WaitForSave();

    level thread Directed_SetRoundCap(4);
    AE_StagePower();

    level thread Directed_SetRoundCap(7);
    AE_StagePAP();
    AE_StageShield();

    level thread Directed_SetRoundCap(10);
    AE_StageOracle();
    AE_StageOil();
    AE_StageHand(#"death");
    AE_StageReflect();
    AE_StageCogs();

    level thread Directed_SetRoundCap(12);
    AE_StageHand(#"earth");
    AE_StageHand(#"light");

    level thread Directed_SetRoundCap(16);
    AE_StageProphecyLight();

    level thread Directed_SetRoundCap(18);
    AE_StageHand(#"air");
    AE_StagePlay();
    AE_StageBlood();
    AE_StageDoor();

    level thread Directed_SetRoundCap(20);
    AE_StageBlueprint(getweapon(#"thunderstorm"), 70, 71, AE_StrikeBlueprint());
    AE_StageBallista();

    level thread Directed_SetRoundCap(25);
    AE_StageBoss();

    DOTN_SyncMarks([]);
    if (level.dotn_obj !== 999)
        level thread Directed_SetObjective(999);
    level thread Directed_Change_GameOver_Screen();
}
