// ============================================================
// AAE Utilities & Expanded Chat Commands (Phase C)
// Ported from BO3 All-around Enhancement v4.2.0
// ============================================================

AAE_Utilities_Init()
{
    callback::on_spawned(&AAE_OnPlayerSpawned_EERewards);
    callback::on_spawned(&AAE_OnPlayerSpawned_ActionFeed);
}

AAE_Utilities_Setup()
{
    level endon(#"end_game", #"game_ended");

    level flag::wait_till("all_players_spawned");
    level flag::wait_till("initial_blackscreen_passed");

    if (GetDvarInt(#"shield_enh_aae_WeaponLocker", 0))
    {
        level thread AAE_SpawnWeaponLocker();
    }

    level thread AAE_ActionFeedDoorsLoop();
    level thread AAE_ActionFeedRoundsLoop();
}

// ============================================================
// Storage Key Helper
// ============================================================
AAE_PlayerStorageKey(player)
{
    if (!isdefined(player))
    {
        return "p0";
    }
    xuid = player getxuid();
    if (isdefined(xuid) && xuid != "" && xuid != "0")
    {
        return "" + xuid;
    }
    return "p" + player getentitynumber();
}

// ============================================================
// 1. Weapon Locker (Fridge)
// ============================================================
AAE_GetLockerData(player)
{
    key = "AAELocker_" + AAE_PlayerStorageKey(player);
    data = ShieldFromJson(key);
    if (!isdefined(data) || !isdefined(data.weapon) || data.weapon == "")
    {
        return undefined;
    }
    return data;
}

AAE_SaveLockerData(player, data)
{
    key = "AAELocker_" + AAE_PlayerStorageKey(player);
    ShieldToJson(key, data);
}

AAE_IsWeaponLockerEligible(w)
{
    if (!isdefined(w))
    {
        return false;
    }
    if (zm_weapons::is_wonder_weapon(w) || zm_loadout::is_hero_weapon(w) || zm_loadout::is_lethal_grenade(w) || zm_equipment::is_equipment(w))
    {
        return false;
    }
    return true;
}

AAE_FindBestPaPStub()
{
    if (!isdefined(level.pack_a_punch) || !isarray(level.pack_a_punch.trigger_stubs) || level.pack_a_punch.trigger_stubs.size == 0)
        return undefined;

    foreach(stub in level.pack_a_punch.trigger_stubs)
    {
        if (isdefined(stub) && isdefined(stub.zbarrier) && stub.zbarrier flag::exists(#"Pack_A_Punch_on") && stub.zbarrier flag::get(#"Pack_A_Punch_on"))
            return stub;
    }

    if (BO4GetMap() == "Blood")
    {
        foreach(stub in level.pack_a_punch.trigger_stubs)
        {
            if (isdefined(stub) && isdefined(stub.zbarrier) && isdefined(stub.zbarrier.script_string) && stub.zbarrier.script_string == "roof")
                return stub;
        }
    }

    foreach(stub in level.pack_a_punch.trigger_stubs)
    {
        if (isdefined(stub))
            return stub;
    }

    return undefined;
}

AAE_FindLockerSpotNearPaP(stub)
{
    papEnt = isdefined(stub.zbarrier) ? stub.zbarrier : stub;
    v_front = vectornormalize(anglestoright(papEnt.angles));
    v_side = vectornormalize(anglestoforward(papEnt.angles));
    eyeOrigin = papEnt.origin + v_front * 40 + (0, 0, 48);

    cands = [];
    cands[0] = papEnt.origin + v_side * 90 + v_front * 35;
    cands[1] = papEnt.origin - v_side * 90 + v_front * 35;
    cands[2] = papEnt.origin + v_side * 75 + v_front * 85;
    cands[3] = papEnt.origin - v_side * 75 + v_front * 85;
    cands[4] = papEnt.origin + v_front * 110;
    cands[5] = papEnt.origin + v_side * 120 + v_front * 60;
    cands[6] = papEnt.origin - v_side * 120 + v_front * 60;

    foreach(cand in cands)
    {
        nav = getclosestpointonnavmesh(cand, 96, 20);
        if (!isdefined(nav))
            continue;

        dist = distance2d(nav, papEnt.origin);
        if (dist < 64 || dist > 280)
            continue;

        if (abs(nav[2] - papEnt.origin[2]) >= 72)
            continue;

        if (!bullettracepassed(eyeOrigin, nav + (0, 0, 48), 0, undefined))
            continue;

        trace = groundtrace(nav + (0, 0, 32), nav - (0, 0, 96), 0, undefined);
        groundPos = (isdefined(trace) && isdefined(trace[#"position"])) ? trace[#"position"] : nav;
        return { #origin: groundPos, #angles: vectortoangles(v_front) };
    }

    fb = papEnt.origin + v_front * 90;
    trace = groundtrace(fb + (0, 0, 48), fb - (0, 0, 96), 0, undefined);
    groundPos = (isdefined(trace) && isdefined(trace[#"position"])) ? trace[#"position"] : fb;
    return { #origin: groundPos, #angles: vectortoangles(v_front) };
}

AAE_GetDefaultLockerWeapon()
{
    if (isdefined(level.players) && level.players.size > 0 && isdefined(level.players[0]))
    {
        saved = AAE_GetLockerData(level.players[0]);
        if (isdefined(saved))
        {
            w = GetWeapon(saved.weapon);
            if (isdefined(w) && (!isdefined(level.weaponnone) || w != level.weaponnone))
                return w;
        }
    }

    defaults = array(#"ar_accurate_t8", #"ar_modular_t8", #"ar_fastfire_t8");
    foreach(name in defaults)
    {
        w = GetWeapon(name);
        if (isdefined(w) && (!isdefined(level.weaponnone) || w != level.weaponnone) && isdefined(w.worldmodel) && w.worldmodel != "")
            return w;
    }

    if (isdefined(level.zombie_weapons) && isarray(level.zombie_weapons))
    {
        foreach(w, val in level.zombie_weapons)
        {
            if (AAE_IsWeaponLockerEligible(w) && isdefined(w.worldmodel) && w.worldmodel != "")
                return w;
        }
    }

    return level.start_weapon;
}

AAE_UpdateWeaponLockerDisplay(wep = undefined, wepOptions = undefined)
{
    if (!isdefined(level.aae_locker_anchor))
        return;

    level.aae_locker_shown_weapon = wep;
    level.aae_locker_shown_options = wepOptions;

    if (isdefined(level.aae_locker_display))
    {
        level.aae_locker_display notify(#"stop_bobbing");
        level.aae_locker_display clientfield::set("highlight_shit", 0);
        level.aae_locker_display delete();
        level.aae_locker_display = undefined;
    }

    displayWep = isdefined(wep) ? wep : AAE_GetDefaultLockerWeapon();
    mdl = undefined;
    if (isdefined(displayWep) && (!isdefined(level.weaponnone) || displayWep != level.weaponnone))
    {
        mdl = zm_utility::spawn_weapon_model(displayWep, undefined, level.aae_locker_anchor.origin, level.aae_locker_anchor.angles, wepOptions);
        if (!isdefined(mdl) && isdefined(displayWep.worldmodel) && displayWep.worldmodel != "")
            mdl = util::spawn_model(displayWep.worldmodel, level.aae_locker_anchor.origin, level.aae_locker_anchor.angles);
    }

    if (isdefined(mdl))
    {
        mdl notsolid();
        mdl setscale(1.35);
        mdl clientfield::set("highlight_shit", 1);
        mdl thread RotateAndBobItem(3.5, 3, 5, 5.5, 7.5);
        level.aae_locker_display = mdl;
    }
}

AAE_PlaceWeaponLockerAt(groundOrigin, angles)
{
    anchorPos = groundOrigin + (0, 0, 48);

    if (isdefined(level.aae_locker_stub))
    {
        zm_unitrigger::unregister_unitrigger(level.aae_locker_stub);
        level.aae_locker_stub = undefined;
    }

    if (!isdefined(level.aae_locker_anchor))
    {
        level.aae_locker_anchor = util::spawn_model(#"tag_origin", anchorPos, angles);
    }
    else
    {
        level.aae_locker_anchor.origin = anchorPos;
        level.aae_locker_anchor.angles = angles;
    }

    level.aae_locker_stub = level.aae_locker_anchor zm_unitrigger::create(&AAE_LockerTriggerSetup, 80, &AAE_LockerTriggerThink);
    AAE_UpdateWeaponLockerDisplay(level.aae_locker_shown_weapon, level.aae_locker_shown_options);
}

AAE_WeaponLockerPaPFollowLoop()
{
    level endon(#"end_game", #"game_ended");

    while(true)
    {
        wait 2;
        if (!isdefined(level.pack_a_punch) || !isarray(level.pack_a_punch.trigger_stubs))
            continue;

        activeStub = undefined;
        foreach(stub in level.pack_a_punch.trigger_stubs)
        {
            if (isdefined(stub) && isdefined(stub.zbarrier) && stub.zbarrier flag::exists(#"Pack_A_Punch_on") && stub.zbarrier flag::get(#"Pack_A_Punch_on"))
            {
                activeStub = stub;
                break;
            }
        }

        if (isdefined(activeStub) && (!isdefined(level.aae_locker_pap_stub) || activeStub != level.aae_locker_pap_stub))
        {
            level.aae_locker_pap_stub = activeStub;
            spot = AAE_FindLockerSpotNearPaP(activeStub);
            AAE_PlaceWeaponLockerAt(spot.origin, spot.angles);
        }
    }
}

AAE_SpawnWeaponLocker()
{
    level endon(#"end_game", #"game_ended");

    for (i = 0; i < 10; i++)
    {
        if (isdefined(level.pack_a_punch) && isarray(level.pack_a_punch.trigger_stubs) && level.pack_a_punch.trigger_stubs.size > 0)
            break;
        wait 0.5;
    }

    stub = AAE_FindBestPaPStub();
    if (isdefined(stub))
    {
        level.aae_locker_pap_stub = stub;
        spot = AAE_FindLockerSpotNearPaP(stub);
        AAE_PlaceWeaponLockerAt(spot.origin, spot.angles);

        if (level.pack_a_punch.trigger_stubs.size > 1)
            level thread AAE_WeaponLockerPaPFollowLoop();
        return;
    }

    fbOrigin = (0, 0, 0);
    players = getplayers();
    if (players.size > 0 && isdefined(players[0]))
        fbOrigin = players[0].origin + (60, 0, 0);

    trace = groundtrace(fbOrigin + (0, 0, 48), fbOrigin - (0, 0, 96), 0, undefined);
    groundPos = (isdefined(trace) && isdefined(trace[#"position"])) ? trace[#"position"] : fbOrigin;
    AAE_PlaceWeaponLockerAt(groundPos, (0, 90, 0));
}

AAE_LockerTriggerSetup(e_player)
{
    if (!isdefined(e_player) || !e_player EnhPlayerWantsWeaponLocker())
    {
        return 0;
    }

    data = AAE_GetLockerData(e_player);
    curr = e_player getcurrentweapon();
    hasEligible = AAE_IsWeaponLockerEligible(curr);

    self setcursorhint("HINT_NOICON");
    if (!isdefined(data))
    {
        if (!hasEligible)
        {
            return 0;
        }
        self sethintstringforplayer(e_player, #"shield/aae_locker_store");
        return 1;
    }

    if (hasEligible)
    {
        self sethintstringforplayer(e_player, #"shield/aae_locker_swap");
    }
    else
    {
        self sethintstringforplayer(e_player, #"shield/aae_locker_take");
    }
    return 1;
}

AAE_LockerTriggerThink()
{
    self endon(#"death");

    for (;;)
    {
        waitresult = self waittill(#"trigger");
        player = waitresult.activator;
        if (isdefined(player) && isplayer(player))
        {
            player AAE_LockerInteract();
        }
    }
}

AAE_LockerInteract()
{
    if (!self EnhPlayerWantsWeaponLocker())
    {
        self iprintln("^1Weapon Locker is disabled in Mod Settings.");
        return;
    }

    saved = AAE_GetLockerData(self);
    curr = self getcurrentweapon();
    canStore = AAE_IsWeaponLockerEligible(curr);

    if (!isdefined(saved))
    {
        if (!canStore)
        {
            self iprintln("^1Cannot store this weapon in the Weapon Locker.");
            return;
        }

        wepOpts = self GetWeaponOptions(curr);
        data = AAE_BuildWeaponSaveStruct(self, curr);
        AAE_SaveLockerData(self, data);
        self takeweapon(curr);
        level thread AAE_UpdateWeaponLockerDisplay(curr, wepOpts);
        self playsoundtoplayer(#"zmb_cha_ching", self);
        self iprintlnbold("^2Stored weapon in Weapon Locker!");
        return;
    }

    // Retrieve (and optionally swap)
    newSave = undefined;
    wepOpts = undefined;
    if (canStore)
    {
        wepOpts = self GetWeaponOptions(curr);
        newSave = AAE_BuildWeaponSaveStruct(self, curr);
        self takeweapon(curr);
    }

    wep = GetWeapon(saved.weapon);
    if (isdefined(wep))
    {
        self zm_weapons::weapon_give(wep);
        if (isdefined(saved.aat) && saved.aat != "")
        {
            self aat::acquire(wep, saved.aat);
        }
        if (isdefined(saved.packs) && saved.packs > 0)
        {
            self zm_pap_util::repack_weapon(wep, saved.packs);
        }

        if (self EnhPlayerWantsEERewards() && AAE_GetPlayerEECount(self) >= 15)
        {
            self givemaxammo(wep);
        }
        else
        {
            if (isdefined(saved.clip))
            {
                self setweaponammoclip(wep, saved.clip);
            }
            if (isdefined(saved.stock))
            {
                self setweaponammostock(wep, saved.stock);
            }
        }
        self switchtoweapon(wep);
    }

    if (isdefined(newSave))
    {
        AAE_SaveLockerData(self, newSave);
        level thread AAE_UpdateWeaponLockerDisplay(curr, wepOpts);
        self iprintlnbold("^3Swapped weapon with Weapon Locker!");
    }
    else
    {
        AAE_SaveLockerData(self, { #weapon: "" });
        level thread AAE_UpdateWeaponLockerDisplay(undefined, undefined);
        self iprintlnbold("^2Retrieved weapon from Weapon Locker!");
    }
    self playsoundtoplayer(#"zmb_cha_ching", self);
}

AAE_BuildWeaponSaveStruct(player, w)
{
    aatName = "";
    tryAAT = player aat::getaatonweapon(w);
    if (isdefined(tryAAT))
    {
        aatName = tryAAT.name;
    }

    packs = 0;
    if (isdefined(player.var_2843d3cc) && isdefined(player.var_2843d3cc[zm_weapons::function_93cd8e76(w)]))
    {
        packs = player.var_2843d3cc[zm_weapons::function_93cd8e76(w)];
    }

    return {
        #weapon: w.name,
        #aat: aatName,
        #packs: packs,
        #clip: player getweaponammoclip(w),
        #stock: player getweaponammostock(w)
    };
}

// ============================================================
// 2. EE Milestone Rewards & /ee
// ============================================================
AAE_GetPlayerEECount(player)
{
    key = "AAEEEMilestone_" + AAE_PlayerStorageKey(player);
    data = ShieldFromJson(key);
    if (!isdefined(data) || !isdefined(data.count))
    {
        return 0;
    }
    return int(data.count);
}

AAE_SetPlayerEECount(player, count)
{
    key = "AAEEEMilestone_" + AAE_PlayerStorageKey(player);
    ShieldToJson(key, { #count: count });
}

AAE_OnMainQuestCompleted()
{
    if (isdefined(level.aae_ee_recorded_this_match) && level.aae_ee_recorded_this_match)
    {
        return;
    }
    level.aae_ee_recorded_this_match = true;

    foreach (player in getplayers())
    {
        if (!isdefined(player) || isbot(player) || !player EnhPlayerWantsEERewards())
        {
            continue;
        }
        count = AAE_GetPlayerEECount(player) + 1;
        AAE_SetPlayerEECount(player, count);
        player iprintlnbold("^2EE Milestone Saved! ^7Total EEs Completed: ^3" + count);
    }
}

AAE_OnPlayerSpawned_EERewards()
{
    self endon(#"disconnect", #"end_game");

    if (isdefined(self.aae_ee_rewards_applied) && self.aae_ee_rewards_applied)
    {
        return;
    }
    self.aae_ee_rewards_applied = true;

    level flag::wait_till("initial_blackscreen_passed");
    wait(2.0);

    if (!self EnhPlayerWantsEERewards())
    {
        return;
    }

    count = AAE_GetPlayerEECount(self);
    if (count <= 0)
    {
        return;
    }

    bonusPts = (count >= 15) ? 1000 : 500;
    self zm_score::add_to_player_score(bonusPts);

    if (count >= 10)
    {
        self.bleedout_time = 90;
    }

    self iprintln("^2[EE Milestones] ^7" + count + " EEs completed (+^3" + bonusPts + "^7 pts active)");

    if (count >= 25)
    {
        self thread AAE_EE25PerksAndAmmoLoop();
    }
}

AAE_EE25PerksAndAmmoLoop()
{
    self endon(#"disconnect", #"end_game");

    lastPerkCount = isdefined(self.var_c27f1e90) ? self.var_c27f1e90.size : 0;
    tick = 0;

    for (;;)
    {
        wait(1.0);
        if (!isalive(self))
        {
            continue;
        }

        currPerks = isdefined(self.var_c27f1e90) ? self.var_c27f1e90.size : 0;
        if (currPerks > lastPerkCount)
        {
            self zm_score::add_to_player_score(500);
            self iprintln("^2[EE 25+] ^3+500 Points ^7perk rebate!");
        }
        lastPerkCount = currPerks;

        tick++;
        if (tick >= 60)
        {
            tick = 0;
            foreach (w in self getweaponslist(0))
            {
                if (zm_loadout::is_lethal_grenade(w) || zm_equipment::is_equipment(w))
                {
                    self givemaxammo(w);
                }
            }
        }
    }
}

AAE_CmdEECounter()
{
    count = AAE_GetPlayerEECount(self);
    tier = "None";
    if (count >= 25) tier = "Tier 5 (25+ EEs)";
    else if (count >= 15) tier = "Tier 4 (15+ EEs)";
    else if (count >= 10) tier = "Tier 3 (10+ EEs)";
    else if (count >= 5) tier = "Tier 2 (5+ EEs)";
    else if (count >= 1) tier = "Tier 1 (1+ EE)";

    self iprintlnbold("^2EE Completions: ^3" + count + " ^7(" + tier + ")");
}

// ============================================================
// 3. Co-Op Action Feed
// ============================================================
AAE_ActionFeedBroadcast(msg)
{
    foreach (p in getplayers())
    {
        if (isdefined(p) && !isbot(p) && p EnhPlayerWantsActionFeed())
        {
            p iprintln(msg);
        }
    }
}

AAE_OnPlayerSpawned_ActionFeed()
{
    self endon(#"disconnect", #"end_game");

    if (isdefined(self.aae_feed_watching) && self.aae_feed_watching)
    {
        return;
    }
    self.aae_feed_watching = true;

    for (;;)
    {
        self waittill(#"entering_last_stand");
        AAE_ActionFeedBroadcast("^1[Feed] ^7" + self.name + " went down!");

        while (isdefined(self) && isalive(self) && self laststand::player_is_in_laststand())
        {
            wait(0.25);
        }

        if (isdefined(self) && isalive(self))
        {
            AAE_ActionFeedBroadcast("^2[Feed] ^7" + self.name + " was revived!");
        }
    }
}

AAE_ActionFeedDoorsLoop()
{
    level endon(#"end_game", #"game_ended");

    for (;;)
    {
        level waittill(#"door_opened");
        AAE_ActionFeedBroadcast("^3[Feed] ^7A door was opened.");
        wait(1.5);
    }
}

AAE_ActionFeedRoundsLoop()
{
    level endon(#"end_game", #"game_ended");

    for (;;)
    {
        level waittill(#"start_of_round");
        AAE_ActionFeedBroadcast("^5[Feed] ^7Round " + zm_round_logic::get_round_number() + " started.");
    }
}

// ============================================================
// 4. Expanded Chat Commands (/?, /s, /h, /r, /tp)
// ============================================================
AAE_CmdHelp()
{
    self iprintln("^2[AAE Commands] ^7/help (/cmds), /points, /trade, /rp, /nr, /g (/gamble), /autoend <r>, /rj <pwr>");
    self iprintln("^2[AAE Utilities] ^7/ee, /h (/hud), /fov [val], /r (/reload), /s (/down), /tp <1-8>");
}

AAE_CmdSelfDown()
{
    if (!self EnhPlayerWantsExtraCmds())
    {
        self iprintln("^1Expanded Chat Commands are disabled in Mod Settings.");
        return;
    }

    if (!isalive(self) || self laststand::player_is_in_laststand())
    {
        return;
    }

    self dodamage(self.health + 10000, self.origin);
    self iprintln("^1[AAE] Self-down triggered.");
}

AAE_CmdToggleHud()
{
    if (!isdefined(self.aae_hud_hidden))
    {
        self.aae_hud_hidden = false;
    }
    self.aae_hud_hidden = !self.aae_hud_hidden;
    vis = self.aae_hud_hidden ? 0 : 1;
    self setclientuivisibilityflag("hud_visible", vis);
    self setclientuivisibilityflag("weapon_hud_visible", vis);
}

AAE_CmdInstantReload()
{
    if (!self EnhPlayerWantsExtraCmds())
    {
        self iprintln("^1Expanded Chat Commands are disabled in Mod Settings.");
        return;
    }

    curr = self getcurrentweapon();
    if (!isdefined(curr) || curr.clipsize <= 0)
    {
        return;
    }

    clip = self getweaponammoclip(curr);
    stock = self getweaponammostock(curr);
    needed = curr.clipsize - clip;
    if (needed <= 0 || stock <= 0)
    {
        self iprintln("^3[AAE] Magazine full or no reserve ammo.");
        return;
    }

    add = (needed < stock) ? needed : stock;
    self setweaponammoclip(curr, clip + add);
    self setweaponammostock(curr, stock - add);
    self iprintln("^2[AAE] Instant reload!");
}

AAE_CmdTeleport(idx)
{
    if (!self EnhPlayerWantsExtraCmds())
    {
        self iprintln("^1Expanded Chat Commands are disabled in Mod Settings.");
        return;
    }

    players = getplayers();
    if (idx < 1 || idx > players.size)
    {
        self iprintln("^1Invalid player slot #" + idx + " (players: " + players.size + ").");
        return;
    }

    target = players[idx - 1];
    if (!isdefined(target) || !isalive(target) || target == self)
    {
        self iprintln("^1Cannot teleport to slot #" + idx + ".");
        return;
    }

    self setorigin(target.origin + (0, 0, 8));
    self iprintln("^2Teleported to ^3" + target.name);
}

AAE_SyncInit()
{
    callback::on_connect(&AAE_SyncOnConnect);
    callback::on_spawned(&AAE_SyncOnSpawned);
    level thread AAE_SyncPostBlackscreen();
}

AAE_SyncOnConnect()
{
    if (isbot(self))
        return;

    if (!isdefined(self.enh_aae_sync_cb_reg))
    {
        self.enh_aae_sync_cb_reg = true;
        self callback::function_d8abfc3d(#"menu_response", &TryAAESync);
    }
}

AAE_SyncOnSpawned()
{
    if (isbot(self))
        return;

    if (!isdefined(self.enh_aae_sync_cb_reg))
    {
        self.enh_aae_sync_cb_reg = true;
        self callback::function_d8abfc3d(#"menu_response", &TryAAESync);
    }

    self thread AAE_RequestSyncDelayed();
}

AAE_RequestSyncDelayed()
{
    self notify(#"enh_aae_req_sync_delayed");
    self endon(#"enh_aae_req_sync_delayed", #"disconnect");
    level endon(#"end_game", #"game_ended");

    wait 0.5;
    if (!level flag::get("initial_blackscreen_passed"))
    {
        level flag::wait_till("initial_blackscreen_passed");
        wait 0.25;
    }

    self LUINotifyEvent(#"notify_boss_ui", 1, 101);
}

AAE_SyncPostBlackscreen()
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

        if (!isdefined(player.enh_aae_sync_cb_reg))
        {
            player.enh_aae_sync_cb_reg = true;
            player callback::function_d8abfc3d(#"menu_response", &TryAAESync);
        }

        player LUINotifyEvent(#"notify_boss_ui", 1, 101);
    }
}

TryAAESync(params)
{
    if (!isdefined(params) || params.menu != #"shield_enh_menu")
        return;
    if (params.response !== #"blah")
        return;
    if (!isdefined(params.intpayload))
        return;

    p = params.intpayload;

    if (p == 1200) { self thread AAE_CmdDropPoints(); return; }
    if (p == 1201) { self thread AAE_CmdTradeWeapon(); return; }
    if (p == 1202) { self thread AAE_CmdRemovePerk(); return; }
    if (p == 1203) { self thread AAE_CmdNextRound(); return; }
    if (p == 1204) { self thread AAE_CmdGambler(); return; }
    if (p >= 1300 && p <= 1550) { self thread AAE_CmdAutoEnd(p - 1300); return; }
    if (p >= 1610 && p <= 1750) { self thread AAE_CmdRocketPower((p - 1600) * 10); return; }
    if (p == 1210) { self thread AAE_CmdHelp(); return; }
    if (p == 1211) { self thread AAE_CmdSelfDown(); return; }
    if (p == 1212) { self thread AAE_CmdToggleHud(); return; }
    if (p == 1213) { self thread AAE_CmdInstantReload(); return; }
    if (p == 1214) { self thread AAE_CmdEECounter(); return; }
    if (p >= 1221 && p <= 1228) { self thread AAE_CmdTeleport(p - 1220); return; }

    if (p >= 1800 && p <= 1927)
    {
        val = p - 1800;
        self.enh_aae_dc_restore = ((val & 4) != 0) ? 1 : 0;
        self.enh_aae_point_drop = ((val & 8) != 0) ? 1 : 0;
        self.enh_aae_trade      = ((val & 16) != 0) ? 1 : 0;
        self.enh_aae_perk_ref   = ((val & 32) != 0) ? 1 : 0;
        self.enh_aae_feed       = ((val & 64) != 0) ? 1 : 0;
        self notify(#"enh_settings_updated");
        return;
    }

    if (p >= 1930 && p <= 1993)
    {
        val = p - 1930;
        self.enh_aae_gambler    = ((val & 1) != 0) ? 1 : 0;
        self.enh_aae_grief_rj   = ((val & 2) != 0) ? 1 : 0;
        self.enh_aae_extra_cmds = ((val & 4) != 0) ? 1 : 0;
        self.enh_aae_ee_rewards = ((val & 8) != 0) ? 1 : 0;
        self.enh_aae_locker     = ((val & 16) != 0) ? 1 : 0;
        self notify(#"enh_settings_updated");
        return;
    }
}

EnhPlayerWantsDisconnectRestore()
{
    if (isdefined(self.enh_aae_dc_restore))
        return (self.enh_aae_dc_restore != 0);
    return (GetDvarInt(#"shield_enh_aae_DisconnectRestore", 0) != 0);
}

EnhPlayerWantsPointDrop()
{
    if (isdefined(self.enh_aae_point_drop))
        return (self.enh_aae_point_drop != 0);
    return (GetDvarInt(#"shield_enh_aae_PointDrop", 0) != 0);
}

EnhPlayerWantsWeaponTrade()
{
    if (isdefined(self.enh_aae_trade))
        return (self.enh_aae_trade != 0);
    return (GetDvarInt(#"shield_enh_aae_WeaponTrade", 0) != 0);
}

EnhPlayerWantsPerkRefund()
{
    if (isdefined(self.enh_aae_perk_ref))
        return (self.enh_aae_perk_ref != 0);
    return (GetDvarInt(#"shield_enh_aae_PerkRefund", 0) != 0);
}

EnhPlayerWantsActionFeed()
{
    if (isdefined(self.enh_aae_feed))
        return (self.enh_aae_feed != 0);
    return (GetDvarInt(#"shield_enh_aae_ActionFeed", 0) != 0);
}

EnhPlayerWantsGambler()
{
    if (isdefined(self.enh_aae_gambler))
        return (self.enh_aae_gambler != 0);
    return (GetDvarInt(#"shield_enh_aae_Gambler", 0) != 0);
}

EnhPlayerWantsGriefRocket()
{
    if (isdefined(self.enh_aae_grief_rj))
        return (self.enh_aae_grief_rj != 0);
    return (GetDvarInt(#"shield_enh_aae_GriefRocket", 0) != 0);
}

EnhPlayerWantsExtraCmds()
{
    if (isdefined(self.enh_aae_extra_cmds))
        return (self.enh_aae_extra_cmds != 0);
    return (GetDvarInt(#"shield_enh_aae_ExtraCmds", 0) != 0);
}

EnhPlayerWantsEERewards()
{
    if (isdefined(self.enh_aae_ee_rewards))
        return (self.enh_aae_ee_rewards != 0);
    return (GetDvarInt(#"shield_enh_aae_EERewards", 0) != 0);
}

EnhPlayerWantsWeaponLocker()
{
    if (isdefined(self.enh_aae_locker))
        return (self.enh_aae_locker != 0);
    return (GetDvarInt(#"shield_enh_aae_WeaponLocker", 0) != 0);
}
