// classic perks as game perks, only in classic mode

DoubleTapPerk()
{
    return GetDvarInt("shield_enh_ClassicMode_DoubleTab2", 0) ? #"specialty_doubletap2" : #"specialty_rof";
}

// 2.0 has its own icon
DoubleTapItem()
{
    return GetDvarInt("shield_enh_ClassicMode_DoubleTab2", 0) ? #"perk_classic_double2" : #"perk_classic_double";
}

// old name to game perk
ClassicPerkKey(name)
{
    switch(name)
    {
        case #"HasJugg":
        return #"specialty_armorvest";

        case #"HasElemental":
        return #"specialty_tombstone";

        case #"specialty_doubletap2":
        case #"specialty_rof":
        return DoubleTapPerk();
    }

    return name;
}

IsClassicPerk(perk)
{
    return isDefined(ClassicPerkType(perk));
}

RegisterClassicPerks()
{
    if (!GetDvarInt(#"shield_enh_ClassicMode", 0))
        return;

    RegisterClassicPerk("jugg", #"specialty_armorvest", #"perk_classic_jugg", 2500, #"shield/jugg_buy", &GiveJugg, &TakeJugg);
    RegisterClassicPerk("speed", #"specialty_fastreload", #"perk_classic_speed", 3000, #"shield/speed_buy");
    RegisterClassicPerk("double", DoubleTapPerk(), DoubleTapItem(), 2000, #"shield/double_buy");
    RegisterClassicPerk("vulture", #"specialty_vultureaid", #"perk_classic_vulture", 3000, #"shield/vulture_buy", &GiveVulture, &TakeVulture);
    RegisterClassicPerk("whos_who", #"specialty_whoswho", #"perk_classic_whos_who", 2000, #"shield/whos_who_buy");
    RegisterClassicPerk("elemental", #"specialty_tombstone", #"perk_classic_elemental", 2500, #"shield/elemental_buy", &GiveElemental, &TakeElemental);

    callback::on_connect(&ClassicPerksConnect);
}

RegisterClassicPerk(type, perk, alias, cost, hint, func_give = undefined, func_take = undefined)
{
    zm_perks::register_perk_basic_info(perk, alias, cost, hint, getweapon("enh_perk_bottle_" + type), getweapon("enh_perk_totem_" + type));
    zm_perks::register_perk_threads(perk, func_give, func_take);

    // not for the all perks achievement
    if (isDefined(level.var_fa3df1eb))
        arrayremovevalue(level.var_fa3df1eb, perk);
}

ClassicPerksConnect()
{
    if (!isDefined(self.HasJugg))
        self.HasJugg = false;

    if (!isDefined(self.HasElemental))
        self.HasElemental = false;

    self thread ExtraPerksWatcher();
}

// lost an extra perk, move the icons
ExtraPerksWatcher()
{
    self endon(#"disconnect");

    level flag::wait_till("initial_blackscreen_passed");

    // old ones from a restart
    for (i = 13; i < 24; i++)
    {
        if (!isDefined(self.var_67ba1237) || i >= self.var_67ba1237.size)
            self SendExtraPerk(i, 0, 0);
    }

    while(true)
    {
        self waittill(#"hash_648c7603829277a1");
        wait 0.05;

        self MoveExtraPerks();
    }
}

MoveExtraPerks()
{
    if (!isDefined(self.var_67ba1237))
        return;

    fields = array(".itemIndex", ".state", ".progress", ".chargeCount", ".timerActive", ".specialEffectActive");
    perks = [];
    slots = [];

    foreach(perk in self.var_67ba1237)
    {
        index = perks.size;
        alias = level._custom_perks[perk].alias;
        old = self.var_eabca645[alias];

        if (isDefined(old) && old != index)
        {
            state = 1;
            if (isDefined(self.enh_perk_states) && isDefined(self.enh_perk_states[alias]))
                state = self.enh_perk_states[alias];

            if (index >= 13)
            {
                self SendExtraPerk(index, getitemindexfromref(alias), state);
            }
            else if (old < 13)
            {
                foreach(field in fields)
                    self clientfield::set_player_uimodel("hudItems.extraPerkVapor." + index + field, self clientfield::get_player_uimodel("hudItems.extraPerkVapor." + old + field));
            }
            else
            {
                foreach(field in fields)
                    self clientfield::set_player_uimodel("hudItems.extraPerkVapor." + index + field, 0);

                self clientfield::set_player_uimodel("hudItems.extraPerkVapor." + index + ".itemIndex", getitemindexfromref(alias));
                self clientfield::set_player_uimodel("hudItems.extraPerkVapor." + index + ".state", state);
            }
        }

        perks[index] = perk;
        slots[alias] = index;
    }

    for (i = perks.size; i < 13; i++)
        self clientfield::set_player_uimodel("hudItems.extraPerkVapor." + i + ".state", 0);

    // the sent ones too
    last = 0;
    foreach(index in self.var_eabca645)
        last = (index > last) ? index : last;

    for (i = (perks.size > 13) ? perks.size : 13; i <= last + 1; i++)
        self SendExtraPerk(i, 0, 0);

    self.var_67ba1237 = perks;
    self.var_eabca645 = slots;
    self.var_ab375b18 = perks.size;
}

// in his slot or as an extra
GivePerkClassic(perk)
{
    foreach(n_slot, slot_perk in self.var_c27f1e90)
    {
        if (n_slot < 4 && slot_perk === perk)
        {
            self.var_47654123[n_slot] = 0;
            self thread zm_perks::function_9bdf581f(perk, n_slot);
            return;
        }
    }

    self GiveExtraPerkClassic(perk);
}

GiveExtraPerkClassic(perk, no_count = 0)
{
    if (isinarray(self.var_67ba1237, perk))
        return;

    self perks::perk_setperk(perk);

    if (!no_count)
        self.num_perks++;

    alias = level._custom_perks[perk].alias;

    self.var_67ba1237[self.var_67ba1237.size] = perk;
    self.var_eabca645[alias] = self.var_ab375b18;
    self.var_ab375b18++;

    if (!self SetExtraPerkState(alias, 1))
    {
        self zm_perks::function_2ac7579(-1, 1, alias);
        self zm_perks::function_81bc6765(-1, alias);
    }

    if (isDefined(level._custom_perks[perk].player_thread_give))
        self thread [[ level._custom_perks[perk].player_thread_give ]]();

    self notify(#"perk_acquired", {#var_16c042b8:perk});
    self thread zm_perks::perk_think(perk);
}

GiveJugg()
{
    if (isDefined(self.HasJugg) && self.HasJugg)
        return;

    self.HasJugg = true;

    self player::function_2a67df65(#"enh_jugg", 150);
    self setmaxhealth(self.var_66cb03ad);
    self zm_utility::set_max_health();
}

TakeJugg(b_pause, str_perk, str_result, n_slot)
{
    if (!isDefined(self.HasJugg) || !self.HasJugg)
        return;

    self.HasJugg = false;

    self player::function_b933de24(#"enh_jugg");
    self setmaxhealth(self.var_66cb03ad);
}

GiveVulture()
{
    self notify(#"stop_updating_vulture");
    self thread VultureAidLogic();
}

TakeVulture(b_pause, str_perk, str_result, n_slot)
{
    self notify(#"stop_updating_vulture");

    // remove objectives..
    if (isDefined(level.VultureObjects))
    {
        foreach(obj in level.VultureObjects)
            self LUINotifyEvent(#"enhancement_vulture_visibility", 2, 3, obj.n_obj_id);
    }
}

GiveElemental()
{
    self.HasElemental = true;
}

TakeElemental(b_pause, str_perk, str_result, n_slot)
{
    self.HasElemental = false;
}

detour zm_perks<scripts\zm_common\zm_perks.gsc>::function_a7ae070c(perk, no_count = 0)
{
    if (!IsClassicPerk(perk))
        return [[ @zm_perks<scripts\zm_common\zm_perks.gsc>::function_a7ae070c ]](perk, no_count);

    self GiveExtraPerkClassic(perk, no_count);
}

// slot 4 has no modifier for them
detour zm_perks<scripts\zm_common\zm_perks.gsc>::function_44915d1(perk, n_slot)
{
    if (n_slot != 3 || !IsClassicPerk(perk))
        return [[ @zm_perks<scripts\zm_common\zm_perks.gsc>::function_44915d1 ]](perk, n_slot);

    cost = level._custom_perks[perk].cost;

    if (isDefined(level.var_1f3f3e7b))
        cost = [[ level.var_1f3f3e7b ]](cost, n_slot);

    return cost;
}

detour zm_custom<scripts\zm_common\zm_customgame.gsc>::function_d9f0defb(perk)
{
    if (isDefined(perk) && IsClassicPerk(perk))
        return zm_custom::function_901b751c(#"zmperksactive");

    return [[ @zm_custom<scripts\zm_common\zm_customgame.gsc>::function_d9f0defb ]](perk);
}
