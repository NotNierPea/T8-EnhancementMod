// weapons of the map, by id
EnhWeaponList()
{
    if (isdefined(level.enh_weapon_list))
        return level.enh_weapon_list;

    list = [];

    // not in the tables
    switch (BO4GetMap())
    {
        case "Tag":
        list[list.size] = NewEnhWeapon(#"ww_tesla_gun_t8", "special", 0, 1);
        break;

        case "Dead":
        list[list.size] = NewEnhWeapon(#"stake_knife", "special", 0, 1, #"shield/stake_knife");
        break;

        // same name as the normal one
        case "IX":
        list[list.size] = NewEnhWeapon(#"ww_crossbow_charged_t8", "special", 0, 1, #"zmweapon/ww_crossbow_t8_upgraded");
        break;

        case "Blood":
        list[list.size] = NewEnhWeapon(#"tomahawk_t8_upgraded", "equipment", 0, 0);
        list[list.size] = NewEnhWeapon(#"spknifeork", "special", 0, 0, #"warzone/spknifeork_t8");
        break;
    }

    // same tables the game loads
    table = #"hash_7bda40310359350e";

    switch (getdvarint(#"hash_4fdf506c770b343", 0))
    {
        case 1:
        table = #"hash_5694d3fa5334f8fe";
        break;

        case 2:
        table = #"hash_3f8d28bb3d9e9bec";
        break;
    }

    list = AddEnhWeaponTable(list, table);

    if (isdefined(level.var_d0ab70a2))
        list = AddEnhWeaponTable(list, level.var_d0ab70a2);

    level.enh_weapon_list = list;
    return list;
}

AddEnhWeaponTable(list, table)
{
    index = 0;
    row = tablelookuprow(table, index);

    while (isdefined(row))
    {
        list[list.size] = NewEnhWeapon(row[0], row[16], row[9], row[18]);

        index++;
        row = tablelookuprow(table, index);
    }

    return list;
}

NewEnhWeapon(name, type, in_box, wonder, title)
{
    entry = spawnstruct();
    entry.name = name;
    entry.type = type;
    entry.in_box = in_box;
    entry.wonder = wonder;
    entry.title = title;
    return entry;
}

// list for the menus
EnhWeaponModels(localclientnum)
{
    list = EnhWeaponList();
    has_icons = getdvarint(#"shield_weapon_icon", 0);
    root = getuimodelforcontroller(localclientnum);
    titles = [];
    count = 0;

    for (i = 0; i < list.size; i++)
    {
        entry = list[i];
        tab = EnhWeaponTab(entry);

        if (!tab)
            continue;

        weapon = getweapon(entry.name);

        if (!isdefined(weapon) || weapon == level.weaponnone)
            continue;

        title = isdefined(entry.title) ? entry.title : weapon.displayname;

        if (!isdefined(title) || title == #"")
            continue;

        // same one twice
        if (isdefined(titles[title]))
            continue;

        icon = undefined;

        if (has_icons)
        {
            icon = ShieldWeaponIcon(entry.name);

            // quest items and such
            if (!isdefined(icon) && !entry.wonder && !isdefined(entry.title))
                continue;
        }

        titles[title] = 1;
        count++;
        path = "enhWeapons.w" + count + ".";

        setuimodelvalue(createuimodel(root, path + "id"), i + 1);
        setuimodelvalue(createuimodel(root, path + "tab"), tab);
        setuimodelvalue(createuimodel(root, path + "name"), title);

        if (isdefined(icon))
            setuimodelvalue(createuimodel(root, path + "icon"), icon);
    }

    setuimodelvalue(createuimodel(root, "enhWeapons.count"), count);
    ShieldLog("[enh weapons] " + count + " of " + list.size + " listed");
}

// 0 is not listed
EnhWeaponTab(entry)
{
    // quest leftover
    if (entry.name == #"ww_blundergat_fire_t8_unfinished")
        return 0;

    if (entry.wonder)
        return 10;

    switch (entry.type)
    {
        case "ar":
        case "rifle":
        return 1;

        case "smg":
        return 2;

        case "tr":
        return 3;

        case "lmg":
        return 4;

        case "sniper":
        return 5;

        case "shotgun":
        return 6;

        case "pistol":
        return 7;

        case "equipment":
        case "shield":
        return 9;

        // only the box ones
        case "melee":
        return entry.in_box ? 8 : 0;
    }

    return 8;
}
