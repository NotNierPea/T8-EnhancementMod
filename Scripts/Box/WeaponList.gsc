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

// id from the menus
EnhWeaponName(id)
{
    list = EnhWeaponList();

    if (!isdefined(id) || id < 1 || id > list.size)
        return undefined;

    return list[id - 1].name;
}
