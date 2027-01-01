// perk stuff
// Bit order MUST match PERKS in Lua/Frontend Side/Settings Menu/PerkaMenu.lua
GetPerkaSelectablePerks()
{
    return array(
        #"specialty_quickrevive",           // bit 0  - Quick Revive
        #"specialty_staminup",              // bit 1  - Stamin-Up
        #"specialty_deadshot",              // bit 2  - Deadshot Dealer
        #"specialty_additionalprimaryweapon",// bit 3  - Mule Kick
        #"specialty_electriccherry",        // bit 4  - Electric Burst
        #"specialty_berserker",             // bit 5  - Dying Wish
        #"specialty_shield",                // bit 6  - Victorious Tortoise
        #"specialty_cooldown",              // bit 7  - Timeslip
        #"specialty_extraammo",             // bit 8  - Bandolier Bandit
        #"specialty_phdflopper",            // bit 9  - PhD Slider
        #"specialty_camper",                // bit 10 - Stone Cold Stronghold
        #"specialty_awareness",             // bit 11 - Death Perception
        #"specialty_widowswine",            // bit 12 - Winter's Wail
        #"specialty_etherealrazor",         // bit 13 - Ethereal Razor
        #"specialty_zombshell",             // bit 14 - Zombshell
        #"specialty_wolf_protector",        // bit 15 - Blood Wolf Bite
        #"specialty_death_dash"             // bit 16 - Blaze Phase
    );
}

CanGrantPerkaPerk(perk)
{
    if (!isdefined(level._custom_perks) || !isdefined(level._custom_perks[perk]))
        return false;

    if (self hasperk(perk))
        return false;

    if (isdefined(self.var_466b927f) && isinarray(self.var_466b927f, perk))
        return false;

    if (isdefined(self.var_c27f1e90) && isinarray(self.var_c27f1e90, perk))
        return false;

    if (isdefined(self.var_67ba1237) && isinarray(self.var_67ba1237, perk))
        return false;

    return true;
}

