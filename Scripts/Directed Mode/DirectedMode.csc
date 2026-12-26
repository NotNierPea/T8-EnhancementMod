detour zm_items<scripts\zm_common\zm_items.csc>::function_39e7c9dd(localclientnum, oldval, newval, bnewent, binitialsnap, fieldname, bwastimejump)
{
    if (!isdefined(self))
        return;

    if (newval == 2)
    {
        self playrenderoverridebundle(#"hash_30651f363ef055e9");
        self playrenderoverridebundle("rob_sonar_set_friendly_zm");
        self playrenderoverridebundle("rob_sonar_set_friendly");
        return;
    }

    self stoprenderoverridebundle(#"hash_30651f363ef055e9");
    self stoprenderoverridebundle("rob_sonar_set_friendly_zm");

    if (newval == 1)
    {
        self playrenderoverridebundle("rob_sonar_set_friendly");
        return;
    }

    self stoprenderoverridebundle("rob_sonar_set_friendly");
}
