// ============================================================
// AAE Core Co-Op & Quality-of-Life Features (Phase A)
// Ported from BO3 All-around Enhancement v4.2.0
// ============================================================

AAE_CoreQoL_Init()
{
    clientfield::register("actor", "aae_last_zmb_hl", 1, 1, "int");

    level.aae_dc_saved = [];
    callback::on_disconnect(&AAE_OnPlayerDisconnect);
    callback::on_spawned(&AAE_OnPlayerSpawned_DC);
    callback::on_spawned(&AAE_OnPlayerSpawned_PointDrop);
    callback::on_spawned(&AAE_OnPlayerSpawned_PerkRefund);

    if (GetDvarInt(#"shield_enh_aae_AutoRevive", 0) >= 2)
    {
        callback::on_spawned(&AAE_OnPlayerSpawned_BleedoutWatch);
    }

    if (GetDvarInt(#"shield_enh_aae_PowerUpQoL", 0))
    {
        zm_player::register_player_damage_callback(&AAE_PlayerDamageCallback);
    }
}

AAE_CoreQoL_Setup()
{
    level endon(#"end_game", #"game_ended");

    level flag::wait_till("all_players_spawned");
    level flag::wait_till("initial_blackscreen_passed");

    level thread AAE_LastZombieHighlightLoop();

    if (GetDvarInt(#"shield_enh_aae_AutoRevive", 0) >= 1)
    {
        level thread AAE_AutoReviveRoundEndLoop();
    }

    if (GetDvarInt(#"shield_enh_aae_PowerUpQoL", 0))
    {
        level thread AAE_PowerUpQoL_Loop();
    }
}

// ============================================================
// 1. Disconnect & Rejoin Restore
// ============================================================

AAE_GetPlayerKey()
{
    xuid = self getxuid();
    if (!isdefined(xuid) || xuid == "" || xuid == "0")
        xuid = self.name;
    return xuid;
}

AAE_OnPlayerDisconnect()
{
    if (!self EnhPlayerWantsDisconnectRestore() || isbot(self))
        return;

    key = self AAE_GetPlayerKey();
    if (isdefined(level.aae_dc_saved) && isdefined(level.aae_dc_saved[key]))
    {
        level.aae_dc_saved[key].pending_restore = true;
    }
}

AAE_OnPlayerSpawned_DC()
{
    if (isbot(self))
        return;

    self notify(#"aae_dc_loop_stop");
    self endon(#"aae_dc_loop_stop", #"disconnect", #"death");
    level endon(#"end_game", #"game_ended");

    level flag::wait_till("initial_blackscreen_passed");
    wait 1.5;

    key = self AAE_GetPlayerKey();
    if (self EnhPlayerWantsDisconnectRestore() && isdefined(level.aae_dc_saved) && isdefined(level.aae_dc_saved[key]) && isdefined(level.aae_dc_saved[key].pending_restore) && level.aae_dc_saved[key].pending_restore)
    {
        saved = level.aae_dc_saved[key];
        saved.pending_restore = false;

        // Restore points
        if (isdefined(saved.score) && saved.score > self.score)
        {
            self zm_score::add_to_player_score(saved.score - self.score);
        }

        // Restore perks
        if (isdefined(saved.perks) && saved.perks.size > 0)
        {
            foreach (perk in saved.perks)
            {
                if (!self hasperk(perk))
                {
                    if (isdefined(level._custom_perks) && isdefined(level._custom_perks[perk]))
                    {
                        if (isdefined(self.var_c27f1e90) && isinarray(self.var_c27f1e90, perk))
                        {
                            for (s = 0; s < self.var_c27f1e90.size; s++)
                            {
                                if (self.var_c27f1e90[s] == perk)
                                {
                                    self zm_perks::function_f9385a02(perk, s);
                                    self thread zm_perks::function_9bdf581f(perk, s);
                                    break;
                                }
                            }
                        }
                        else
                        {
                            self [[ @zm_perks<scripts\zm_common\zm_perks.gsc>::function_a7ae070c ]](perk);
                        }
                    }
                }
            }
        }

        // Restore primary weapons + AATs
        if (isdefined(saved.weapons) && saved.weapons.size > 0)
        {
            a_curr = self getweaponslistprimaries();
            foreach (cw in a_curr)
            {
                self zm_weapons::weapon_take(cw);
            }

            util::wait_network_frame(1);

            for (i = 0; i < saved.weapons.size; i++)
            {
                w_snap = saved.weapons[i];
                if (isdefined(w_snap))
                {
                    self thread AAE_GiveWeaponSnapshot(w_snap, (i == 0));
                }
            }
        }

        self iPrintLn("^2[AAE] Restored your weapons, perks, and points!");
    }

    // Snapshot loop while alive & playing
    a_all_perks = GetPerkaSelectablePerks();
    while (true)
    {
        if (self EnhPlayerWantsDisconnectRestore() && isalive(self) && self.sessionstate == "playing" && !self laststand::player_is_in_laststand())
        {
            snap = spawnstruct();
            snap.score = self.score;
            snap.pending_restore = false;

            snap.weapons = [];
            a_primaries = self getweaponslistprimaries();
            foreach (w in a_primaries)
            {
                if (!isdefined(w) || w === level.weaponnone)
                    continue;
                snap.weapons[snap.weapons.size] = self AAE_CaptureWeaponSnapshot(w);
            }

            snap.perks = [];
            foreach (p in a_all_perks)
            {
                if (self hasperk(p))
                {
                    snap.perks[snap.perks.size] = p;
                }
            }

            level.aae_dc_saved[key] = snap;
        }
        wait 1.0;
    }
}

// ============================================================
// 2. Drop Points for Friends
// ============================================================

AAE_OnPlayerSpawned_PointDrop()
{
    if (isbot(self))
        return;

    self notify(#"aae_pointdrop_stop");
    self endon(#"aae_pointdrop_stop", #"disconnect", #"death");
    level endon(#"end_game", #"game_ended");

    level flag::wait_till("initial_blackscreen_passed");

    while (true)
    {
        if (self EnhPlayerWantsPointDrop() && self stancebuttonpressed() && self meleebuttonpressed() && isalive(self) && !self laststand::player_is_in_laststand())
        {
            elapsed = 0;
            while (self stancebuttonpressed() && self meleebuttonpressed() && elapsed < 0.6)
            {
                wait 0.1;
                elapsed += 0.1;
            }
            if (elapsed >= 0.6)
            {
                self AAE_CmdDropPoints();
                wait 0.5;
            }
        }
        wait 0.1;
    }
}

AAE_CmdDropPoints()
{
    if (!self EnhPlayerWantsPointDrop())
    {
        self iPrintLn("^1[AAE] Drop Points is disabled in settings.");
        return;
    }
    if (!isalive(self) || self laststand::player_is_in_laststand() || self.sessionstate != "playing")
        return;

    if (!self zm_score::can_player_purchase(1010, 1))
    {
        self iPrintLn("^1[AAE] Need 1,010 points to drop 1,000 points.");
        return;
    }

    self zm_score::minus_to_player_score(1010, 1);

    fwd = anglesToForward((0, self.angles[1], 0));
    spawn_pos = self.origin + (fwd * 45) + (0, 0, 24);
    mdl = util::spawn_model("zombie_z_money_icon", spawn_pos, (0, 0, 0));
    mdl clientfield::set("powerup_fx", 2);
    mdl bobbing((0, 0, 1), 4.0, 2.0);
    mdl.aae_dropper = self;
    mdl.aae_drop_time = gettime();

    mdl.s_unitrigger = mdl zm_unitrigger::create(&AAE_PointPickupHint, 64, &AAE_PointPickupThink);
    mdl thread AAE_PointPickupLifecycle();
    self iPrintLn("^2[AAE] Dropped 1,000 points!");
}

AAE_PointPickupHint(e_player)
{
    model = self.stub.related_parent;
    if (!isdefined(model) || (isdefined(model.aae_taken) && model.aae_taken) || !isplayer(e_player) || e_player laststand::player_is_in_laststand())
        return 0;

    if (isdefined(model.aae_dropper) && e_player === model.aae_dropper && (gettime() - model.aae_drop_time) < 600)
        return 0;

    self setcursorhint("HINT_NOICON");
    self sethintstring(#"shield/aae_pickup_points");
    return 1;
}

AAE_PointPickupThink()
{
    self endon(#"death");
    model = self.stub.related_parent;

    while (true)
    {
        waitresult = self waittill(#"trigger");
        e_player = waitresult.activator;

        if (!isdefined(model) || (isdefined(model.aae_taken) && model.aae_taken))
            return;
        if (!isplayer(e_player) || e_player laststand::player_is_in_laststand())
            continue;
        if (isdefined(model.aae_dropper) && e_player === model.aae_dropper && (gettime() - model.aae_drop_time) < 600)
            continue;

        model.aae_taken = true;
        e_player zm_score::add_to_player_score(1000);
        e_player playsoundtoplayer(#"zmb_cha_ching", e_player);
        e_player iPrintLn("^2[AAE] Picked up 1,000 points!");

        model notify(#"aae_points_taken");
        return;
    }
}

AAE_PointPickupLifecycle()
{
    self endon(#"death");
    waitresult = self waittilltimeout(60.0, #"aae_points_taken");

    if (isdefined(waitresult) && waitresult._notify == #"timeout")
    {
        if (isdefined(self.aae_dropper))
        {
            self.aae_dropper zm_score::add_to_player_score(1000);
            self.aae_dropper iPrintLn("^3[AAE] Dropped points expired and were refunded.");
        }
    }

    self.aae_taken = true;
    self clientfield::set("powerup_fx", 0);
    self ghost();
    if (isdefined(self.s_unitrigger))
        zm_unitrigger::unregister_unitrigger(self.s_unitrigger);
    waitframe(1);
    if (isdefined(self))
        self delete();
}

// ============================================================
// 4. Weapon Trading
// ============================================================

AAE_CaptureWeaponSnapshot(weapon)
{
    snap = spawnstruct();
    snap.name = weapon.name;
    snap.root = zm_weapons::get_base_weapon(weapon).name;

    data = self zm_weapons::get_player_weapondata(weapon);
    if (isdefined(data))
    {
        snap.clip = data[#"clip"];
        snap.stock = data[#"stock"];
        snap.fuel = data[#"fuel"];
        snap.lh_clip = data[#"lh_clip"];
        snap.alt_clip = data[#"alt_clip"];
        snap.alt_stock = data[#"alt_stock"];
        snap.packs = data[#"repacks"];
        snap.aat = data[#"aat"];
    }

    if (!isdefined(snap.aat))
    {
        try_aat = self aat::getaatonweapon(weapon);
        if (isdefined(try_aat) && isdefined(try_aat.name))
            snap.aat = try_aat.name;
    }

    return snap;
}

AAE_GiveWeaponSnapshot(snap, b_switch = 1)
{
    self endon(#"disconnect", #"death");

    if (!isdefined(snap) || !isdefined(snap.name))
        return undefined;

    w_base = getweapon(snap.name);
    if (!isdefined(w_base) || w_base === level.weaponnone)
        return undefined;

    new_w = self zm_weapons::weapon_give(w_base, 1, b_switch);
    if (!isdefined(new_w) || new_w === level.weaponnone)
        return undefined;

    if (isdefined(snap.aat))
        self aat::acquire(new_w, snap.aat);

    if (isdefined(snap.packs) && snap.packs > 0)
        self zm_pap_util::repack_weapon(new_w, snap.packs);

    util::wait_network_frame(1);

    if (!isdefined(self) || !isalive(self) || !self hasweapon(new_w))
        return new_w;

    if (isdefined(snap.clip))
        self setweaponammoclip(new_w, snap.clip);

    if (isdefined(snap.stock))
        self setweaponammostock(new_w, snap.stock);

    if (isdefined(snap.fuel) && snap.fuel > 0)
        self setweaponammofuel(new_w, snap.fuel);

    left = new_w.dualwieldweapon;
    if (isdefined(snap.lh_clip) && isdefined(left) && left != level.weaponnone)
        self setweaponammoclip(left, snap.lh_clip);

    alt = new_w.altweapon;
    if (isdefined(snap.alt_clip) && isdefined(alt) && alt != level.weaponnone && self hasweapon(alt))
    {
        self setweaponammoclip(alt, snap.alt_clip);
        if (isdefined(snap.alt_stock))
            self setweaponammostock(alt, snap.alt_stock);
    }

    if (b_switch)
        self switchtoweapon(new_w);

    return new_w;
}

AAE_PlayerHasBaseWeaponExcluding(base_name, exclude_w)
{
    foreach (w in self getweaponslistprimaries())
    {
        if (!isdefined(w) || w === level.weaponnone || w === exclude_w)
            continue;

        if (zm_weapons::get_base_weapon(w).name === base_name)
            return true;
    }

    return false;
}

AAE_IsTradeableWeapon(player, weapon)
{
    if (!isdefined(player) || !isdefined(weapon) || weapon === level.weaponnone)
        return false;
    if (zm_loadout::is_hero_weapon(weapon) || zm_equipment::is_equipment(weapon) || zm_loadout::is_melee_weapon(weapon))
        return false;
    if (isdefined(weapon.isriotshield) && weapon.isriotshield)
        return false;
    if (!isinarray(player getweaponslistprimaries(), weapon))
        return false;
    return true;
}

AAE_CmdTradeWeapon()
{
    if (!self EnhPlayerWantsWeaponTrade())
    {
        self iPrintLn("^1[AAE] Weapon Trading is disabled in settings.");
        return;
    }
    if (!isalive(self) || self laststand::player_is_in_laststand() || self.sessionstate != "playing")
        return;
    if (self isswitchingweapons() || isdefined(self.aae_trading))
        return;

    my_w = self getcurrentweapon();
    if (!AAE_IsTradeableWeapon(self, my_w))
    {
        self iPrintLn("^1[AAE] You cannot trade this weapon.");
        return;
    }

    other = undefined;
    best_dist = 250 * 250;
    foreach (p in level.players)
    {
        if (!isdefined(p) || p === self || isbot(p))
            continue;
        if (!isalive(p) || p laststand::player_is_in_laststand() || p.sessionstate != "playing")
            continue;
        d2 = distancesquared(self.origin, p.origin);
        if (d2 <= best_dist)
        {
            best_dist = d2;
            other = p;
        }
    }

    if (!isdefined(other))
    {
        self iPrintLn("^1[AAE] No teammate nearby (within 250 units) to trade with.");
        return;
    }

    if (other isswitchingweapons() || isdefined(other.aae_trading))
    {
        self iPrintLn("^1[AAE] Teammate is currently switching weapons.");
        return;
    }

    other_w = other getcurrentweapon();
    if (!AAE_IsTradeableWeapon(other, other_w))
    {
        self iPrintLn("^1[AAE] Teammate is holding an untradeable weapon.");
        return;
    }

    if (isdefined(other.aae_trade_target) && other.aae_trade_target === self && isdefined(other.aae_trade_time) && (gettime() - other.aae_trade_time) <= 10000)
    {
        my_base = zm_weapons::get_base_weapon(my_w).name;
        other_base = zm_weapons::get_base_weapon(other_w).name;
        if (my_base != other_base && (self AAE_PlayerHasBaseWeaponExcluding(other_base, my_w) || other AAE_PlayerHasBaseWeaponExcluding(my_base, other_w)))
        {
            self.aae_trade_target = undefined;
            other.aae_trade_target = undefined;
            self iPrintLn("^1[AAE] Trade cancelled: one of you already owns that weapon.");
            other iPrintLn("^1[AAE] Trade cancelled: one of you already owns that weapon.");
            return;
        }

        self.aae_trading = true;
        other.aae_trading = true;

        my_snap = self AAE_CaptureWeaponSnapshot(my_w);
        other_snap = other AAE_CaptureWeaponSnapshot(other_w);

        self zm_weapons::weapon_take(my_w);
        other zm_weapons::weapon_take(other_w);

        util::wait_network_frame(1);

        if (isdefined(self) && isalive(self))
            self thread AAE_GiveWeaponSnapshot(other_snap, 1);

        if (isdefined(other) && isalive(other))
            other thread AAE_GiveWeaponSnapshot(my_snap, 1);

        if (isdefined(self))
        {
            self.aae_trade_target = undefined;
            self.aae_trading = undefined;
            self playsoundtoplayer(#"zmb_cha_ching", self);
            if (isdefined(other))
                self iPrintLn("^2[AAE] Weapons traded with " + other.name + "!");
        }

        if (isdefined(other))
        {
            other.aae_trade_target = undefined;
            other.aae_trading = undefined;
            other playsoundtoplayer(#"zmb_cha_ching", other);
            if (isdefined(self))
                other iPrintLn("^2[AAE] Weapons traded with " + self.name + "!");
        }
    }
    else
    {
        self.aae_trade_target = other;
        self.aae_trade_time = gettime();
        self iPrintLn("^3[AAE] Trade offer sent to " + other.name + " (10s).");
        other iPrintLn("^3[AAE] " + self.name + " wants to trade weapons! Type ^2/trade^3 within 10s.");
    }
}

// ============================================================
// 5. Perk Remove & Refund
// ============================================================

AAE_RemoveSinglePerk(perk)
{
    if (!isdefined(perk))
        return false;

    has_p = self hasperk(perk) || (isdefined(self.var_466b927f) && isinarray(self.var_466b927f, perk)) || (isdefined(self.var_67ba1237) && isinarray(self.var_67ba1237, perk));
    if (!has_p)
        return false;

    perk_str = perk + "_stop";

    // Check loadout slots 0..3
    if (isdefined(self.var_c27f1e90))
    {
        foreach (n_slot, l_perk in self.var_c27f1e90)
        {
            if (l_perk == perk && n_slot < 4)
            {
                var_ac32c1b8 = 0;
                self perks::perk_unsetperk(perk);
                self notify(perk_str);
                if (isdefined(self.var_47654123) && isdefined(self.var_47654123[n_slot]) && self.var_47654123[n_slot])
                {
                    self.var_c27f1e90[n_slot] = #"specialty_mystery";
                    if (isdefined(self.var_c4193958))
                        self.var_c4193958[n_slot] = "";
                    var_ac32c1b8 = 1;
                }
                if (isdefined(level._custom_perks) && isdefined(level._custom_perks[perk]) && isdefined(level._custom_perks[perk].var_658e2856))
                {
                    if (isarray(level._custom_perks[perk].var_658e2856))
                    {
                        foreach (specialty in level._custom_perks[perk].var_658e2856)
                            self perks::perk_unsetperk(specialty);
                    }
                    else
                    {
                        self perks::perk_unsetperk(level._custom_perks[perk].var_658e2856);
                    }
                }
                if (isdefined(self.num_perks) && self.num_perks > 0)
                    self.num_perks--;
                if (isdefined(level._custom_perks) && isdefined(level._custom_perks[perk]) && isdefined(level._custom_perks[perk].player_thread_take))
                    self thread [[ level._custom_perks[perk].player_thread_take ]](0, perk_str, "player_downed", n_slot);
                self zm_perks::set_perk_clientfield(perk, 0);
                self zm_perks::function_2ac7579(n_slot, 0);
                if (isdefined(self.var_47654123) && isdefined(self.var_47654123[n_slot]) && self.var_47654123[n_slot])
                {
                    if (var_ac32c1b8)
                        self zm_perks::function_81bc6765(n_slot, level._custom_perks[#"specialty_mystery"].alias);
                }
                else
                {
                    self zm_perks::function_fb633f9d(n_slot, 0);
                }
                if (isdefined(level.var_a903ab55))
                    self [[ level.var_a903ab55 ]](perk);
                if (isdefined(self.var_466b927f))
                    arrayremovevalue(self.var_466b927f, perk, 0);
                self notify(#"perk_vapor_lost");

                var_5fe29258 = self.var_c27f1e90[4];
                if (isdefined(var_5fe29258) && isdefined(self.var_466b927f) && isinarray(self.var_466b927f, var_5fe29258))
                {
                    self notify(var_5fe29258 + "_stop");
                    self zm_perks::function_b8c12b0f(3, 0);
                    self zm_perks::function_528f82a9();
                }
                return true;
            }
        }
    }

    // Check extra perk array
    if (isdefined(self.var_67ba1237) && isinarray(self.var_67ba1237, perk))
    {
        self perks::perk_unsetperk(perk);
        self notify(perk_str);
        p_info = (isdefined(level._custom_perks) && isdefined(level._custom_perks[perk])) ? level._custom_perks[perk] : undefined;
        if (isdefined(p_info) && isdefined(p_info.var_658e2856))
        {
            if (isarray(p_info.var_658e2856))
            {
                foreach (specialty in p_info.var_658e2856)
                    self perks::perk_unsetperk(specialty);
            }
            else
            {
                self perks::perk_unsetperk(p_info.var_658e2856);
            }
        }
        if (isdefined(self.num_perks) && self.num_perks > 0)
            self.num_perks--;
        if (isdefined(p_info) && isdefined(p_info.player_thread_take))
            self thread [[ p_info.player_thread_take ]](0, perk_str, "player_downed", -1);
        self zm_perks::set_perk_clientfield(perk, 0);
        if (isdefined(level.var_a903ab55))
            self [[ level.var_a903ab55 ]](perk);
        if (isdefined(p_info) && isdefined(p_info.alias))
            self zm_perks::function_2ac7579(-1, 0, p_info.alias);
        arrayremovevalue(self.var_67ba1237, perk, 1);
        if (isdefined(self.var_eabca645) && isdefined(p_info) && isdefined(p_info.alias))
            arrayremoveindex(self.var_eabca645, p_info.alias, 1);
        if (isdefined(self.var_ab375b18) && self.var_ab375b18 > 0)
            self.var_ab375b18--;
        self notify(#"hash_648c7603829277a1");
        return true;
    }

    return false;
}

AAE_FindLastOwnedPerk()
{
    if (isdefined(self.var_67ba1237) && self.var_67ba1237.size > 0)
    {
        last_extra = undefined;
        foreach (p in self.var_67ba1237)
        {
            if (isdefined(p))
                last_extra = p;
        }
        if (isdefined(last_extra))
            return last_extra;
    }
    if (isdefined(self.var_466b927f) && self.var_466b927f.size > 0)
    {
        mod_perk = isdefined(self.var_c27f1e90) ? self.var_c27f1e90[4] : undefined;
        last_vapor = undefined;
        foreach (p in self.var_466b927f)
        {
            if (isdefined(p) && (!isdefined(mod_perk) || p != mod_perk))
                last_vapor = p;
        }
        if (isdefined(last_vapor))
            return last_vapor;
    }
    if (isdefined(self.var_c27f1e90))
    {
        for (s = 3; s >= 0; s--)
        {
            if (isdefined(self.var_c27f1e90[s]) && self hasperk(self.var_c27f1e90[s]))
                return self.var_c27f1e90[s];
        }
    }
    return undefined;
}

AAE_CmdRemovePerk(target_perk)
{
    if (!self EnhPlayerWantsPerkRefund())
    {
        self iPrintLn("^1[AAE] Perk Remove & Refund is disabled in settings.");
        return;
    }
    if (!isalive(self) || self laststand::player_is_in_laststand() || self.sessionstate != "playing")
        return;

    perk = isdefined(target_perk) ? target_perk : self AAE_FindLastOwnedPerk();
    if (!isdefined(perk))
    {
        self iPrintLn("^1[AAE] You have no perks to remove.");
        return;
    }

    if (self AAE_RemoveSinglePerk(perk))
    {
        self zm_score::add_to_player_score(500);
        self playsoundtoplayer(#"zmb_cha_ching", self);
        self iPrintLn("^2[AAE] Perk removed (+500 points)!");
    }
}

AAE_OnPlayerSpawned_PerkRefund()
{
    if (isbot(self))
        return;

    self notify(#"aae_perkrefund_stop");
    self endon(#"aae_perkrefund_stop", #"disconnect", #"death");
    level endon(#"end_game", #"game_ended");

    level flag::wait_till("initial_blackscreen_passed");

    while (true)
    {
        if (self EnhPlayerWantsPerkRefund() && self usebuttonpressed() && self meleebuttonpressed() && isalive(self) && !self laststand::player_is_in_laststand())
        {
            elapsed = 0;
            while (self usebuttonpressed() && self meleebuttonpressed() && elapsed < 0.6)
            {
                wait 0.1;
                elapsed += 0.1;
            }
            if (elapsed >= 0.6)
            {
                near_altar = false;
                target_perk = undefined;
                if (isdefined(level.var_76a7ad28) && isarray(level.var_76a7ad28))
                {
                    foreach (altar in level.var_76a7ad28)
                    {
                        if (isdefined(altar) && distancesquared(self.origin, altar.origin) <= (115 * 115))
                        {
                            near_altar = true;
                            if (isdefined(altar.script_noteworthy) && self hasperk(altar.script_noteworthy))
                                target_perk = altar.script_noteworthy;
                            break;
                        }
                    }
                }
                if (near_altar)
                {
                    self AAE_CmdRemovePerk(target_perk);
                    wait 0.5;
                }
            }
        }
        wait 0.1;
    }
}

// ============================================================
// 6. Last Zombie Highlight
// ============================================================

AAE_LastZombieHighlightLoop()
{
    level endon(#"end_game", #"game_ended");

    while (true)
    {
        if (isdefined(level.zombie_total) && level.zombie_total <= 0)
        {
            a_zombies = zombie_utility::get_zombie_array();
            if (isdefined(a_zombies) && a_zombies.size >= 1 && a_zombies.size <= 3)
            {
                foreach (z in a_zombies)
                {
                    if (isdefined(z) && isalive(z) && !isdefined(z.aae_last_marked))
                    {
                        z.aae_last_marked = true;
                        z clientfield::set("aae_last_zmb_hl", 1);
                    }
                }
            }
        }
        wait 0.5;
    }
}

// ============================================================
// 7. Auto-Revive Options
// ============================================================

AAE_AutoReviveRoundEndLoop()
{
    level endon(#"end_game", #"game_ended");

    while (true)
    {
        level waittill(#"end_of_round");
        foreach (player in level.players)
        {
            if (!isdefined(player) || isbot(player))
                continue;
            if (player laststand::player_is_in_laststand())
            {
                player thread zm_laststand::auto_revive(player);
                player.health = player.maxhealth;
                player iPrintLn("^2[AAE] Auto-revived at end of round!");
            }
        }
    }
}

AAE_OnPlayerSpawned_BleedoutWatch()
{
    if (GetDvarInt(#"shield_enh_aae_AutoRevive", 0) < 2 || isbot(self))
        return;

    self notify(#"aae_bleedout_watch_stop");
    self endon(#"aae_bleedout_watch_stop", #"disconnect");
    level endon(#"end_game", #"game_ended");

    while (true)
    {
        if (self.sessionstate == "spectator")
        {
            self iPrintLn("^3[AAE] Auto-respawn in 5 minutes...");
            timer = 0;
            while (self.sessionstate == "spectator" && timer < 300)
            {
                wait 1.0;
                timer++;
                if (timer == 240)
                    self iPrintLn("^3[AAE] Auto-respawn in 1 minute...");
            }
            if (self.sessionstate == "spectator")
            {
                self thread zm_player::spectator_respawn_player();
            }
        }
        wait 1.0;
    }
}

// ============================================================
// 7. Improved Power-Ups, Perk Invuln, OOB Rescue & Co-Op Box WW
// ============================================================

AAE_ReturnTrue()
{
    return true;
}

AAE_PowerUpQoL_Loop()
{
    level endon(#"end_game", #"game_ended");

    if (isdefined(level.zombie_powerups) && isdefined(level.zombie_powerups["free_perk"]))
    {
        level.zombie_powerups["free_perk"].func_should_drop_with_regular_powerups = &AAE_ReturnTrue;
    }

    level.limited_weapons = [];
    level thread AAE_ClearLimitedWeaponsEachRound();

    while (true)
    {
        waitresult = level waittill(#"powerup_dropped");
        if (isdefined(waitresult) && isdefined(waitresult.powerup) && waitresult.powerup.powerup_name === "nuke")
        {
            waitresult.powerup thread AAE_WatchNukeGrab();
        }
    }
}

AAE_ClearLimitedWeaponsEachRound()
{
    level endon(#"end_game", #"game_ended");
    while (true)
    {
        level waittill(#"start_of_round");
        level.limited_weapons = [];
    }
}

AAE_WatchNukeGrab()
{
    self endon(#"death");
    level endon(#"end_game", #"game_ended");

    self waittill(#"powerup_grabbed");

    a_zombies = zombie_utility::get_zombie_array();
    killed = 0;
    if (isdefined(a_zombies))
    {
        foreach (z in a_zombies)
        {
            if (isdefined(z) && isalive(z) && (!isdefined(z.zm_ai_category) || z.zm_ai_category === #"normal"))
            {
                z dodamage(z.health + 666, z.origin);
                killed++;
            }
        }
    }

    bonus = (killed * 60) - 400;
    if (bonus > 0)
    {
        foreach (p in level.players)
        {
            if (isdefined(p) && !isbot(p) && isalive(p) && !p laststand::player_is_in_laststand())
            {
                p zm_score::add_to_player_score(bonus);
            }
        }
    }
}

AAE_PlayerDamageCallback(einflictor, eattacker, idamage, idflags, smeansofdeath, weapon, vpoint, vdir, shitloc, psoffsettime)
{
    if (!GetDvarInt(#"shield_enh_aae_PowerUpQoL", 0))
        return -1;

    // Invulnerability while drinking a perk
    if (isdefined(self.is_drinking) && self.is_drinking)
        return 0;

    // Out-of-bounds / lethal fall teleport rescue
    if (isdefined(smeansofdeath) && (smeansofdeath == "MOD_TRIGGER_HURT" || smeansofdeath == "MOD_FALLING") && idamage >= self.health)
    {
        pts = isdefined(level.a_s_respawn_locs) ? level.a_s_respawn_locs : struct::get_array("initial_spawn_points", "targetname");
        if (isdefined(pts) && pts.size > 0)
        {
            pt = array::random(pts);
            self setorigin(pt.origin);
            self iPrintLn("^3[AAE] Rescued from out-of-bounds!");
            return 0;
        }
    }

    return -1;
}
