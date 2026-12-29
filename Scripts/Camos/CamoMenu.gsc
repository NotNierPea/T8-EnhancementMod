// camos picked in the menu
CamoMenuPlayer()
{
    self endon(#"disconnect");

    while(true)
    {
        if (isalive(self))
        {
            self KeepCamos();
            self SendCamoSlots();
        }

        self waittilltimeout(0.25, #"camo_changed");
    }
}

// same for the packed one
CamoKey(weapon)
{
    return zm_camos::function_264bcab7(weapon).name;
}

GetCamoPick(weapon)
{
    if (!isdefined(self.enh_camos))
        return undefined;

    return self.enh_camos[CamoKey(weapon)];
}

SetCamoPick(weapon, camo, reacts)
{
    if (!isdefined(self.enh_camos))
        self.enh_camos = [];

    self.enh_camos[CamoKey(weapon)] = {#camo:camo, #reacts:reacts};
    self ApplyCamo(weapon, camo, reacts);
    self notify(#"camo_changed");
}

ResetCamoPick(weapon)
{
    if (!isdefined(self GetCamoPick(weapon)))
        return;

    self.enh_camos[CamoKey(weapon)] = undefined;
    self ApplyCamo(weapon, self DefaultCamo(weapon), 1);
    self notify(#"camo_changed");
}

// from the loadout or pack a punch
DefaultCamo(weapon)
{
    base = zm_camos::function_264bcab7(weapon);

    if (zm_weapons::is_weapon_upgraded(weapon) && !(isdefined(self.var_3f021416) && isdefined(self.var_3f021416[base])))
        return self zm_camos::function_4f727cf5(weapon);

    return self zm_camos::function_6f75f3d3(weapon, self getbuildkitweaponoptions(base));
}

ApplyCamo(weapon, camo, reacts)
{
    if (!isdefined(camo))
        camo = 0;

    self setcamo(weapon, camo);

    if (reacts)
    {
        self activecamo::function_8d3b94ea(weapon, 1);
        return;
    }

    stage = CamoStage(camo);

    if (isdefined(stage))
        self setactivecamostage(weapon, stage);
}

// stage of a reactive camo
CamoStage(camo)
{
    name = getactivecamo(camo);

    if (!isdefined(name) || name == #"")
        return undefined;

    info = activecamo::function_3aa81e0e(getscriptbundle(name));

    if (!isdefined(info) || !isdefined(info.stages))
        return undefined;

    foreach (index, stage in info.stages)
    {
        if (isdefined(stage.var_19b6044e) && stage.var_19b6044e == camo)
            return index;
    }

    return undefined;
}

// packing and reactive ones change it
KeepCamos()
{
    if (!isdefined(self.enh_camos) || !self.enh_camos.size)
        return;

    foreach (weapon in self getweaponslistprimaries())
    {
        pick = self GetCamoPick(weapon);

        if (!isdefined(pick))
            continue;

        camo = getcamoindex(self getweaponoptions(weapon));

        if (camo == pick.camo || (pick.reacts && SameReactive(camo, pick.camo)))
            continue;

        self ApplyCamo(weapon, pick.camo, pick.reacts);
    }
}

SameReactive(first, second)
{
    name = getactivecamo(first);

    return isdefined(name) && name != #"" && name === getactivecamo(second);
}

// no stage change on a picked one
detour activecamo<scripts\core_common\activecamo_shared.gsc>::function_b9119037(activecamo)
{
    if (isdefined(activecamo.weapon))
    {
        pick = self GetCamoPick(activecamo.weapon);

        if (isdefined(pick) && !pick.reacts)
            return 0;
    }

    return self [[ @activecamo<scripts\core_common\activecamo_shared.gsc>::function_b9119037 ]](activecamo);
}

SendCamoSlots(force = 0)
{
    if (!isdefined(self.enh_camo_sent) || force)
        self.enh_camo_sent = [];

    weapons = self getweaponslistprimaries();
    held = self getcurrentweapon();

    for (slot = 0; slot < 3; slot++)
    {
        id = 0;
        camo = 0;
        flags = 0;
        weapon = weapons[slot];

        if (isdefined(weapon))
        {
            id = CamoWeaponId(weapon);
            camo = getcamoindex(self getweaponoptions(weapon));
            pick = self GetCamoPick(weapon);

            if (isdefined(pick))
                flags = pick.reacts ? 3 : 1;

            if (weapon == held)
                flags += 4;
        }

        value = id + "_" + camo + "_" + flags;

        if (self.enh_camo_sent[slot] === value)
            continue;

        self.enh_camo_sent[slot] = value;
        self LUINotifyEvent(#"shield_enh_camo_slots", 4, slot, id, camo, flags);
    }
}

// id in the weapon list, or the item id
CamoWeaponId(weapon)
{
    base = zm_weapons::get_base_weapon(weapon);

    foreach (index, entry in EnhWeaponList())
    {
        if (entry.name === base.name || entry.name === weapon.name)
            return index + 1;
    }

    item = getbaseweaponitemindex(weapons::getbaseweapon(weapon));

    return (isdefined(item) && item > 0) ? (item + 1000) : 999;
}

// 0 - 511 a look, 1000 more reacts, 2000 default
CamoMenuResponse(slot, value)
{
    weapon = self getweaponslistprimaries()[slot];

    if (!isdefined(weapon) || !isdefined(value) || value < 0)
        return;

    if (value >= 2000)
        self ResetCamoPick(weapon);
    else if (value >= 1000)
        self SetCamoPick(weapon, value - 1000, 1);
    else
        self SetCamoPick(weapon, value, 0);
}
