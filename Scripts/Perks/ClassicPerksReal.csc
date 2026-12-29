// their own symbols at the altars too
RegisterClassicPerks()
{
    if (!GetDvarInt("shield_enh_ClassicMode", 0))
        return;

    if (!isdefined(level._custom_perks))
        return;

    foreach(type in array("jugg", "speed", "double", "vulture", "whos_who", "elemental"))
    {
        foreach(perk in ClassicIconPerks(type))
            zm_perks::function_b60f4a9f(perk, ClassicIconModel(type), ClassicIconFx(type));
    }
}

ClassicIconPerks(type)
{
    switch(type)
    {
        case "jugg": return array(#"specialty_armorvest");
        case "speed": return array(#"specialty_fastreload");
        case "double": return array(#"specialty_doubletap2", #"specialty_rof");
        case "vulture": return array(#"specialty_vultureaid");
        case "whos_who": return array(#"specialty_whoswho");
        case "elemental": return array(#"specialty_tombstone");
    }

    return [];
}

ClassicIconModel(type)
{
    switch(type)
    {
        case "jugg": return #"enh_vapor_altar_icon_jugg";
        case "speed": return #"enh_vapor_altar_icon_speed";
        case "double": return #"enh_vapor_altar_icon_double";
        case "vulture": return #"enh_vapor_altar_icon_vulture";
        case "whos_who": return #"enh_vapor_altar_icon_whos_who";
        case "elemental": return #"enh_vapor_altar_icon_elemental";
    }

    return #"tag_origin";
}

// random color for each perk
ClassicIconFx(type)
{
    if (!isdefined(level.classic_icon_fx))
    {
        level.classic_icon_fx = [];

        colors = array(#"zombie/fx8_perk_altar_symbol_ambient_quick_revive", #"zombie/fx8_perk_altar_symbol_ambient_staminup", #"zombie/fx8_perk_altar_symbol_ambient_timeslip", 
            #"zombie/fx8_perk_altar_symbol_ambient_mule_kick", #"zombie/fx8_perk_altar_symbol_ambient_dead_shot", #"zombie/fx8_perk_altar_symbol_ambient_dying_wish", 
            #"zombie/fx8_perk_altar_symbol_ambient_ethereal_razor", #"zombie/fx8_perk_altar_symbol_ambient_death_perception");

        foreach(perk in array("jugg", "speed", "double", "vulture", "whos_who", "elemental"))
        {
            i = randomint(colors.size);
            level.classic_icon_fx[perk] = colors[i];
            arrayremoveindex(colors, i);
        }
    }

    return level.classic_icon_fx[type];
}

// which machine
ClassicIconType(model)
{
    switch(model)
    {
        case #"enh_bo3_vending_jugg":
        case #"enh_bo3_vending_jugg_on":
        return "jugg";

        case #"enh_bo3_vending_speed":
        case #"enh_bo3_vending_speed_on":
        return "speed";

        case #"enh_bo3_vending_double":
        case #"enh_bo3_vending_double_on":
        return "double";

        case #"enh_bo7_vending_vulture":
        case #"enh_bo7_vending_vulture_on":
        return "vulture";

        case #"enh_bo3_vending_whos_who":
        case #"enh_bo3_vending_whos_who_on":
        return "whos_who";

        case #"enh_bo7_vending_elemental":
        case #"enh_bo7_vending_elemental_on":
        return "elemental";
    }

    return undefined;
}

// altars use it too
ClassicPerkIcon(localclientnum, oldval, newval, bnewent, binitialsnap, fieldname, bwastimejump)
{
    type = ClassicIconType(self.model);

    if (!isdefined(type))
    {
        self zm_perks::function_bb184fed(localclientnum, oldval, newval, bnewent, binitialsnap, fieldname, bwastimejump);
        return;
    }

    name = "classic_icon_" + type;

    // old one
    icon = getent(localclientnum, name, "targetname");
    if (isdefined(icon))
        icon delete();

    if (!newval)
        return;

    self thread ClassicIconThink(localclientnum, type, name, bnewent);
}

ClassicIconThink(localclientnum, type, name, quiet)
{
    self endon(#"death");

    // bo7 ones face forward
    front = anglestoright(self.angles);
    if (type == "vulture" || type == "elemental")
        front = anglestoforward(self.angles);

    dist = 24;
    height = 50;

    switch(type)
    {
        case "double":
            dist = 22;
            height = 48;
            break;

        case "vulture":
            dist = 22;
            height = 34;
            break;

        case "whos_who":
            dist = 27;
            height = 62;
            break;

        case "elemental":
            dist = 23;
            height = 34;
            break;
    }

    model = ClassicIconModel(type);
    forcestreamxmodel(model, 1, -1);

    icon = util::spawn_model(localclientnum, model, self.origin + front * dist + (0, 0, height), vectortoangles(front));
    if (!isdefined(icon))
        return;

    icon endon(#"death");
    icon.targetname = name;
    icon.home = icon.origin;
    icon playrenderoverridebundle(#"hash_16b8b568a95931e7");
    icon ClassicIconShader(0);

    while (!icon hasdobj(localclientnum))
        wait 0.05;

    perks = ClassicIconPerks(type);
    shown = 0;

    while (true)
    {
        player = function_5c10bd79(localclientnum);

        if (isdefined(player))
        {
            owned = 0;
            foreach(perk in perks)
            {
                if (player hasperk(localclientnum, perk))
                    owned = 1;
            }

            if (owned && shown)
            {
                shown = 0;
                icon thread ClassicIconTaken(localclientnum);
            }
            else if (!owned && !shown)
            {
                shown = 1;
                icon thread ClassicIconAppear(localclientnum, type, quiet);
            }

            quiet = 0;
        }

        wait 0.1;
    }
}

ClassicIconAppear(localclientnum, type, quiet)
{
    self notify(#"classic_icon");
    self endon(#"death", #"classic_icon");

    self setscale(1);
    self.origin = self.home;

    if (!isdefined(self.icon_fx))
        self.icon_fx = util::playfxontag(localclientnum, ClassicIconFx(type), self, "tag_origin");

    if (!quiet)
    {
        self ClassicIconBurst(localclientnum, #"hash_7c3a9f5103c06ff6");

        start = gettime();
        while (gettime() < start + 500)
        {
            self ClassicIconShader(mapfloat(start, start + 500, 0, 1, gettime()));
            wait 0.01;
        }
    }

    self ClassicIconShader(1);

    // float
    while (true)
    {
        self moveto(self.home + (0, 0, 1), 1.5, 0.7, 0.7);
        wait 1.5;
        self moveto(self.home - (0, 0, 1), 1.5, 0.7, 0.7);
        wait 1.5;
    }
}

ClassicIconTaken(localclientnum)
{
    self notify(#"classic_icon");
    self endon(#"death", #"classic_icon");

    if (isdefined(self.icon_fx))
    {
        killfx(localclientnum, self.icon_fx);
        self.icon_fx = undefined;
    }

    // has the buy sound
    self ClassicIconBurst(localclientnum, #"hash_57c8c9eff08ddf44");
    self moveto(self.origin - anglestoforward(self.angles) * 2, 0.5);

    start = gettime();
    while (gettime() < start + 500)
    {
        self ClassicIconShader(mapfloat(start, start + 500, 1, 0, gettime()));
        self setscale(mapfloat(start, start + 500, 1, 1.5, gettime()));
        wait 0.01;
    }

    self ClassicIconShader(0);
}

ClassicIconBurst(localclientnum, fx)
{
    forward = anglestoforward(self.angles) * 5;
    playfx(localclientnum, level._effect[fx], self.origin + (forward[0], forward[1], 3));
}

ClassicIconShader(value)
{
    self function_78233d29(#"hash_16b8b568a95931e7", "", "brightness", value);
    self function_78233d29(#"hash_16b8b568a95931e7", "", "alpha", value);
}
