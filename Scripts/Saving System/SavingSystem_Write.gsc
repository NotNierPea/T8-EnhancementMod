WriteSave(player, slot)
{
    save = {
        #Version: 2,
        #Time: getutc(),
        #Map: GetMapID(),
        #Round: zm_round_logic::get_round_number(),
        #Points: player.score,
        #Playtime: SavePlaytime(),

        // for the menu
        #Set_ClassicMode: GetDvarInt(#"shield_enh_ClassicMode", 0),
        #Set_Gums: GetDvarInt(#"shield_enh_Gums", 0),
        #Set_DirectedMode: GetDvarInt(#"shield_enh_DirectedMode", 0),

        #CharacterIndex: player.characterindex,
        #Cords: player.origin,
        #Angles: player getplayerangles(),

        #Kills: SaveStat(player, #"kills"),
        #Headshots: SaveStat(player, #"headshots"),
        #Downs: SaveStat(player, #"downs"),
        #Revives: SaveStat(player, #"revives"),
        #SelfRevives: player zm_laststand::function_618fd37e(),

        #WasPAPOn: GetPAPState(),
        #MainQuest_Step: SaveQuestStep(),
        #Directed_RoundCap: isdefined(level.round_cap) ? level.round_cap : 0,
        #RampageMode: isdefined(level.RampageActive) ? level.RampageActive : 0,
        #Side_Quest_Tomahawk: level flag::exists(#"soul_catchers_charged") && level flag::get(#"soul_catchers_charged"),
        #BOTD_Challenge_Left: (BO4GetMap() == "Blood" && isdefined(level.var_85cc9fcc)) ? level.var_85cc9fcc : [],

        #DoorsArray: SaveDoors(),
        #DebrisArray: SaveDebris(),
        #ItemsPickedUp: SaveItems(player),
        #CraftingTables: SaveTables(),
        #Box: SaveBox(),

        #WeaponList: SaveWeapons(player),
        #WeaponHeld: player getcurrentweapon().name,
        #MeleeWeapon: SaveMelee(player),
        #PerkList: SavePerks(player),
        #ExtraPerks: SaveExtraPerks(player),
        #ClassicPerks: SaveClassicPerks(player),
        #Elixirs: SaveElixirs(player),
        #Armor: SaveArmor(player)
    };

    if (GetDvarInt(#"shield_enh_Gums", 0))
        save.ClassicGum = player.holding_bgb;

    SaveEquipment(player, save);
    SaveSpecialist(player, save);
    SaveShield(player, save);

    ShieldToJson(SaveName(slot), save);
}

SaveStat(player, stat)
{
    return isdefined(player.pers[stat]) ? player.pers[stat] : 0;
}

// seconds, with the loaded ones
SavePlaytime()
{
    start = isdefined(level.enh_play_start) ? level.enh_play_start : 0;
    before = isdefined(level.enh_play_before) ? level.enh_play_before : 0;

    return int(before + ((gettime() - start) / 1000));
}

// quest name per map
SaveQuestName()
{
    switch(BO4GetMap())
    {
        case "IX":
        case "Voyage":
        case "AE":
        case "Tag":
        return #"main_quest";

        case "Blood":
        return #"paschal_quest";

        case "AO":
        return #"zm_white_main_quest";
    }

    return undefined;
}

SaveQuestStep()
{
    name = SaveQuestName();

    if (!isdefined(name) || !isdefined(level._ee) || !isdefined(level._ee[name]))
        return 0;

    return level._ee[name].current_step;
}

// no flag on some
SaveDoorId(door)
{
    return isdefined(door.script_flag) ? door.script_flag : door.origin;
}

SaveDoors()
{
    opened = [];

    foreach (door in getentarray("zombie_door", "targetname"))
    {
        if (door._door_open === 1 || door.has_been_opened === 1)
            array::add(opened, SaveDoorId(door), 0);
    }

    return opened;
}

// they get deleted when opened
SaveDebris()
{
    closed = [];

    foreach (door in getentarray("zombie_airlock_buy", "targetname"))
        array::add(closed, SaveDoorId(door), 0);

    foreach (door in getentarray("zombie_debris", "targetname"))
        array::add(closed, SaveDoorId(door), 0);

    return closed;
}

SaveItems(player)
{
    items = [];

    foreach (holder in array(player, level))
    {
        if (!isdefined(holder.item_inventory_save))
            continue;

        foreach (item in holder.item_inventory_save)
            array::add(items, item.name, 0);
    }

    return items;
}

SaveTables()
{
    tables = [];

    if (!isdefined(level.var_4fe2f84d))
        return tables;

    foreach (group in level.var_4fe2f84d)
    {
        foreach (table in group)
        {
            if (isdefined(table.blueprint) && isdefined(table.blueprint.completed) && table.blueprint.completed)
                array::add(tables, table.blueprint.name, 0);
        }
    }

    return tables;
}

SaveBox()
{
    box = {
        #Moves: level.chest_moves,
        #First: level.first_box_to_patch, #First_Id: level.first_box_id,
        #Second: level.second_box_to_patch, #Second_Id: level.second_box_id,
        #Third: level.third_box_to_patch, #Third_Id: level.third_box_id
    };

    if (isdefined(level.chests) && isdefined(level.chest_index) && isdefined(level.chests[level.chest_index]))
        box.Chest = level.chests[level.chest_index].script_noteworthy;

    return box;
}

SaveWeapons(player)
{
    weapons = [];

    foreach (weapon in player getweaponslistprimaries())
    {
        if (weapons.size >= 3)
            break;

        data = player zm_weapons::get_player_weapondata(weapon);
        saved = {
            #Name: weapon.name,
            #Clip: data[#"clip"],
            #Stock: data[#"stock"],
            #Fuel: data[#"fuel"],
            #Left_Clip: data[#"lh_clip"],
            #Alt_Clip: data[#"alt_clip"],
            #Alt_Stock: data[#"alt_stock"],
            #Packs: data[#"repacks"],
            #AAT: data[#"aat"]
        };

        // picked in the camo menu
        pick = player GetCamoPick(weapon);

        if (isdefined(pick))
        {
            saved.Camo = pick.camo;
            saved.Camo_Reacts = pick.reacts;
        }

        weapons[weapons.size] = saved;
    }

    return weapons;
}

SaveMelee(player)
{
    foreach (weapon in player getweaponslist(0))
    {
        if (zm_loadout::is_melee_weapon(weapon))
            return weapon.name;
    }

    return undefined;
}

// all four slots
SavePerks(player)
{
    perks = [];

    for (i = 0; i < 4; i++)
    {
        perk = player.var_c27f1e90[i];

        if (!isdefined(perk) || perk == "" || perk == #"specialty_mystery")
            continue;

        perks[perks.size] = {#Perk: perk, #Slot: i, #Owned: player hasperk(perk) ? 1 : 0};
    }

    return perks;
}

SaveExtraPerks(player)
{
    perks = [];

    if (!isdefined(player.var_67ba1237))
        return perks;

    foreach (perk in player.var_67ba1237)
    {
        // saved with the classic ones
        if (IsClassicPerk(perk) || !player hasperk(perk))
            continue;

        array::add(perks, perk, 0);
    }

    return perks;
}

SaveClassicPerks(player)
{
    perks = [];

    if (!GetDvarInt(#"shield_enh_ClassicMode", 0))
        return perks;

    foreach (perk in array(#"HasJugg", #"specialty_doubletap2", #"specialty_whoswho", #"HasElemental", #"specialty_vultureaid", #"specialty_fastreload"))
    {
        if (player OwnsPerk(perk))
            perks[perks.size] = perk;
    }

    return perks;
}

SaveElixirs(player)
{
    elixirs = [];

    if (!(isdefined(level.bgb_in_use) && level.bgb_in_use) || !isdefined(player.bgb_pack) || !isdefined(player.var_2d8082a0))
        return elixirs;

    for (i = 0; i < 4; i++)
    {
        if (!isdefined(player.bgb_pack[i]))
            continue;

        elixirs[elixirs.size] = {#Slot: i, #Name: player.bgb_pack[i], #State: player bgb_pack::function_834d35e(i), #Cooldown: player.var_2d8082a0[i]};
    }

    return elixirs;
}

// not the specialist's
SaveArmor(player)
{
    armor = [];

    foreach (key in array(#"hash_7bfec2f0ecb46104", #"hash_35c87147e29f1708"))
    {
        amount = player zm_armor::get(key);

        if (amount > 0)
            armor[armor.size] = {#Key: key, #Amount: amount};
    }

    return armor;
}

SaveEquipment(player, save)
{
    weapon = player zm_loadout::get_player_lethal_grenade();

    if (isdefined(player.var_3b55baa1) && isdefined(player.var_3b55baa1.name))
        weapon = player.var_3b55baa1;

    save.Equipment = weapon.name;
    save.Equipment_Ammo = player getweaponammoclip(weapon);
    save.Equipment_Recharge = isdefined(player.var_e01bb56) ? player.var_e01bb56 : SavePower(player, weapon);
    save.Secondary_Equipment = "none";

    if (!isdefined(player.secondary_equipment) || !isdefined(player.secondary_equipment.name))
        return;

    // the one not in hand
    weapon = player.secondary_equipment;

    if (isdefined(player.grenade_slot) && player.grenade_slot && isdefined(player.main_equipment))
        weapon = player.main_equipment;

    save.Secondary_Equipment = weapon.name;
    save.Secondary_Equipment_Ammo = player getweaponammoclip(weapon);
    save.Secondary_Equipment_Recharge = SavePower(player, weapon);
}

SavePower(player, weapon)
{
    slot = player gadgetgetslot(weapon);

    return slot >= 0 ? player gadgetpowerget(slot) : 0;
}

SaveSpecialist(player, save)
{
    if (!isdefined(player.var_fd05e363))
        return;

    save.Specialist = player.var_fd05e363.name;
    save.Specialist_Level = player.var_72d6f15d;
    save.Specialist_Recharge = SavePower(player, player.var_fd05e363);
}

SaveShield(player, save)
{
    save.HasShield = (isdefined(player.hasriotshield) && player.hasriotshield) ? 1 : 0;

    if (!save.HasShield)
        return;

    save.ShieldDurability = player damageriotshield(0);
    save.ShieldAmmo = player getweaponammoclip(player.weaponriotshield);
}
