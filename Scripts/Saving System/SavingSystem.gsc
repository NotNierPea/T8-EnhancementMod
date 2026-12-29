SaveGames()
{
    setDvar(#"shield_enh_SaveGame", 0);

    level thread SaveLoop();
    level thread LoadSave();
}

SaveName(slot)
{
    if (slot == 1)
        return "EnhGameSave";

    return "EnhGameSave_" + slot;
}

SaveSlot()
{
    slot = GetDvarInt(#"shield_enh_SaveSlot", 1);

    return (slot < 1 || slot > 5) ? 1 : slot;
}

// save picked in the menu
SaveToLoad()
{
    if (!GetDvarInt("shield_enh_SaveGame_Load", 0) || BO4CustomMap())
        return undefined;

    if (isdefined(level.enh_save))
        return level.enh_save;

    save = ShieldFromJson(SaveName(GetDvarInt(#"shield_enh_SaveSlot_Load", 1)));

    if (!isdefined(save) || !isdefined(save.map) || save.map != GetMapID())
        return undefined;

    level.enh_save = save;
    return save;
}

SaveMessage(text)
{
    ShieldLog("[save] " + text);

    foreach (player in getplayers())
        player iPrintLn(text);
}

// why it can't save
SaveBlocked(player)
{
    if (BO4CustomMap())
        return "^1Saving is not supported on custom maps";

    if (getplayers().size != 1)
        return "^1Saving is for solo only";

    if (isdefined(level.enh_loading))
        return "^1Still loading a save";

    if (GetDvarInt(#"shield_enh_Practice_Bosses", 0) && !isdefined(level.enh_save))
        return "^1Can't save in boss practice";

    if (!level flag::get("initial_blackscreen_passed"))
        return "^1Wait for the match to start";

    if (!isalive(player) || player laststand::player_is_in_laststand())
        return "^1Can't save while down";

    if (isdefined(player.InWhosWhoLogic) && player.InWhosWhoLogic)
        return "^1Can't save in Who's Who";

    // ix can restart it
    if (InBossFight() && BO4GetMap() != "IX")
        return "^1Can't save in a boss fight";

    return undefined;
}

SaveLoop()
{
    level endon(#"end_game");

    while(true)
    {
        wait 0.25;

        if (!GetDvarInt(#"shield_enh_SaveGame", 0))
            continue;

        setDvar(#"shield_enh_SaveGame", 0);

        player = getplayers()[0];

        if (!isdefined(player))
            continue;

        blocked = SaveBlocked(player);

        if (isdefined(blocked))
        {
            SaveMessage(blocked);
            continue;
        }

        slot = SaveSlot();
        WriteSave(player, slot);
        SaveMessage("^2Saved to slot " + slot);
    }
}
