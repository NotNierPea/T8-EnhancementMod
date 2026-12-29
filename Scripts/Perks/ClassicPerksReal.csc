// altar icons
RegisterClassicPerks()
{
    if (!GetDvarInt("shield_enh_ClassicMode", 0))
        return;

    // no secret sauce, no icon to use
    if (!isdefined(level._custom_perks) || !isdefined(level._custom_perks[#"specialty_mystery"]))
        return;

    sauce = level._custom_perks[#"specialty_mystery"];
    perks = array(#"specialty_armorvest", #"specialty_fastreload", #"specialty_doubletap2", #"specialty_rof", #"specialty_vultureaid", #"specialty_whoswho", #"specialty_tombstone");

    foreach(perk in perks)
        zm_perks::function_b60f4a9f(perk, sauce.var_4fbc4ea9, sauce.var_347c72d2);
}
