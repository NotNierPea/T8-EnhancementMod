UnlimitedAttachmentsInit()
{
    level.enh_armory_attachments = ShieldFromJson("EnhArmoryAttachments");
    if (!isdefined(level.enh_armory_attachments))
    {
        ShieldLog("^3Unlimited Attachments: Host EnhArmoryAttachments.json not found yet (per-player sync still active).");
    }

    zm::register_actor_damage_callback(&enh_overflow_actor_damage_callback);
    callback::on_spawned(&enh_stalker_player_loop);
    callback::on_connect(&enh_att_sync_on_connect);
    callback::on_spawned(&enh_att_sync_on_spawned);
    level thread enh_att_sync_post_blackscreen();

    ShieldLog("^2Unlimited Attachments Loaded (Per-Player Enabled)!");
}

// MUST match ENH_SYNC_WEAPONS in Lua/In-Game Side/Utils and Fixes/Utils.Lua
enh_get_sync_weapon_list()
{
    return array(
        #"ar_accurate_t8",
        #"ar_an94_t8",
        #"ar_damage_t8",
        #"ar_doublebarrel_t8",
        #"ar_fastfire_t8",
        #"ar_galil_t8",
        #"ar_modular_t8",
        #"ar_peacekeeper_t8",
        #"ar_standard_t8",
        #"ar_stealth_t8",
        #"tr_damageburst_t8",
        #"tr_flechette_t8",
        #"tr_longburst_t8",
        #"tr_midburst_t8",
        #"tr_powersemi_t8",
        #"sniper_damagesemi_t8",
        #"sniper_fastrechamber_t8",
        #"sniper_locus_t8",
        #"sniper_mini14_t8",
        #"sniper_powerbolt_t8",
        #"sniper_powersemi_t8",
        #"sniper_quickscope_t8",
        #"lmg_heavy_t8",
        #"lmg_spray_t8",
        #"lmg_standard_t8",
        #"lmg_stealth_t8",
        #"smg_accurate_t8",
        #"smg_capacity_t8",
        #"smg_fastburst_t8",
        #"smg_fastfire_t8",
        #"smg_folding_t8",
        #"smg_handling_t8",
        #"smg_minigun_t8",
        #"smg_standard_t8",
        #"smg_vmp_t8",
        #"shotgun_fullauto_t8",
        #"shotgun_precision_t8",
        #"shotgun_pump_t8",
        #"shotgun_semiauto_t8",
        #"pistol_burst_t8",
        #"pistol_fullauto_t8",
        #"pistol_revolver_t8",
        #"pistol_standard_t8",
        #"launcher_standard_t8",
        #"special_ballisticknife_t8_dw",
        #"special_crossbow_t8"
    );
}

// MUST match ENH_SYNC_ATTS in Lua/In-Game Side/Utils and Fixes/Utils.Lua
enh_get_sync_att_list()
{
    return array(
        "reflex", "elo", "holo", "acog", "ir", "nvir", "dualoptic", "recon",
        "compactscope", "pistolscope", "is", "vzoom", "reddot", "dynzoom", "quickdraw", "quickdraw2",
        "grip", "grip2", "stalker", "stalker2", "steadyaim", "steadyaim2", "swayreduc", "hipgrip",
        "damage", "damage2", "fmj", "fmj2", "extbarrel", "extbarrel2", "suppressed", "extclip",
        "extclip2", "mixclip", "fastreload", "fastreload2", "speedreloader", "adsreload", "rf", "uber",
        "dw", "supply", "barrelchoke", "extrapellets", "holdbreath", "custom1", "custom2", "tacknife",
        "fastlock", "rocketcache", "high_explosive", "highexplosive", "lockon", "bayonet", "gl", "mk",
        "mms", "rangefinder", "sf", "stackfire", "longbarrel", "extra_blades", "gas_powered", "titaniumbolt",
        "sprintout", "sprintout2", "extmags", "fastmags", "heavybarrel", "thermal", "suppressor", "rapidfire"
    );
}

enh_on_client_att_start()
{
    self.enh_sync_att_chunks = [];
    self.enh_sync_att_empty = [];
    self.enh_sync_cur_weapon = undefined;
}

