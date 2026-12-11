// the alternative HUDs' round change (T6Hud.Lua): the number blinks from the round's end until the next round's zombies come
AltHudRoundStart()
{
    level endon(#"end_game", #"game_ended");

    for (;;)
    {
        level waittill(#"start_of_round");
        LUINotifyEvent(#"shield_enh_round_start", 1, level.round_number);
    }
}
