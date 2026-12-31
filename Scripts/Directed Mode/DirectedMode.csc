detour zm_items<scripts\zm_common\zm_items.csc>::function_39e7c9dd(localclientnum, oldval, newval, bnewent, binitialsnap, fieldname, bwastimejump)
{
    if (!isdefined(self))
        return;

    self notify(#"directed_item_hl_stop");

    if (newval == 2)
    {
        self thread Directed_ItemHighlightLoop(localclientnum);
        return;
    }

    self stoprenderoverridebundle(#"hash_71fbf1094f57b910");
    self stoprenderoverridebundle("rob_sonar_set_friendly_zm");
    self stoprenderoverridebundle("rob_sonar_set_friendly_zm_ls");

    if (newval == 1)
    {
        self playrenderoverridebundle("rob_sonar_set_friendly");
        return;
    }

    self stoprenderoverridebundle("rob_sonar_set_friendly");
}

Directed_ItemHighlightLoop(localclientnum)
{
    self endon(#"death", #"entityshutdown", #"directed_item_hl_stop");

    last_los = undefined;

    while (isdefined(self))
    {
        in_los = false;
        player = function_5c10bd79(localclientnum);
        if (isdefined(player) && isalive(player))
        {
            t = bullettrace(player geteye(), self.origin + (0, 0, 8), 0, player);
            if (isdefined(t) && isdefined(t[#"fraction"]) && t[#"fraction"] >= 0.92)
                in_los = true;
        }

        if (!isdefined(last_los) || last_los != in_los)
        {
            last_los = in_los;
            if (in_los)
            {
                self stoprenderoverridebundle(#"hash_71fbf1094f57b910");
                self stoprenderoverridebundle("rob_sonar_set_friendly_zm");
                self stoprenderoverridebundle("rob_sonar_set_friendly");
            }
            else
            {
                self stoprenderoverridebundle("rob_sonar_set_friendly");
                self stoprenderoverridebundle("rob_sonar_set_friendly_zm");
                self playrenderoverridebundle(#"hash_71fbf1094f57b910");
                self function_78233d29(#"hash_71fbf1094f57b910", "", #"tintr", 0.0);
                self function_78233d29(#"hash_71fbf1094f57b910", "", #"tintg", 0.95);
                self function_78233d29(#"hash_71fbf1094f57b910", "", #"tintb", 1.0);
                self function_78233d29(#"hash_71fbf1094f57b910", "", #"alpha", 0.5);
            }
        }

        wait 0.2;
    }
}
