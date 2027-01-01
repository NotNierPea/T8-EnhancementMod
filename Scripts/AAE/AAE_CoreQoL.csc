AAE_CoreQoL_CSC_Init()
{
    clientfield::register("actor", "aae_last_zmb_hl", 1, 1, "int", &AAE_LastZombieOutlineCB, 0, 0);
}

AAE_LastZombieOutlineCB(localclientnum, oldval, newval, bnewent, binitialsnap, fieldname, bwastimejump)
{
    if (!isdefined(self))
    {
        return;
    }

    if (newval == 1 && GetDvarInt(#"shield_enh_aae_LastZmbHighlight", 0))
    {
        self playrenderoverridebundle("rob_sonar_set_friendly_zm");
        self playrenderoverridebundle("rob_sonar_set_friendly");
        return;
    }

    self stoprenderoverridebundle("rob_sonar_set_friendly_zm");
    self stoprenderoverridebundle("rob_sonar_set_friendly");
}