enh_on_client_att_select_weapon(w_idx)
{
    if (w_idx < 0 || w_idx >= 46)
    {
        self.enh_sync_cur_weapon = undefined;
        return;
    }

    self.enh_sync_cur_weapon = w_idx;
}

enh_on_client_att_chunk(chunk_idx, mask9)
{
    if (!isdefined(self.enh_sync_cur_weapon))
        return;
    if (chunk_idx < 0 || chunk_idx >= 8)
        return;

    if (!isdefined(self.enh_sync_att_chunks))
        self.enh_sync_att_chunks = [];

    w_idx = self.enh_sync_cur_weapon;
    if (!isdefined(self.enh_sync_att_chunks[w_idx]))
        self.enh_sync_att_chunks[w_idx] = [];

    self.enh_sync_att_chunks[w_idx][chunk_idx] = mask9;
}

enh_on_client_att_empty(w_idx)
{
    if (!isdefined(self.enh_sync_att_empty))
        self.enh_sync_att_empty = [];

    if (w_idx < 0 || w_idx >= 46)
        return;

    self.enh_sync_att_empty[w_idx] = true;
}

enh_on_client_att_done()
{
    self endon(#"disconnect");

    weapons_list = enh_get_sync_weapon_list();
    atts_list = enh_get_sync_att_list();
    map = [];

    for (w_idx = 0; w_idx < weapons_list.size; w_idx++)
    {
        w_hash = weapons_list[w_idx];

        if (isdefined(self.enh_sync_att_empty) && isdefined(self.enh_sync_att_empty[w_idx]) && self.enh_sync_att_empty[w_idx])
        {
            map[w_hash] = "empty";
            continue;
        }

        if (!isdefined(self.enh_sync_att_chunks) || !isdefined(self.enh_sync_att_chunks[w_idx]))
            continue;

        chunks = self.enh_sync_att_chunks[w_idx];
        csv = "";
        for (c = 0; c < 8; c++)
        {
            if (!isdefined(chunks[c]) || chunks[c] == 0)
                continue;
            m = chunks[c];
            base_bit = c * 9;
            for (b = 0; b < 9; b++)
            {
                if ((m & (1 << b)) != 0)
                {
                    a_idx = base_bit + b;
                    if (a_idx < atts_list.size)
                    {
                        if (csv != "")
                            csv += ",";
                        csv += atts_list[a_idx];
                    }
                }
            }
        }

        if (csv != "")
            map[w_hash] = csv;
    }

    self.enh_armory_attachments = map;
    self enh_apply_synced_attachments_to_held_weapons();
}

enh_apply_synced_attachments_to_held_weapons()
{
    self endon(#"disconnect", #"death");

    if (!self EnhPlayerHasAttachmentsLimit())
        return;

    while (!isalive(self) || self laststand::player_is_in_laststand())
        wait 0.25;

    primaries = self getweaponslistprimaries();
    if (!isdefined(primaries) || primaries.size == 0)
        return;

    curr = self getcurrentweapon();

    foreach (w in primaries)
    {
        if (!isdefined(w) || w == level.weaponnone)
            continue;
        if (zm_loadout::is_hero_weapon(w) || zm_equipment::is_equipment(w))
            continue;

        custom_w = self enh_build_custom_weapon(w);
        if (!isdefined(custom_w) || custom_w == w)
            continue;

        was_curr = (curr == w);
        old_clip = self getweaponammoclip(w);
        old_stock = self getweaponammostock(w);
        opts = self getweaponoptions(w);

        self takeweapon(w);
        self giveweapon(custom_w, opts);

        if (self hasweapon(custom_w))
        {
            new_clip = self getweaponammoclip(custom_w);
            new_stock = self getweaponammostock(custom_w);
            if (old_clip > 0 && old_clip < new_clip)
                self setweaponammoclip(custom_w, old_clip);
            if (old_stock >= 0 && old_stock < new_stock)
                self setweaponammostock(custom_w, old_stock);

            if (isdefined(self.enh_overflow_attachments) && isdefined(self.enh_overflow_attachments[custom_w]) && isinarray(self.enh_overflow_attachments[custom_w], "supply"))
            {
                st = self getweaponammostock(custom_w);
                if (st > 0)
                    self setweaponammostock(custom_w, int(st * 1.25));
            }

            if (was_curr)
                self switchtoweaponimmediate(custom_w);
        }
    }
}

enh_get_overflow_priority(att)
{
    switch (att)
    {
        case "stalker":
        case "stalker2":
            return 5;
        case "fmj":
        case "fmj2":
            return 4;
        case "damage":
        case "damage2":
            return 3;
        case "extbarrel":
        case "extbarrel2":
            return 2;
        case "supply":
            return 1;
        default:
            return 0;
    }
}

enh_is_dw_incompatible(att)
{
    switch (att)
    {
        case "acog":
        case "damage":
        case "dualoptic":
        case "dynzoom":
        case "elo":
        case "extbarrel":
        case "fastreload2":
        case "fmj":
        case "gl":
        case "grip":
        case "holo":
        case "ir":
        case "is":
        case "mk":
        case "mms":
        case "quickdraw":
        case "rangefinder":
        case "reddot":
        case "reflex":
        case "rf":
        case "sf":
        case "stackfire":
        case "stalker":
        case "stalker2":
        case "steadyaim":
        case "swayreduc":
        case "tacknife":
        case "vzoom":
            return true;
        default:
            return false;
    }
}

enh_split_attachments(weapon, all_atts)
{
    valid = [];
    has_supported = isdefined(weapon.supportedattachments) && isarray(weapon.supportedattachments) && weapon.supportedattachments.size > 0;

    foreach (att in all_atts)
    {
        if (!isdefined(att) || att == "" || att == "none" || att == "null")
            continue;
        if (isinarray(valid, att))
            continue;
        if (has_supported && !isinarray(weapon.supportedattachments, att))
            continue;
        valid[valid.size] = att;
    }

    // Respect Dual Wield (dw) mutual exclusions from attachmenttable.csv
    if (isinarray(valid, "dw"))
    {
        filtered = [];
        foreach (att in valid)
        {
            if (att == "dw" || !enh_is_dw_incompatible(att))
                filtered[filtered.size] = att;
        }
        valid = filtered;
    }

    priority_real = [];
    candidates = [];

    foreach (att in valid)
    {
        if (enh_get_overflow_priority(att) > 0)
            candidates[candidates.size] = att;
        else
            priority_real[priority_real.size] = att;
    }

    // Sort candidates ascending by overflow priority so lower-priority items stay in real slots
    // and highest-priority (cleanest to emulate in GSC) spill into overflow first
    for (i = 0; i < candidates.size; i++)
    {
        for (j = i + 1; j < candidates.size; j++)
        {
            if (enh_get_overflow_priority(candidates[j]) < enh_get_overflow_priority(candidates[i]))
            {
                tmp = candidates[i];
                candidates[i] = candidates[j];
                candidates[j] = tmp;
            }
        }
    }

    real_atts = [];
    overflow_atts = [];

    foreach (att in priority_real)
    {
        if (real_atts.size < 8)
            real_atts[real_atts.size] = att;
        else
            overflow_atts[overflow_atts.size] = att;
    }

    foreach (att in candidates)
    {
        if (real_atts.size < 8)
            real_atts[real_atts.size] = att;
        else
            overflow_atts[overflow_atts.size] = att;
    }

    result = spawnstruct();
    result.real = real_atts;
    result.overflow = overflow_atts;
    return result;
}

enh_get_saved_csv_for_weapon(weapon)
{
    if (!self EnhPlayerHasAttachmentsLimit())
        return undefined;
    if (!isdefined(weapon))
        return undefined;

    att_table = undefined;
    if (self IsHost())
    {
        att_table = isdefined(level.enh_armory_attachments) ? level.enh_armory_attachments : self.enh_armory_attachments;
    }
    else
    {
        att_table = self.enh_armory_attachments;
    }

    if (!isdefined(att_table))
        return undefined;

    w_root = zm_weapons::function_386dacbc(weapon);
    base_w = zm_weapons::is_weapon_upgraded(w_root) ? zm_weapons::get_base_weapon(w_root) : w_root;

    csv = undefined;
    if (isdefined(base_w) && isdefined(base_w.name) && isdefined(att_table[base_w.name]))
        csv = att_table[base_w.name];
    else if (isdefined(w_root) && isdefined(w_root.name) && isdefined(att_table[w_root.name]))
        csv = att_table[w_root.name];

    if (!isdefined(csv) || csv == "")
        return undefined;

    return csv;
}

enh_build_custom_weapon(weapon)
{
    csv = self enh_get_saved_csv_for_weapon(weapon);
    if (!isdefined(csv))
        return undefined;

    w_root = zm_weapons::function_386dacbc(weapon);

    if (!isdefined(self.enh_overflow_attachments))
        self.enh_overflow_attachments = [];

    if (csv == "empty")
    {
        self.enh_overflow_attachments[w_root] = undefined;
        return getweapon(weapon.name);
    }

    all_atts = strtok(csv, ",");
    split = enh_split_attachments(weapon, all_atts);

    custom_w = (split.real.size > 0) ? getweapon(weapon.name, split.real) : getweapon(weapon.name);
    if (!isdefined(custom_w) || custom_w == level.weaponnone)
        return undefined;

    // Handle Dual Wield weapon variant swap (e.g. Saug 9mm / Ballistic Knife)
    if (weaponhasattachment(custom_w, "dw") && isdefined(level.var_5a069e6) && isdefined(level.var_5a069e6[custom_w.rootweapon]))
    {
        dw_base = level.var_5a069e6[custom_w.rootweapon];
        dw_w = (split.real.size > 0) ? getweapon(dw_base.name, split.real) : dw_base;
        if (isdefined(dw_w) && dw_w != level.weaponnone)
            custom_w = dw_w;
    }

    if (split.overflow.size > 0)
    {
        self.enh_overflow_attachments[custom_w] = split.overflow;
        self.enh_overflow_attachments[w_root] = split.overflow;
    }
    else
    {
        self.enh_overflow_attachments[custom_w] = undefined;
        self.enh_overflow_attachments[w_root] = undefined;
    }

    return custom_w;
}

detour zm_weapons<scripts\zm_common\zm_weapons.gsc>::give_build_kit_weapon(weapon, var_51ec4e93, var_bd5d43c6, b_switch_weapon = 1)
{
    custom_w = self enh_build_custom_weapon(weapon);
    if (!isdefined(custom_w))
    {
        return [[ @zm_weapons<scripts\zm_common\zm_weapons.gsc>::give_build_kit_weapon ]](weapon, var_51ec4e93, var_bd5d43c6, b_switch_weapon);
    }

    if (isdefined(var_51ec4e93))
    {
        n_camo = var_51ec4e93;
    }
    else
    {
        n_camo = self zm_camos::function_79be4786(weapon);
    }

    if (zm_weapons::is_weapon_upgraded(weapon))
    {
        level notify(#"hash_6dead3931d3e708a", { #player:self, #weapon:weapon });

        if (!isdefined(n_camo))
        {
            n_camo = self zm_camos::function_4f727cf5(weapon);
        }
    }

    w_root = zm_weapons::function_386dacbc(custom_w);
    weapon_options = self getbuildkitweaponoptions(w_root, n_camo, var_bd5d43c6);

    if (!(isdefined(b_switch_weapon) && b_switch_weapon))
    {
        self.var_57c1d146[custom_w] = 1;
    }

    self giveweapon(custom_w, weapon_options);

    if (!self hasweapon(custom_w))
    {
        return custom_w;
    }

    // Apply charm & death effect from build kit if present
    var_35dbd2be = self function_9826b353(w_root);
    if (isdefined(var_35dbd2be) && var_35dbd2be >= 0)
    {
        self function_3fb8b14(custom_w, var_35dbd2be);
    }

    var_502dadb4 = self function_74829bcf(w_root);
    if (isdefined(var_502dadb4) && var_502dadb4 >= 0)
    {
        self function_a85d2581(custom_w, var_502dadb4);
    }

    // Emulate overflow "supply" (Bandolier / extra reserve ammo)
    if (isdefined(self.enh_overflow_attachments) && isdefined(self.enh_overflow_attachments[custom_w]) && isinarray(self.enh_overflow_attachments[custom_w], "supply"))
    {
        stock = self getweaponammostock(custom_w);
        if (stock > 0)
        {
            self setweaponammostock(custom_w, int(stock * 1.25));
        }
    }

    return custom_w;
}

detour zm_weapons<scripts\zm_common\zm_weapons.gsc>::has_weapon_or_attachments(weapon)
{
    if ([[ @zm_weapons<scripts\zm_common\zm_weapons.gsc>::has_weapon_or_attachments ]](weapon))
        return true;

    if (self EnhPlayerHasAttachmentsLimit() && isdefined(weapon))
    {
        target_root = zm_weapons::function_386dacbc(zm_weapons::get_nonalternate_weapon(weapon));
        weapons = self getweaponslist(1);
        foreach (w in weapons)
        {
            if (zm_weapons::function_386dacbc(zm_weapons::get_nonalternate_weapon(w)) == target_root)
                return true;
        }
    }

    return false;
}

detour zm_weapons<scripts\zm_common\zm_weapons.gsc>::get_weapon_with_attachments(weapon)
{
    if (self EnhPlayerHasAttachmentsLimit() && isdefined(weapon))
    {
        target_root = zm_weapons::function_386dacbc(zm_weapons::get_nonalternate_weapon(weapon));
        weapons = self getweaponslist(1);
        foreach (w in weapons)
        {
            if (zm_weapons::function_386dacbc(zm_weapons::get_nonalternate_weapon(w)) == target_root)
                return w;
        }
    }

    return [[ @zm_weapons<scripts\zm_common\zm_weapons.gsc>::get_weapon_with_attachments ]](weapon);
}

enh_get_player_overflow_for_weapon(player, weapon)
{
    if (!isdefined(player) || !isdefined(weapon) || !isdefined(player.enh_overflow_attachments))
        return undefined;

    if (isdefined(player.enh_overflow_attachments[weapon]))
        return player.enh_overflow_attachments[weapon];

    w_root = zm_weapons::function_386dacbc(zm_weapons::get_nonalternate_weapon(weapon));
    if (isdefined(player.enh_overflow_attachments[w_root]))
        return player.enh_overflow_attachments[w_root];

    return undefined;
}

enh_is_armored_or_heavy_ai(ai)
{
    if (!isdefined(ai))
        return false;
    if (ai.zm_ai_category === #"heavy" || ai.zm_ai_category === #"miniboss" || ai.zm_ai_category === #"boss")
        return true;
    if (isdefined(ai.armor) && ai.armor > 0)
        return true;
    if (isdefined(ai.archetype))
    {
        switch (ai.archetype)
        {
            case #"brutus":
            case #"gladiator":
            case #"blight_father":
            case #"stoker":
            case #"gegenees":
            case #"werewolf":
                return true;
        }
    }
    return false;
}

enh_overflow_actor_damage_callback(inflictor, attacker, damage, flags, meansofdeath, weapon, vpoint, vdir, shitloc, psoffsettime, boneindex, surfacetype)
{
    if (!isdefined(attacker) || !isplayer(attacker) || !isdefined(weapon))
        return damage;
    if (isdefined(meansofdeath) && meansofdeath == "MOD_MELEE")
        return damage;

    overflow = enh_get_player_overflow_for_weapon(attacker, weapon);
    if (!isdefined(overflow) || overflow.size == 0)
        return damage;

    is_head = isdefined(meansofdeath) && self zm_utility::is_headshot(weapon, shitloc, meansofdeath);
    is_upper = isdefined(shitloc) && (shitloc == "torso_upper" || shitloc == "neck");

    if (isinarray(overflow, "damage") && is_head)
    {
        damage = damage * 1.35;
    }

    if (isinarray(overflow, "damage2") && (is_head || is_upper))
    {
        damage = damage * 1.35;
    }

    if (enh_is_armored_or_heavy_ai(self))
    {
        if (isinarray(overflow, "fmj"))
            damage = damage * 1.35;
        if (isinarray(overflow, "fmj2"))
            damage = damage * 1.5;
    }

    if (distancesquared(attacker.origin, self.origin) > 360000)
    {
        if (isinarray(overflow, "extbarrel"))
            damage = damage * 1.2;
        if (isinarray(overflow, "extbarrel2"))
            damage = damage * 1.25;
    }

    return int(damage);
}

enh_stalker_player_loop()
{
    self endon(#"disconnect", #"death");

    self.enh_stalker_active = false;
    self.enh_stalker_scale = undefined;

    while (true)
    {
        wait 0.1;

        if (!isdefined(self.enh_overflow_attachments))
            continue;

        w = self getcurrentweapon();
        overflow = enh_get_player_overflow_for_weapon(self, w);

        if (self playerads() > 0.5 && isdefined(overflow) && (isinarray(overflow, "stalker2") || isinarray(overflow, "stalker")))
        {
            scale = isinarray(overflow, "stalker2") ? 1.25 : 1.15;
            if (!self.enh_stalker_active || self.enh_stalker_scale !== scale)
            {
                self setmovespeedscale(scale);
                self.enh_stalker_active = true;
                self.enh_stalker_scale = scale;
            }
        }
        else if (self.enh_stalker_active)
        {
            self setmovespeedscale(1.0);
            self.enh_stalker_active = false;
            self.enh_stalker_scale = undefined;
        }
    }
}

EnhPlayerHasAttachmentsLimit()
{
    if (isdefined(self.enh_att_limit))
        return (self.enh_att_limit != 0);
    return (GetDvarInt(#"shield_enh_AttachmentsLimit", 0) != 0);
}

enh_att_sync_on_connect()
{
    if (isbot(self))
        return;

    if (!isdefined(self.enh_att_sync_cb_reg))
    {
        self.enh_att_sync_cb_reg = true;
        self callback::function_d8abfc3d(#"menu_response", &enh_att_try_sync);
    }
}

enh_att_sync_on_spawned()
{
    if (isbot(self))
        return;

    if (!isdefined(self.enh_att_sync_cb_reg))
    {
        self.enh_att_sync_cb_reg = true;
        self callback::function_d8abfc3d(#"menu_response", &enh_att_try_sync);
    }

    self thread enh_att_request_sync_delayed();
}

enh_att_request_sync_delayed()
{
    self notify(#"enh_att_req_sync_delayed");
    self endon(#"enh_att_req_sync_delayed", #"disconnect");
    level endon(#"end_game", #"game_ended");

    wait 0.5;
    if (!level flag::get("initial_blackscreen_passed"))
    {
        level flag::wait_till("initial_blackscreen_passed");
        wait 0.25;
    }

    self LUINotifyEvent(#"notify_boss_ui", 1, 101);
}

enh_att_sync_post_blackscreen()
{
    level endon(#"end_game", #"game_ended");

    level flag::wait_till("all_players_spawned");
    level flag::wait_till("initial_blackscreen_passed");
    wait 0.5;

    if (!isdefined(level.players))
        return;

    foreach (player in level.players)
    {
        if (!isdefined(player) || isbot(player))
            continue;

        if (!isdefined(player.enh_att_sync_cb_reg))
        {
            player.enh_att_sync_cb_reg = true;
            player callback::function_d8abfc3d(#"menu_response", &enh_att_try_sync);
        }

        player LUINotifyEvent(#"notify_boss_ui", 1, 101);
    }
}

enh_att_try_sync(params)
{
    if (!isdefined(params) || params.menu != #"shield_enh_menu")
        return;
    if (params.response !== #"blah")
        return;
    if (!isdefined(params.intpayload) || params.intpayload < 4000 || params.intpayload > 9095)
        return;

    p = params.intpayload;

    if (p == 4000)
    {
        self.enh_att_limit = 1;
        self enh_on_client_att_start();
        return;
    }

    if (p == 4001)
    {
        self thread enh_on_client_att_done();
        return;
    }

    if (p == 4002)
    {
        self.enh_att_limit = 0;
        return;
    }

    if (p >= 4100 && p <= 4145)
    {
        self enh_on_client_att_empty(p - 4100);
        return;
    }

    if (p >= 4200 && p <= 4245)
    {
        self enh_on_client_att_select_weapon(p - 4200);
        return;
    }

    if (p >= 5000 && p <= 9095)
    {
        rel = p - 5000;
        c = int(rel / 512);
        m9 = rel - (c * 512);
        self enh_on_client_att_chunk(c, m9);
        return;
    }
}
