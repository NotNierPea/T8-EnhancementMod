// an altar's icon: the player's colour, one of four
detour zm_perks<scripts\zm_common\zm_perks.csc>::function_bb184fed(localclientnum, oldval, newval, bnewent, binitialsnap, fieldname, bwastimejump)
{
	e_player = function_5c10bd79(localclientnum);

	if (isdefined(e_player) && e_player getentitynumber() > 3 && !isdefined(e_player.var_74eaa305))
		e_player.var_74eaa305 = 1 + e_player getentitynumber() % 4;

	return [[ @zm_perks<scripts\zm_common\zm_perks.csc>::function_bb184fed ]](localclientnum, oldval, newval, bnewent, binitialsnap, fieldname, bwastimejump);
}
