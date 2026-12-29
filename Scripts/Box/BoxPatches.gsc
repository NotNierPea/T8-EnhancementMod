BoxPatches()
{
    if(GetDvarInt(#"shield_enh_BoxPatch", 0)) 
     thread Setup_BoxPatches();
}

Setup_BoxPatches()
{
    ShieldLog("^6Box Patches Enabled!");

    level flagsys::wait_till(#"zombie_vars_init");
    level flag::wait_till("initial_blackscreen_passed");

    foreach(chest in level.chests) chest._box_opened_by_fire_sale = undefined;
}

// slots for the menu
SendBoxSlots()
{
    first = isdefined(level.first_box_to_patch) ? level.first_box_id : 0;
    second = isdefined(level.second_box_to_patch) ? level.second_box_id : 0;
    third = isdefined(level.third_box_to_patch) ? level.third_box_id : 0;

    foreach (player in getplayers())
        player LUINotifyEvent(#"shield_enh_box_slots", 3, first, second, third);
}

// next weapon to force
TakeBoxPatch()
{
    if (!GetDvarInt(#"shield_enh_BoxPatch", 0))
        return undefined;

    if (isdefined(level.first_box_to_patch))
    {
        name = level.first_box_to_patch;
        level.first_box_to_patch = undefined;
    }
    else if (isdefined(level.second_box_to_patch))
    {
        name = level.second_box_to_patch;
        level.second_box_to_patch = undefined;
    }
    else if (isdefined(level.third_box_to_patch))
    {
        name = level.third_box_to_patch;
        level.third_box_to_patch = undefined;
    }

    if (!isdefined(name))
        return undefined;

    SendBoxSlots();

    weapon = getweapon(name);

    if (weapon == level.weaponnone)
        return undefined;

    return weapon;
}

// start of every spin
detour zm_magicbox<scripts\zm_common\zm_magicbox.gsc>::treasure_chest_should_move(chest, player)
{
    self.box_patch = TakeBoxPatch();

    // no bear
    if (isdefined(self.box_patch))
        return 0;

    return [[ @zm_magicbox<scripts\zm_common\zm_magicbox.gsc>::treasure_chest_should_move ]](chest, player);
}

// weapon it picks
detour zm_magicbox<scripts\zm_common\zm_magicbox.gsc>::function_4aa1f177(player)
{
    if (isdefined(self.box_patch))
        return self.box_patch;

    return [[ @zm_magicbox<scripts\zm_common\zm_magicbox.gsc>::function_4aa1f177 ]](player);
}

detour zm_magicbox<scripts\zm_common\zm_magicbox.gsc>::treasure_chest_give_weapon(weapon, buyer, e_chest)
{
    // owned, just give ammo
    if (isdefined(e_chest) && isdefined(e_chest.box_patch) && !zm_loadout::is_offhand_weapon(weapon) && !zm_loadout::is_hero_weapon(weapon) && self zm_weapons::has_weapon_or_upgrade(weapon))
    {
        self zm_weapons::ammo_give(weapon);
        return;
    }

    return [[ @zm_magicbox<scripts\zm_common\zm_magicbox.gsc>::treasure_chest_give_weapon ]](weapon, buyer, e_chest);
}