detour zm_bgb_perkaholic<scripts\zm_common\bgbs\zm_bgb_perkaholic.gsc>::activation()
{
	ShieldLog("^5Perka Called!!!");
	if (!self EnhPlayerHasPerka())
	  return [[ @zm_bgb_perkaholic<scripts\zm_common\bgbs\zm_bgb_perkaholic.gsc>::activation ]]();

	// remove perk limit (6) + respect per-player Perkaholic perk selection bitmask
	self endon(#"fake_death", #"death", #"player_downed");
    if (!self laststand::player_is_in_laststand() && self.sessionstate != "spectator") {
        mask = self EnhPlayerGetPerkaMask();
        a_all_perks = GetPerkaSelectablePerks();
        a_selected = [];
        for (i = 0; i < a_all_perks.size; i++) {
            if ((mask & (1 << i)) != 0) {
                a_selected[a_selected.size] = a_all_perks[i];
            }
        }

        // Resolve any Secret Sauce loadout slot from selected perks so disabled perks aren't rolled into it
        if (isdefined(self.var_c27f1e90) && a_selected.size > 0) {
            n_slots = self.var_c27f1e90.size;
            if (n_slots > 4) {
                n_slots = 4;
            }
            for (slot = 0; slot < n_slots; slot++) {
                if (self.var_c27f1e90[slot] == #"specialty_mystery") {
                    a_candidates = [];
                    foreach (p in a_selected) {
                        if (self CanGrantPerkaPerk(p)) {
                            a_candidates[a_candidates.size] = p;
                        }
                    }
                    if (a_candidates.size > 0) {
                        chosen = array::random(a_candidates);
                        if (!isdefined(self.var_47654123)) {
                            self.var_47654123 = [];
                        }
                        self.var_47654123[slot] = 1;
                        self zm_perks::function_f9385a02(chosen, slot);
                    }
                }
            }
        }

        // Grant the 4 loadout perks + Modifier, then trigger Perkaholic FX/toast
        self [[ @zm_perks<scripts\zm_common\zm_perks.gsc>::function_cc24f525 ]]();
        self thread [[ @zm_bgb_perkaholic<scripts\zm_common\bgbs\zm_bgb_perkaholic.gsc>::function_cd55a662 ]]();
        // Grant each enabled extra perk (up to 19 extra slots so Classic Perks don't crowd out BO4 perks)
        foreach (perk in a_selected) {
            if (isdefined(self.var_67ba1237) && self.var_67ba1237.size >= 19) {
                break;
            }
            if (!self CanGrantPerkaPerk(perk)) {
                continue;
            }
            self [[ @zm_perks<scripts\zm_common\zm_perks.gsc>::function_a7ae070c ]](perk);
            self.var_1eba264f = 1;
        }

        // Apply selected per-perk modifier slot abilities
        mod_mask = self EnhPlayerGetPerkaModMask();
        if (mod_mask != 0) {
            self thread ApplyPerkaSelectedModifiers(a_all_perks, mod_mask);
        }
    }
}

EnhSendActiveModMask(mask)
{
    if (!isdefined(mask) || mask < 0)
        mask = 0;
    lo = mask & 511;
    hi = int(mask / 512);
    self LUINotifyEvent(#"notify_boss_ui", 3, 100, lo, hi);
}

EnhResendActiveModMaskDelayed()
{
    self notify(#"enh_resend_mod_mask");
    self endon(#"enh_resend_mod_mask", #"disconnect", #"end_game", #"game_ended");

    wait 0.5;
    if (isdefined(self.enh_perka_active_mods))
        self EnhSendActiveModMask(self.enh_perka_active_mods);
}

ApplyPerkaSelectedModifiers(a_all_perks, mod_mask)
{
    self endon(#"disconnect", #"fake_death", #"death", #"player_downed", #"end_game", #"game_ended");

    // Wait briefly so all newly granted loadout & extra perks finish initializing
    wait 0.1;

    if (!isdefined(level.var_5355c665))
        return;

    if (!isdefined(self.enh_perka_active_mods)) {
        self.enh_perka_active_mods = 0;
    }

    for (i = 0; i < a_all_perks.size; i++) {
        if ((mod_mask & (1 << i)) == 0)
            continue;

        perk = a_all_perks[i];
        if (!self hasperk(perk))
            continue;

        mod_perk = level.var_5355c665[perk];
        if (!isdefined(mod_perk))
            continue;

        if (!self hasperk(mod_perk)) {
            self notify(#"hash_13948ef3726b968f", {#ActiveModTry:mod_perk});
            self zm_perks::function_df87281a(mod_perk);

            // Light up HUD modifier indicator if this perk is in loadout slots 0..2
            loadout_slot = -1;
            if (isdefined(self.var_c27f1e90)) {
                n_slots = self.var_c27f1e90.size;
                if (n_slots > 3) {
                    n_slots = 3;
                }
                for (s = 0; s < n_slots; s++) {
                    if (self.var_c27f1e90[s] == perk) {
                        loadout_slot = s;
                        self clientfield::set_player_uimodel("hudItems.perkVapor." + s + ".modifierActive", 1);
                        break;
                    }
                }
            }

            self thread WatchPerkaModifierCleanup(perk, mod_perk, loadout_slot, i);
        }

        self.enh_perka_active_mods = self.enh_perka_active_mods | (1 << i);
    }

    self EnhSendActiveModMask(self.enh_perka_active_mods);
    self thread EnhResendActiveModMaskDelayed();
}

WatchPerkaModifierCleanup(perk, mod_perk, loadout_slot, bit_index)
{
    self endon(#"disconnect", #"end_game", #"game_ended", mod_perk + "_stop");

    while (self hasperk(perk)) {
        wait 0.5;
    }

    if (isdefined(self.enh_perka_active_mods) && (self.enh_perka_active_mods & (1 << bit_index)) != 0) {
        self.enh_perka_active_mods -= (1 << bit_index);
        self EnhSendActiveModMask(self.enh_perka_active_mods);
    }

    // Never strip the player's normal slot-4 Tonic/Odin modifier
    if (isdefined(self.var_c27f1e90) && self.var_c27f1e90.size > 4 && self.var_c27f1e90[4] == mod_perk)
        return;

    if (loadout_slot >= 0 && loadout_slot < 3) {
        self clientfield::set_player_uimodel("hudItems.perkVapor." + loadout_slot + ".modifierActive", 0);
    }

    if (self hasperk(mod_perk)) {
        self perks::perk_unsetperk(mod_perk);
        if (isdefined(level._custom_perks) && isdefined(level._custom_perks[mod_perk])) {
            if (isdefined(level._custom_perks[mod_perk].var_658e2856)) {
                if (isarray(level._custom_perks[mod_perk].var_658e2856)) {
                    foreach (specialty in level._custom_perks[mod_perk].var_658e2856) {
                        self perks::perk_unsetperk(specialty);
                    }
                } else {
                    self perks::perk_unsetperk(level._custom_perks[mod_perk].var_658e2856);
                }
            }
            if (isdefined(level._custom_perks[mod_perk].player_thread_take)) {
                self thread [[ level._custom_perks[mod_perk].player_thread_take ]](0, mod_perk + "_stop", "player_downed", -1);
            }
        }
        self notify(mod_perk + "_stop");
    }
}

detour zm_perks<scripts\zm_common\zm_perks.gsc>::function_80cb4982()
{
	// classic perks don't fill it
	if (!self EnhPlayerHasPerka())
	 return self ExtraPerksCount() >= 6;

	return false;
}

// classic perks don't use the limit
detour zm_perks<scripts\zm_common\zm_perks.gsc>::function_b2cba45a(var_9bf8fb5c)
{
	if (!GetDvarInt(#"shield_enh_ClassicMode", 0))
	 return [[ @zm_perks<scripts\zm_common\zm_perks.gsc>::function_b2cba45a ]](var_9bf8fb5c);

	if (self ExtraPerksCount() >= 6)
	 return undefined;

	return self GetPerk(var_9bf8fb5c);
}

ExtraPerksCount()
{
    count = 0;

    foreach(perk in self.var_67ba1237)
    {
        if (!IsClassicPerk(perk))
            count++;
    }

    return count;
}

detour zm_perks<scripts\zm_common\zm_perks.gsc>::perks_register_clientfield()
{
    //if (!GetDvarInt("shield_enh_Perka", 0))
	// return [[ @zm_perks<scripts\zm_common\zm_perks.gsc>::perks_register_clientfield ]]();
    
    if (isdefined(level.zombiemode_using_perk_intro_fx) && level.zombiemode_using_perk_intro_fx) {
        clientfield::register("scriptmover", "clientfield_perk_intro_fx", 1, 1, "int");
    }

    if (isdefined(level._custom_perks)) {
        a_keys = getarraykeys(level._custom_perks);
        for (i = 0; i < a_keys.size; i++) {
            if (isdefined(level._custom_perks[a_keys[i]].clientfield_register)) {
                level [[ level._custom_perks[a_keys[i]].clientfield_register ]]();
            }
        }
    }

    for (i = 0; i < 4; i++) {
        clientfield::register_clientuimodel("hudItems.perkVapor." + i + ".itemIndex", 1, 5, "int", 0);
        clientfield::register_clientuimodel("hudItems.perkVapor." + i + ".state", 1, 2, "int", 0);
        clientfield::register_clientuimodel("hudItems.perkVapor." + i + ".progress", 1, 5, "float", 0);
        clientfield::register_clientuimodel("hudItems.perkVapor." + i + ".chargeCount", 1, 3, "int", 0);
        clientfield::register_clientuimodel("hudItems.perkVapor." + i + ".timerActive", 1, 1, "int", 0);
        clientfield::register_clientuimodel("hudItems.perkVapor." + i + ".bleedoutOrderIndex", 1, 2, "int", 0);
        clientfield::register_clientuimodel("hudItems.perkVapor." + i + ".bleedoutActive", 1, 1, "int", 0);
        clientfield::register_clientuimodel("hudItems.perkVapor." + i + ".specialEffectActive", 1, 1, "int", 0);
        clientfield::register_clientuimodel("hudItems.perkVapor." + i + ".modifierActive", 6000, 1, "int", 0);
    }

    clientfield::register_clientuimodel("hudItems.perkVapor.bleedoutProgress", 9000, 8, "float", 0);
    
    for (i = 0; i < 13; i++) {
        n_version = 1;
        if (i >= 4) {
            n_version = 8000;
        }
        clientfield::register_clientuimodel("hudItems.extraPerkVapor." + i + ".itemIndex", n_version, 5, "int", 0);
        clientfield::register_clientuimodel("hudItems.extraPerkVapor." + i + ".state", n_version, 2, "int", 0);
        clientfield::register_clientuimodel("hudItems.extraPerkVapor." + i + ".progress", n_version, 2, "float", 0);
        clientfield::register_clientuimodel("hudItems.extraPerkVapor." + i + ".chargeCount", n_version, 2, "int", 0);
        clientfield::register_clientuimodel("hudItems.extraPerkVapor." + i + ".timerActive", n_version, 1, "int", 0);
        clientfield::register_clientuimodel("hudItems.extraPerkVapor." + i + ".specialEffectActive", n_version, 1, "int", 0);
    }

    clientfield::register("scriptmover", "" + #"hash_cf74c35ecc5a49", 1, 1, "int");
    clientfield::register("toplayer", "" + #"hash_35fe26fc5cb223b3", 1, 3, "int");
    clientfield::register("toplayer", "" + #"hash_6fb426c48a4877e0", 1, 3, "int");
    clientfield::register("toplayer", "" + #"hash_345845080e40675d", 1, 3, "int");
    clientfield::register("toplayer", "" + #"hash_1da6660f0414562", 1, 3, "int");
    
    if (level.var_c3e5c4cd == 2) {
        clientfield::register("world", "" + #"hash_46334db9e3c76275", 1, 1, "int");
        clientfield::register("scriptmover", "" + #"hash_50eb488e58f66198", 1, 1, "int");
        clientfield::register("allplayers", "" + #"hash_222c3403d2641ea6", 1, 3, "int");
        clientfield::register("toplayer", "" + #"hash_17283692696da23b", 1, 1, "counter");
    }
}

detour zm_perks<scripts\zm_common\zm_perks.gsc>::function_ad1814a1(n_index, var_b0ab4cec)
{
    if (isdefined(n_index) && n_index >= 0 && n_index < 13) {
        return true;
    }

    return false;
    //println("<unknown string>" + function_9e72a96(var_b0ab4cec) + "<unknown string>");
    //return false;
}

// only 13 fit in clientfields, send the rest
SendExtraPerk(index, item, state)
{
    if (index >= 24)
        return;

    self LUINotifyEvent(#"shield_enh_extra_perk", 3, index, item, state);
}

SetExtraPerkState(alias, state)
{
    if (!isDefined(self.enh_perk_states))
        self.enh_perk_states = [];

    self.enh_perk_states[alias] = state;

    index = self.var_eabca645[alias];

    if (!isDefined(index) || index < 13)
        return false;

    self SendExtraPerk(index, getitemindexfromref(alias), state);
    return true;
}

detour zm_perks<scripts\zm_common\zm_perks.gsc>::function_2ac7579(n_slot, state = 0, alias)
{
    if (isDefined(n_slot) && n_slot == -1 && isDefined(alias) && self SetExtraPerkState(alias, state))
        return;

    self [[ @zm_perks<scripts\zm_common\zm_perks.gsc>::function_2ac7579 ]](n_slot, state, alias);
}

GetPerk(var_9bf8fb5c)
{
    if (self.var_67ba1237.size >= 6) {
        //return undefined; fuck off
    }
    var_16c042b8 = self [[ @zm_perks<scripts\zm_common\zm_perks.gsc>::function_5ea0c6cf ]](var_9bf8fb5c);
    if (isdefined(var_16c042b8)) {
        if (IsClassicPerk(var_16c042b8))
            self GiveExtraPerkClassic(var_16c042b8);
        else
            self [[ @zm_perks<scripts\zm_common\zm_perks.gsc>::function_a7ae070c ]](var_16c042b8);
        return var_16c042b8;
    }
    self playsoundtoplayer(level.zmb_laugh_alias, self);
    return undefined;
}

SuperPerksMode()
{
    level endon(#"end_game", #"game_ended");

    if (!GetDvarInt("shield_enh_SuperPerkMode", 0))
        return;

    level flag::wait_till("all_players_spawned"); // waits for players 
    level flag::wait_till("initial_blackscreen_passed"); // waits for players

    while(true)
    {
        foreach(player in level.players)
        {
            player SuperPerks();
        }

        wait 10;
    }
}

SuperPerks()
{
    // THIS IS OP!!!! (mods all perks)
    self endon(#"death");

    for (i = 0; i < self.var_c27f1e90.size; i++)
    {
        perk = self.var_c27f1e90[i];
        ActiveModTry = level.var_5355c665[perk];
        if (self hasperk(perk) && isDefined(ActiveModTry) && !self hasperk(ActiveModTry))
        {
            self notify(#"hash_13948ef3726b968f", {#ActiveModTry:ActiveModTry});
            self zm_perks::function_df87281a(ActiveModTry);

            //if (i != 4) 
                //self clientfield::set_player_uimodel("hudItems.perkVapor." + i + ".modifierActive", 1);
        }
    }
    
    for (i = 0; i < self.var_67ba1237.size; i++)
    {
        perk = self.var_67ba1237[i];
        ActiveModTry = level.var_5355c665[perk];
        if (self hasperk(perk) && isDefined(ActiveModTry) && !self hasperk(ActiveModTry))
        {
            self notify(#"hash_13948ef3726b968f", {#ActiveModTry:ActiveModTry});
            self zm_perks::function_df87281a(ActiveModTry);
        }
    }

    // give fast reload ffs
    self zm_perks::function_4d342a8f();

    // Update golden modifier highlight mask for all active SuperPerks modifiers
    if (isdefined(level.var_5355c665))
    {
        a_all = GetPerkaSelectablePerks();
        super_mask = 0;
        slot3_perk = (isdefined(self.var_c27f1e90) && self.var_c27f1e90.size > 3) ? self.var_c27f1e90[3] : undefined;
        for (i = 0; i < a_all.size; i++)
        {
            p = a_all[i];
            if (isdefined(slot3_perk) && p == slot3_perk)
                continue;
            mp = level.var_5355c665[p];
            if (isdefined(mp) && self hasperk(p) && self hasperk(mp))
            {
                super_mask = super_mask | (1 << i);
            }
        }
        if (!isdefined(self.enh_perka_active_mods) || self.enh_perka_active_mods != super_mask)
        {
            self.enh_perka_active_mods = super_mask;
            self EnhSendActiveModMask(super_mask);
        }
    }
}

PerkaSyncInit()
{
    callback::on_connect(&PerkaSyncOnConnect);
    callback::on_spawned(&PerkaSyncOnSpawned);
    level thread PerkaSyncPostBlackscreen();
}

PerkaSyncOnConnect()
{
    if (isbot(self))
        return;

    if (!isdefined(self.enh_perka_sync_cb_reg))
    {
        self.enh_perka_sync_cb_reg = true;
        self callback::function_d8abfc3d(#"menu_response", &TryPerkaSync);
    }
}

PerkaSyncOnSpawned()
{
    if (isbot(self))
        return;

    if (!isdefined(self.enh_perka_sync_cb_reg))
    {
        self.enh_perka_sync_cb_reg = true;
        self callback::function_d8abfc3d(#"menu_response", &TryPerkaSync);
    }

    self thread PerkaRequestSyncDelayed();
}

PerkaRequestSyncDelayed()
{
    self notify(#"enh_perka_req_sync_delayed");
    self endon(#"enh_perka_req_sync_delayed", #"disconnect");
    level endon(#"end_game", #"game_ended");

    wait 0.5;
    if (!level flag::get("initial_blackscreen_passed"))
    {
        level flag::wait_till("initial_blackscreen_passed");
        wait 0.25;
    }

    self LUINotifyEvent(#"notify_boss_ui", 1, 101);
}

PerkaSyncPostBlackscreen()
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

        if (!isdefined(player.enh_perka_sync_cb_reg))
        {
            player.enh_perka_sync_cb_reg = true;
            player callback::function_d8abfc3d(#"menu_response", &TryPerkaSync);
        }

        player LUINotifyEvent(#"notify_boss_ui", 1, 101);
    }
}

TryPerkaSync(params)
{
    if (!isdefined(params) || params.menu != #"shield_enh_menu")
        return;
    if (params.response !== #"blah")
        return;
    if (!isdefined(params.intpayload))
        return;

    p = params.intpayload;

    if (p == 1000 || p == 1001)
    {
        self.enh_perka = (p == 1001) ? 1 : 0;
        return;
    }

    if (p >= 2000 && p <= 2511)
    {
        self.enh_perka_mask_lo = p - 2000;
        hi = isdefined(self.enh_perka_mask_hi) ? self.enh_perka_mask_hi : 0;
        self.enh_perka_mask = self.enh_perka_mask_lo + (hi * 512);
        return;
    }

    if (p >= 2600 && p <= 2855)
    {
        self.enh_perka_mask_hi = p - 2600;
        lo = isdefined(self.enh_perka_mask_lo) ? self.enh_perka_mask_lo : 0;
        self.enh_perka_mask = lo + (self.enh_perka_mask_hi * 512);
        return;
    }

    if (p >= 3000 && p <= 3511)
    {
        self.enh_perka_modmask_lo = p - 3000;
        hi = isdefined(self.enh_perka_modmask_hi) ? self.enh_perka_modmask_hi : 0;
        self.enh_perka_modmask = self.enh_perka_modmask_lo + (hi * 512);
        return;
    }

    if (p >= 3600 && p <= 3855)
    {
        self.enh_perka_modmask_hi = p - 3600;
        lo = isdefined(self.enh_perka_modmask_lo) ? self.enh_perka_modmask_lo : 0;
        self.enh_perka_modmask = lo + (self.enh_perka_modmask_hi * 512);
        return;
    }
}

EnhPlayerHasPerka()
{
    if (isdefined(self.enh_perka))
        return (self.enh_perka != 0);
    return (GetDvarInt("shield_enh_Perka", 0) != 0);
}

EnhPlayerGetPerkaMask()
{
    if (isdefined(self.enh_perka_mask))
        return self.enh_perka_mask;
    return GetDvarInt("shield_enh_Perka_Mask", 131071);
}

EnhPlayerGetPerkaModMask()
{
    if (isdefined(self.enh_perka_modmask))
        return self.enh_perka_modmask;
    return GetDvarInt("shield_enh_Perka_ModMask", 0);
}