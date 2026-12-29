LoadSave()
{
    if (!GetDvarInt("shield_enh_SaveGame_Load", 0))
        return;

    save = SaveToLoad();

    if (!isdefined(save))
    {
        ShieldLog("^1[save] nothing to load on this map");
        setDvar(#"shield_enh_SaveGame_Load", 0);
        return;
    }

    level.enh_loading = 1;
    level thread LoadWatchdog();

    // keep saving to the same one
    setDvar(#"shield_enh_SaveSlot", GetDvarInt(#"shield_enh_SaveSlot_Load", 1));

    if (isdefined(save.waspapon) && save.waspapon)
        level thread ActivatePAP();

    if (isdefined(save.mainquest_step) && save.mainquest_step > 0)
        level thread SetMainQuestStep(save.mainquest_step);

    level flag::wait_till("all_players_spawned");

    if (getplayers().size != 1)
    {
        SaveMessage("^1Saves are for solo only");
        FinishLoad();
        return;
    }

    player = getplayers()[0];

    if (isdefined(save.characterindex))
    {
        player player_role::set(save.characterindex);
        player setcharacterbodytype(save.characterindex);
        player setcharacteroutfit(0);
    }

    level flag::wait_till("initial_blackscreen_passed");

    // safe while loading
    player val::set(#"enh_save", "takedamage", 0);
    player val::set(#"enh_save", "ignoreme", 1);

    LoadPoints(player, save);
    LoadDoors(player, save);
    LoadItems(player, save);
    LoadEquipment(player, save);

    if (isdefined(save.directed_roundcap) && save.directed_roundcap > 0)
        level Directed_SetRoundCap(save.directed_roundcap);

    // doors are open now
    wait 0.5;
    player setorigin(save.cords);
    player setplayerangles(save.angles);

    LoadPerks(player, save);
    LoadTables(player, save);
    LoadBox(save);

    LoadWeapons(player, save);
    LoadShield(player, save);
    LoadElixirs(player, save);
    LoadExtras(player, save);
    LoadSideQuests(save);

    level thread LoadQuest(save);
    LoadRound(save);

    SaveMessage("^2Save loaded");
    FinishLoad();
}

// never stuck on loading
LoadWatchdog()
{
    level endon(#"save_loaded");

    // other flag is made later
    level flag::wait_till("all_players_spawned");
    level flag::wait_till("initial_blackscreen_passed");
    wait 90;

    ShieldLog("^1[save] loading took too long");
    FinishLoad();
}

FinishLoad()
{
    setDvar(#"shield_enh_SaveGame_Load", 0);

    foreach (player in getplayers())
    {
        player val::reset(#"enh_save", "takedamage");
        player val::reset(#"enh_save", "ignoreme");
    }

    level.enh_loading = undefined;
    level notify(#"save_loaded");
}

LoadPoints(player, save)
{
    player.score = save.points;
    player.pers[#"score"] = save.points;

    level.enh_play_start = gettime();
    level.enh_play_before = isdefined(save.playtime) ? save.playtime : 0;

    // old saves have none
    if (!isdefined(save.kills))
        return;

    player.pers[#"kills"] = save.kills;
    player.pers[#"headshots"] = save.headshots;
    player.pers[#"downs"] = save.downs;
    player.pers[#"revives"] = save.revives;
    player.kills = save.kills;
    player.headshots = save.headshots;
    player.downs = save.downs;
    player.revives = save.revives;
}

LoadOpenDoor(player, door)
{
    door notify(#"trigger", {#activator:player, #is_forced:1});
}

IsDoorSaved(doors, door)
{
    foreach (saved in doors)
    {
        if (!isdefined(saved))
            continue;

        // flag or a spot
        if (isvec(saved) ? distancesquared(saved, door.origin) < 1 : saved === door.script_flag)
            return true;
    }

    return false;
}

LoadDoors(player, save)
{
    foreach (door in getentarray("zombie_door", "targetname"))
    {
        if (IsDoorSaved(save.doorsarray, door))
            LoadOpenDoor(player, door);
    }

    foreach (name in array("zombie_debris", "zombie_airlock_buy"))
    {
        foreach (door in getentarray(name, "targetname"))
        {
            if (!IsDoorSaved(save.debrisarray, door))
                LoadOpenDoor(player, door);
        }
    }
}

LoadItems(player, save)
{
    foreach (name in save.itemspickedup)
    {
        item = zm_crafting::get_component(name);

        if (!isdefined(item))
            continue;

        zm_items::player_pick_up(player, item);

        // hide the one on the ground
        foreach (ground in getitemarray())
        {
            if (ground.item.name == item.name)
            {
                ground SetInvisibleToAll();
                ground.saved_picked = true;
            }
        }
    }
}

LoadEquipment(player, save)
{
    if (!isdefined(save.equipment) || save.equipment == "none" || save.equipment == #"none")
        return;

    weapon = getweapon(save.equipment);
    player zm_weapons::weapon_give(weapon, 1, 0);
    player zm_loadout::set_player_lethal_grenade(weapon);

    if (isdefined(save.equipment_ammo))
        player setweaponammoclip(weapon, save.equipment_ammo);

    slot = player gadgetgetslot(weapon);

    if (slot >= 0 && isdefined(save.equipment_recharge))
        player gadgetpowerset(slot, save.equipment_recharge);

    if (!isdefined(save.secondary_equipment) || save.secondary_equipment == "none" || save.secondary_equipment == #"none")
        return;

    player.secondary_equipment = getweapon(save.secondary_equipment);
    player.secondary_equipment_amount = save.secondary_equipment_ammo;
    player.secondary_equipment_charge = save.secondary_equipment_recharge;
    player.secondary_equipment_slot = slot;
    player LUINotifyEvent(#"shield_enh_equipment", 2, GetEquipmentID(player.secondary_equipment), save.secondary_equipment_ammo);
}

LoadPerks(player, save)
{
    if (isdefined(save.perklist))
    {
        foreach (saved in save.perklist)
        {
            // loadout changed since
            if (!isdefined(player.var_c27f1e90[saved.slot]) || player.var_c27f1e90[saved.slot] != saved.perk)
                player OverridePerkSlot(saved.perk, saved.slot);

            if (!saved.owned)
                continue;

            player thread zm_perks::function_9bdf581f(saved.perk, saved.slot);
            wait 0.1;
        }
    }
    else if (isdefined(save.activeperks))
    {
        // old saves
        i = 0;

        foreach (perk in save.activeperks)
        {
            if (i < 4)
                player thread zm_perks::function_9bdf581f(perk, i);

            i++;
            wait 0.1;
        }
    }

    foreach (perk in save.extraperks)
    {
        if (player hasperk(perk))
            continue;

        player thread zm_perks::function_a7ae070c(perk);
        wait 0.1;
    }

    if (!GetDvarInt(#"shield_enh_ClassicMode", 0) || !isdefined(save.classicperks))
        return;

    foreach (perk in save.classicperks)
    {
        player GiveClassicPerk(perk, player, true);
        wait 0.1;
    }
}

LoadTables(player, save)
{
    if (!isdefined(level.var_4fe2f84d))
        return;

    foreach (group in level.var_4fe2f84d)
    {
        foreach (table in group)
        {
            built = undefined;

            foreach (blueprint in table zm_crafting::function_4165306b(player))
            {
                if (isinarray(save.craftingtables, blueprint.name))
                    built = blueprint;
            }

            if (!isdefined(built))
                continue;

            table.blueprint = built;
            table zm_crafting::function_a187b293();
            level notify(#"blueprint_completed", {#blueprint:built, #produced:built.var_54a97edd, #player:player, #stub:table});
            wait 0.15;
        }
    }
}

LoadBox(save)
{
    if (!isdefined(save.box))
        return;

    level.first_box_to_patch = save.box.first;
    level.first_box_id = save.box.first_id;
    level.second_box_to_patch = save.box.second;
    level.second_box_id = save.box.second_id;
    level.third_box_to_patch = save.box.third;
    level.third_box_id = save.box.third_id;
    SendBoxSlots();

    if (!isdefined(save.box.chest) || !isdefined(level.chests) || level.chests.size < 2 || !isdefined(level.chest_index))
        return;

    level.chest_moves = isdefined(save.box.moves) ? save.box.moves : 0;
    now = level.chests[level.chest_index];

    if (!isdefined(now) || now.script_noteworthy === save.box.chest)
        return;

    foreach (index, chest in level.chests)
    {
        if (chest.script_noteworthy !== save.box.chest)
            continue;

        // move it there
        now zm_magicbox::hide_chest(0);
        level.chest_index = index;
        chest thread zm_magicbox::show_chest();
        return;
    }
}

// old saves have a field per weapon
LoadWeaponList(save)
{
    if (isdefined(save.weaponlist))
        return save.weaponlist;

    weapons = [];

    if (isdefined(save.weapon_1))
        weapons[weapons.size] = {#name:save.weapon_1, #clip:save.weapon_1_clip, #stock:save.weapon_1_stock, #packs:save.weapon_1_packs, #aat:save.weapon_1_aat};

    if (isdefined(save.weapon_2))
        weapons[weapons.size] = {#name:save.weapon_2, #clip:save.weapon_2_clip, #stock:save.weapon_2_stock, #packs:save.weapon_2_packs, #aat:save.weapon_2_aat};

    if (isdefined(save.weapon_3))
        weapons[weapons.size] = {#name:save.weapon_3, #clip:save.weapon_3_clip, #stock:save.weapon_3_stock, #packs:save.weapon_3_packs, #aat:save.weapon_3_aat};

    return weapons;
}

LoadWeapons(player, save)
{
    weapons = LoadWeaponList(save);

    if (weapons.size > 0)
    {
        foreach (weapon in player getweaponslistprimaries())
            player zm_weapons::weapon_take(weapon);
    }

    held = undefined;

    foreach (saved in weapons)
    {
        weapon = LoadWeapon(player, saved);

        if (isdefined(save.weaponheld) && saved.name == save.weaponheld)
            held = weapon;

        wait 0.25;
    }

    if (isdefined(save.meleeweapon) && save.meleeweapon != #"none" && save.meleeweapon != "none")
        player zm_weapons::weapon_give(getweapon(save.meleeweapon), 1, 0);

    if (isdefined(held))
        player switchtoweapon(held);
}

LoadWeapon(player, saved)
{
    weapon = player zm_weapons::weapon_give(getweapon(saved.name), 1);

    if (isdefined(saved.aat))
        player aat::acquire(weapon, saved.aat);

    if (isdefined(saved.packs) && saved.packs > 0)
        player zm_pap_util::repack_weapon(weapon, saved.packs);

    wait 0.1;

    if (isdefined(saved.clip))
        player setweaponammoclip(weapon, saved.clip);

    if (isdefined(saved.stock))
        player setweaponammostock(weapon, saved.stock);

    if (isdefined(saved.fuel) && saved.fuel > 0)
        player setweaponammofuel(weapon, saved.fuel);

    left = weapon.dualwieldweapon;

    if (isdefined(saved.left_clip) && isdefined(left) && left != level.weaponnone)
        player setweaponammoclip(left, saved.left_clip);

    alt = weapon.altweapon;

    if (isdefined(saved.alt_clip) && isdefined(alt) && alt != level.weaponnone && player hasweapon(alt))
    {
        player setweaponammoclip(alt, saved.alt_clip);
        player setweaponammostock(alt, saved.alt_stock);
    }

    if (isdefined(saved.camo))
        player SetCamoPick(weapon, saved.camo, saved.camo_reacts);

    return weapon;
}

LoadShield(player, save)
{
    if (!isdefined(save.hasshield) || !save.hasshield)
        return;

    player [[ @zm_bgb_shields_up<scripts\zm_common\bgbs\zm_bgb_shields_up.gsc>::give_shield ]]();
    player [[ @zm_bgb_shields_up<scripts\zm_common\bgbs\zm_bgb_shields_up.gsc>::give_shield ]]();

    if (isdefined(save.shielddurability) && save.shielddurability > 0 && save.shielddurability < 800)
        player damageriotshield(800 - save.shielddurability);

    weapon = isdefined(player.weaponriotshield) ? player.weaponriotshield : level.weaponriotshield;

    if (isdefined(save.shieldammo) && isdefined(weapon))
        player setweaponammoclip(weapon, save.shieldammo);
}

LoadElixirs(player, save)
{
    if (!isdefined(save.elixirs) || !(isdefined(level.bgb_in_use) && level.bgb_in_use) || !isdefined(player.bgb_pack))
        return;

    foreach (saved in save.elixirs)
    {
        if (!isdefined(level.bgb[saved.name]))
            continue;

        // pack changed since
        if (player.bgb_pack[saved.slot] !== saved.name)
        {
            player.bgb_pack[saved.slot] = saved.name;
            player bgb_pack::function_7b91e81c(saved.slot, level.bgb[saved.name].item_index);
        }

        if (saved.state == 3)
            player bgb_pack::function_b2308cd(saved.slot, 3);
        else if (saved.state == 1 || saved.cooldown > 0)
            player thread LoadElixirCooldown(saved.slot, saved.cooldown > 0 ? saved.cooldown : 300);
    }
}

LoadElixirCooldown(slot, cooldown)
{
    self endon(#"disconnect");

    self bgb_pack::function_b2308cd(slot, 2);
    self bgb_pack::function_1d5d39b0(slot, 0);
    self thread bgb_pack::function_7dd2a9c9(slot, cooldown);
    self waittilltimeout(cooldown + 0.1, #"hash_738988561a113fac");

    self notify("end_slot_cooldown" + slot);
    self.var_2d8082a0[slot] = 0;
    self bgb_pack::function_1d5d39b0(slot, 1);
    self bgb_pack::function_b2308cd(slot, 0);
}

LoadExtras(player, save)
{
    if (isdefined(save.selfrevives))
        player zm_laststand::function_3d685b5f(save.selfrevives);

    if (isdefined(save.armor))
    {
        foreach (saved in save.armor)
            player zm_armor::add(saved.key, saved.amount, saved.amount);
    }

    if (GetDvarInt(#"shield_enh_Gums", 0) && isdefined(save.classicgum))
        player thread GiveBGBPack(save.classicgum);

    if (!isdefined(save.rampagemode) || !save.rampagemode)
        return;

    level.RampageActive = true;
    level notify(#"rampage_toggle");
    player LUINotifyEvent(#"shield_enh_rampage_mode", 1, 1);
    level thread UpdateRampageZombies();
}

LoadSideQuests(save)
{
    if (BO4GetMap() != "Blood")
        return;

    if (isdefined(save.side_quest_tomahawk) && save.side_quest_tomahawk)
    {
        level flag::set(#"soul_catchers_charged");
        wait 0.25;

        pillar = struct::get("tom_pil");

        if (isdefined(pillar) && isdefined(pillar.scene_ents) && isdefined(pillar.scene_ents[#"prop 2"]))
            pillar.scene_ents[#"prop 2"] notify(#"hash_72879554ff8d0b60");
    }

    if (isdefined(save.botd_challenge_left) && save.botd_challenge_left.size > 0)
        level thread Save_OverrideChallenges(save.botd_challenge_left);
}

// the other maps use SetMainQuestStep
LoadQuest(save)
{
    level endon(#"end_game");

    if (!isdefined(save.mainquest_step) || save.mainquest_step <= 0)
        return;

    // later steps are not safe to skip
    switch(BO4GetMap())
    {
        case "AE":
        most = 3;
        break;

        case "AO":
        most = 6;
        break;

        case "Tag":
        most = 9;

        // starts after two totems
        if (!isdefined(level.var_a43a746d) || level.var_a43a746d < 2)
            level.var_a43a746d = 2;
        break;

        default:
        return;
    }

    DIR_EndSteps(SaveQuestName(), save.mainquest_step < most ? save.mainquest_step : most);
}

LoadRound(save)
{
    // ui fix for 255+
    if (save.round > 255)
    {
        level thread zm_utility::zombie_goto_round(250);
        level thread zm_game_module::zombie_goto_round(250);
        wait 15;
        level waittilltimeout(30, #"start_of_round");
    }

    if (save.round <= 1)
        return;

    level thread zm_utility::zombie_goto_round(save.round);
    level thread zm_game_module::zombie_goto_round(save.round);
    wait 1;
}
