// more than four players: what the game's common scripts need

// the fields the engine only has for four players, or whose bits can't hold a later player's number
MorePlayersFields()
{
	if (!MorePlayersOn())
		return;

	level.enh_field_limits = [];
	level.enh_field_limits["" + #"zombie_spectral_key_stun"] = 7;
	level.enh_field_limits["" + #"hash_51657261e835ac7c"] = 7;
	level.enh_field_limits["" + #"hash_5208f90a0114c9e"] = 7;
	level.enh_field_limits["" + #"hash_7e5c581ade235dfc"] = 7;
	level.enh_field_limits["" + #"hash_51b05e5d116438a9"] = 4;
	level.enh_field_limits["monument_eyes"] = 7;
}

detour clientfield<scripts\core_common\clientfield_shared.gsc>::set(str_field_name, n_value)
{
	if (isdefined(level.enh_field_limits) && isdefined(str_field_name) && isdefined(level.enh_field_limits[str_field_name]))
	{
		if (isint(n_value) && n_value > level.enh_field_limits[str_field_name])
			n_value = 1 + (n_value - 1) % 4;
	}

	return [[ @clientfield<scripts\core_common\clientfield_shared.gsc>::set ]](str_field_name, n_value);
}

// PlayerList.client<n>.*: there for four players
MorePlayersNoField(str_field_name)
{
	if (!MorePlayersOn() || !isstring(str_field_name))
		return false;

	a_str = strtok(str_field_name, ".");

	if (a_str.size < 2 || a_str[0] != "PlayerList" || a_str[1].size < 7)
		return false;

	return int(getsubstr(a_str[1], 6)) > 3;
}

detour clientfield<scripts\core_common\clientfield_shared.gsc>::set_world_uimodel(str_field_name, n_value)
{
	if (MorePlayersNoField(str_field_name))
		return;

	return [[ @clientfield<scripts\core_common\clientfield_shared.gsc>::set_world_uimodel ]](str_field_name, n_value);
}

detour clientfield<scripts\core_common\clientfield_shared.gsc>::increment_world_uimodel(str_field_name)
{
	if (MorePlayersNoField(str_field_name))
		return;

	return [[ @clientfield<scripts\core_common\clientfield_shared.gsc>::increment_world_uimodel ]](str_field_name);
}

// the scenes' in_igc field has four bits, one a player
detour scene<scripts\core_common\scene_shared.gsc>::set_igc_active(b_in_igc, str_scene_name)
{
	if (!MorePlayersOn() || self getentitynumber() < 4)
		return [[ @scene<scripts\core_common\scene_shared.gsc>::set_igc_active ]](b_in_igc, str_scene_name);

	self.enh_in_igc = isdefined(b_in_igc) && b_in_igc;

	if (self.enh_in_igc)
		self notify(#"scene_igc_shot_started", {#str_scene:str_scene_name});
	else
		self notify(#"hash_684b272680aa2ed", {#str_scene:str_scene_name});

	[[ @scene<scripts\core_common\scene_shared.gsc>::updateigcviewtime ]](self.enh_in_igc);
}

detour scene<scripts\core_common\scene_shared.gsc>::is_igc_active()
{
	if (!MorePlayersOn() || self getentitynumber() < 4)
		return [[ @scene<scripts\core_common\scene_shared.gsc>::is_igc_active ]]();

	return isdefined(self.enh_in_igc) && self.enh_in_igc;
}

// the trials' failed players: four bits
detour zm_trial_util<scripts\zm_common\zm_trial_util.gsc>::function_1e223bce(players)
{
	if (!MorePlayersOn())
		return [[ @zm_trial_util<scripts\zm_common\zm_trial_util.gsc>::function_1e223bce ]](players);

	n_bits = 0;

	foreach (player in players)
	{
		if (player getentitynumber() < 4)
			n_bits |= 1 << player getentitynumber();
	}

	return n_bits;
}

detour zm_trial_util<scripts\zm_common\zm_trial_util.gsc>::function_85d088ed(player)
{
	if (MorePlayersOn() && player getentitynumber() > 3)
		return 0;

	return [[ @zm_trial_util<scripts\zm_common\zm_trial_util.gsc>::function_85d088ed ]](player);
}

// an altar's icon: the player's colour, one of four
detour zm_perks<scripts\zm_common\zm_perks.gsc>::function_fb633f9d(n_slot, n_state)
{
	if (!isdefined(self) || !MorePlayersOn() || n_state != 0 || self getentitynumber() < 4)
		return [[ @zm_perks<scripts\zm_common\zm_perks.gsc>::function_fb633f9d ]](n_slot, n_state);

	if (!isdefined(level.a_str_vapors) || !isdefined(self.var_c27f1e90) || !isinarray(level.a_str_vapors, self.var_c27f1e90[n_slot]))
		return;

	switch (n_slot)
	{
	case 0:
		str_field = "" + #"hash_35fe26fc5cb223b3";
		break;
	case 1:
		str_field = "" + #"hash_6fb426c48a4877e0";
		break;
	case 2:
		str_field = "" + #"hash_345845080e40675d";
		break;
	case 3:
		str_field = "" + #"hash_1da6660f0414562";
		break;
	}

	if (isdefined(str_field) && level [[ @zm_perks<scripts\zm_common\zm_perks.gsc>::function_adc671f5 ]](n_slot))
		self clientfield::set_to_player(str_field, 1 + self getentitynumber() % 4);
}

// the zeus bird: only looked at as on or off
detour zm_perks<scripts\zm_common\zm_perks.gsc>::function_c99f4d81(var_c188cf87, var_59ad3e22)
{
	if (!MorePlayersOn() || self getentitynumber() < 4)
		return [[ @zm_perks<scripts\zm_common\zm_perks.gsc>::function_c99f4d81 ]](var_c188cf87, var_59ad3e22);

	self endon(#"death", #"disconnect");
	b_set = false;

	while ([[ @zm_perks<scripts\zm_common\zm_perks.gsc>::function_66c0d837 ]](self, var_c188cf87, var_59ad3e22))
	{
		if (!b_set)
		{
			b_set = true;
			level.var_223d9df6 = self;
			self clientfield::set("" + #"hash_222c3403d2641ea6", 1);
		}

		wait 1;
	}

	self clientfield::set("" + #"hash_222c3403d2641ea6", 0);
	level.var_223d9df6 = undefined;
}

// the first four of the players for the rest of this frame, for a script that counts them with nothing past four
FourPlayers()
{
	if (!MorePlayersOn() || isdefined(level.enh_all_players) || level.players.size <= 4)
		return;

	level.enh_all_players = level.players;
	level.enh_all_active_players = level.activeplayers;
	level.players = FirstFour(level.players);
	level.activeplayers = FirstFour(level.activeplayers);
	level thread FourPlayersOver();
}

FirstFour(a_players)
{
	a_four = [];

	if (!isarray(a_players))
		return a_four;

	foreach (player in a_players)
	{
		if (isdefined(player) && a_four.size < 4)
			a_four[a_four.size] = player;
	}

	return a_four;
}

FourPlayersOver()
{
	waittillframeend;

	level.players = AllPlayers(level.enh_all_players, level.players);
	level.activeplayers = AllPlayers(level.enh_all_active_players, level.activeplayers);
	level.enh_all_players = undefined;
	level.enh_all_active_players = undefined;
}

// (and who came in that same frame)
AllPlayers(a_all, a_now)
{
	a_players = [];

	foreach (player in a_all)
	{
		if (isdefined(player))
			a_players[a_players.size] = player;
	}

	foreach (player in a_now)
	{
		if (isdefined(player) && !isinarray(a_players, player))
			a_players[a_players.size] = player;
	}

	return a_players;
}

// players counted for a quest that has four of something
QuestPlayers()
{
	return int(min(4, util::get_active_players().size));
}

// one more place beside one of the game's four, for the players after
MorePlaceCopy(s_base, n_ring)
{
	if (!isdefined(s_base.enh_copies))
		s_base.enh_copies = [];

	if (isdefined(s_base.enh_copies[n_ring]))
		return s_base.enh_copies[n_ring];

	s_place = spawnstruct();
	s_place.angles = isdefined(s_base.angles) ? s_base.angles : (0, 0, 0);
	s_place.origin = MorePlaceOrigin(s_base.origin, s_place.angles, n_ring);
	s_place.targetname = s_base.targetname;
	s_place.target = s_base.target;
	s_place.script_noteworthy = s_base.script_noteworthy;
	s_place.script_string = s_base.script_string;
	s_place.script_teleport = s_base.script_teleport;
	s_place.script_allow_vehicle = s_base.script_allow_vehicle;
	s_place.script_int = s_base.script_int;
	s_base.enh_copies[n_ring] = s_place;
	return s_place;
}

// 38 right, left or behind, on the ground players can walk on
MorePlaceOrigin(v_base, v_angles, n_ring)
{
	v_yaw = (0, v_angles[1], 0);

	if (n_ring == 1)
		v_side = anglestoright(v_yaw) * 38;
	else if (n_ring == 2)
		v_side = anglestoright(v_yaw) * -38;
	else
		v_side = anglestoforward(v_yaw) * -38;

	v_ground = getclosestpointonnavmesh(v_base + v_side, 60, 16);

	if (isdefined(v_ground) && abs(v_ground[2] - v_base[2]) < 50 && distance2dsquared(v_ground, v_base) > 400)
		return v_ground + (0, 0, 2);

	return v_base + v_side * 0.4;
}

// the places with more after them, a new array
MorePlacesIn(a_places, n_wanted = 16)
{
	if (!isarray(a_places) || !a_places.size || a_places.size >= n_wanted)
		return a_places;

	a_more = arraycopy(a_places);
	n_base = a_places.size;

	for (i = n_base; i < n_wanted; i++)
		a_more[i] = MorePlaceCopy(a_places[i % n_base], int(i / n_base));

	return a_more;
}

// the places struct::get_array gives for a name with more after them; b_numbers: their numbers (script_int) go on too
MorePlaces(str_name, str_key = "targetname", b_numbers = false)
{
	if (!MorePlayersOn())
		return;

	a_places = struct::get_array(str_name, str_key);

	if (!a_places.size || a_places.size >= 16)
		return;

	n_base = a_places.size;
	a_more = MorePlacesIn(a_places, 16);

	for (i = n_base; i < a_more.size; i++)
	{
		if (b_numbers && isdefined(a_more[i].script_int))
			a_more[i].script_int = a_places[i % n_base].script_int + n_base * int(i / n_base);

		level.var_77fe0a41[str_key][str_name][i] = a_more[i];
	}
}

// a player's place in an array made for four
PlayerPlace(a_places)
{
	if (!isarray(a_places) || !a_places.size)
		return undefined;

	a_more = MorePlacesIn(a_places, 16);
	return a_more[self getentitynumber() % a_more.size];
}

// teleport::team moved no one with more players than places
detour teleport<scripts\core_common\teleport_shared.gsc>::team(kvp, var_dad37549, var_b095575e = 0)
{
	if (!MorePlayersOn())
		return [[ @teleport<scripts\core_common\teleport_shared.gsc>::team ]](kvp, var_dad37549, var_b095575e);

	[[ @teleport<scripts\core_common\teleport_shared.gsc>::function_1d2a3300 ]]();

	if (!isdefined(level.enh_teleports))
	{
		level.enh_teleports = true;
		a_groups = [];

		foreach (s_place in arraycopy(level.a_s_teleport_players))
		{
			if (!isdefined(s_place.targetname))
				continue;

			if (!isdefined(a_groups[s_place.targetname]))
				a_groups[s_place.targetname] = [];

			a_groups[s_place.targetname][a_groups[s_place.targetname].size] = s_place;
		}

		foreach (a_group in a_groups)
		{
			a_more = MorePlacesIn(a_group, 16);

			for (i = a_group.size; i < a_more.size; i++)
				level.a_s_teleport_players[level.a_s_teleport_players.size] = a_more[i];
		}
	}

	b_done = [[ @teleport<scripts\core_common\teleport_shared.gsc>::team ]](kvp, var_dad37549, var_b095575e);

	// (the game clears only its own)
	foreach (s_place in level.a_s_teleport_players)
		s_place.b_used = undefined;

	return b_done;
}

// a player's number in the match, which only ever counted up (a fifth to have joined was past everything)
detour zm_player<scripts\zm_common\zm_player.gsc>::updateplayernum(player)
{
	if (!MorePlayersOn())
		return [[ @zm_player<scripts\zm_common\zm_player.gsc>::updateplayernum ]](player);

	player.playernum = player getentitynumber();
}

// the starts
detour zm_player<scripts\zm_common\zm_player.gsc>::getfreespawnpoint(spawnpoints, player)
{
	if (MorePlayersOn() && isarray(spawnpoints))
		spawnpoints = MorePlacesIn(spawnpoints, 16);

	return [[ @zm_player<scripts\zm_common\zm_player.gsc>::getfreespawnpoint ]](spawnpoints, player);
}

// where a player comes back
detour zm_player<scripts\zm_common\zm_player.gsc>::get_valid_spawn_location(revivee, spawn_points, closest_group, return_struct)
{
	if (MorePlayersOn() && isdefined(spawn_points[closest_group]) && isdefined(spawn_points[closest_group].target))
		MorePlaces(spawn_points[closest_group].target, "targetname");

	return [[ @zm_player<scripts\zm_common\zm_player.gsc>::get_valid_spawn_location ]](revivee, spawn_points, closest_group, return_struct);
}

// the four places of a fast travel's end: a free one, else beside
detour zm_fasttravel<scripts\zm_common\zm_fasttravel.gsc>::function_d4fbc062(var_6a4c362c)
{
	if (!MorePlayersOn())
		return [[ @zm_fasttravel<scripts\zm_common\zm_fasttravel.gsc>::function_d4fbc062 ]](var_6a4c362c);

	a_places = MorePlacesIn(var_6a4c362c, 16);
	a_players = getplayers();
	n_first = self getentitynumber();

	for (i = 0; i < a_places.size; i++)
	{
		s_place = a_places[(n_first + i) % a_places.size];

		if (isdefined(s_place) && self [[ @zm_fasttravel<scripts\zm_common\zm_fasttravel.gsc>::function_60d91d03 ]](s_place, a_players))
			return s_place;
	}

	return a_places[n_first % a_places.size];
}

// fast travel has four ways in: the next one free is waited for (the points were taken and nothing happened)
detour zm_fasttravel<scripts\zm_common\zm_fasttravel.gsc>::function_de173abb(str_loc)
{
	if (!MorePlayersOn())
		return [[ @zm_fasttravel<scripts\zm_common\zm_fasttravel.gsc>::function_de173abb ]](str_loc);

	self endon(#"death", #"disconnect");
	n_end = gettime() + 15000;

	while (gettime() < n_end)
	{
		for (i = 0; i < level.a_b_ziplines.size; i++)
		{
			if (level.a_b_ziplines[i] == 0)
			{
				level.a_b_ziplines[i] = 1;
				return i;
			}
		}

		wait 0.25;
	}

	return undefined;
}

// a zombie's target: of the four nearest players (a path to each was looked for, for every zombie)
detour zm_utility<scripts\zm_common\zm_utility.gsc>::function_c52e1749(origin, players)
{
	if (!MorePlayersOn() || !isarray(players) || players.size <= 4)
		return [[ @zm_utility<scripts\zm_common\zm_utility.gsc>::function_c52e1749 ]](origin, players);

	a_sorted = arraysortclosest(players, origin);
	a_near = [];

	foreach (player in a_sorted)
	{
		a_near[a_near.size] = player;

		if (a_near.size < 4)
			continue;

		e_target = self [[ @zm_utility<scripts\zm_common\zm_utility.gsc>::function_c52e1749 ]](origin, a_near);

		if (isdefined(e_target) || isdefined(self.zombie_poi))
			return e_target;

		a_near = [];
	}

	if (a_near.size)
		return self [[ @zm_utility<scripts\zm_common\zm_utility.gsc>::function_c52e1749 ]](origin, a_near);
}

// the way to each player, zone by zone: one look for all the players of a zone
detour zm_zonemgr<scripts\zm_common\zm_zonemgr.gsc>::function_d4cf2b9b(force_update = 0)
{
	if (!MorePlayersOn())
		return [[ @zm_zonemgr<scripts\zm_common\zm_zonemgr.gsc>::function_d4cf2b9b ]](force_update);

	if (!getdvarint(#"zm_zone_pathing", 1))
		return;

	if (force_update || !isdefined(level.zone_paths))
		level.zone_paths = [];

	a_paths = [];
	a_by_zone = [];

	foreach (player in getplayers())
	{
		if (player.sessionstate === "spectator")
			continue;

		n_player = player getentitynumber();
		str_zone = player zm_zonemgr::get_player_zone();

		if (!isdefined(str_zone) || !isdefined(level.zones[str_zone]))
			continue;

		if (isdefined(a_by_zone[str_zone]))
		{
			a_paths[n_player] = a_by_zone[str_zone];
			continue;
		}

		if (isdefined(level.zone_paths[n_player]) && isdefined(level.zone_paths[n_player][str_zone]) && level.zone_paths[n_player][str_zone].cost == 0)
		{
			a_paths[n_player] = level.zone_paths[n_player];
			a_by_zone[str_zone] = a_paths[n_player];
			continue;
		}

		zone = level.zones[str_zone];
		a_found = [];
		a_found[zone.name] = spawnstruct();
		a_found[zone.name].cost = 0;
		a_queue = [];
		a_queue[0] = zone.name;

		for (n_next = 0; n_next < a_queue.size; n_next++)
		{
			zone = level.zones[a_queue[n_next]];

			if (isdefined(zone.var_d68ef0f9) && zone.var_d68ef0f9)
				continue;

			n_cost = a_found[zone.name].cost + 1;

			foreach (str_adjacent, adjacent_zone in zone.adjacent_zones)
			{
				if (isdefined(a_found[str_adjacent]) || (isdefined(level.zones[str_adjacent].var_d68ef0f9) && level.zones[str_adjacent].var_d68ef0f9))
					continue;

				if (adjacent_zone.is_connected)
				{
					s_way = spawnstruct();
					s_way.to_zone = zone.name;
					s_way.cost = n_cost;
					a_found[str_adjacent] = s_way;
					a_queue[a_queue.size] = str_adjacent;
				}
			}
		}

		a_paths[n_player] = a_found;
		a_by_zone[str_zone] = a_found;
	}

	level.zone_paths = a_paths;
}

// the characters' remarks about zombies behind and around them: each looks at every zombie every second
detour zm_audio<scripts\zm_common\zm_audio.gsc>::zombie_behind_vox()
{
	if (MorePlayersOn() && (isbot(self) || self getentitynumber() > 7))
		return;

	return [[ @zm_audio<scripts\zm_common\zm_audio.gsc>::zombie_behind_vox ]]();
}

detour zm_audio<scripts\zm_common\zm_audio.gsc>::oh_shit_vox()
{
	if (MorePlayersOn() && (isbot(self) || self getentitynumber() > 7))
		return;

	return [[ @zm_audio<scripts\zm_common\zm_audio.gsc>::oh_shit_vox ]]();
}

// the water's breaths, looked for every frame
detour zm_audio<scripts\zm_common\zm_audio.gsc>::water_vox()
{
	if (MorePlayersOn() && isbot(self))
		return;

	return [[ @zm_audio<scripts\zm_common\zm_audio.gsc>::water_vox ]]();
}

// the special enemies' numbers: the count of four players for more (nothing at all with five)
MorePlayersCount(n_count, n_four)
{
	return isdefined(n_count) ? n_count : n_four;
}

detour bat<scripts\zm\ai\zm_ai_bat.gsc>::function_133e1e25()
{
	return MorePlayersCount([[ @bat<scripts\zm\ai\zm_ai_bat.gsc>::function_133e1e25 ]](), 10);
}

detour zm_ai_nosferatu<scripts\zm\ai\zm_ai_nosferatu.gsc>::function_fc977dee()
{
	return MorePlayersCount([[ @zm_ai_nosferatu<scripts\zm\ai\zm_ai_nosferatu.gsc>::function_fc977dee ]](), 10);
}

detour zm_ai_stoker<scripts\zm\ai\zm_ai_stoker.gsc>::function_6dd277e7()
{
	return MorePlayersCount([[ @zm_ai_stoker<scripts\zm\ai\zm_ai_stoker.gsc>::function_6dd277e7 ]](), 3);
}

detour zombie_werewolf_util<scripts\zm_common\util\ai_werewolf_util.gsc>::function_1f269f0f()
{
	return MorePlayersCount([[ @zombie_werewolf_util<scripts\zm_common\util\ai_werewolf_util.gsc>::function_1f269f0f ]](), 3);
}

detour namespace_a9aa9d72<script_668c4fbb94671fb4>::function_8f06b9dc()
{
	return MorePlayersCount([[ @namespace_a9aa9d72<script_668c4fbb94671fb4.gsc>::function_8f06b9dc ]](), 6);
}

detour namespace_a9aa9d72<script_668c4fbb94671fb4>::function_7edf3657(var_3cd5bf76)
{
	if (util::get_players().size > 4)
		return var_3cd5bf76 >= 6;

	return [[ @namespace_a9aa9d72<script_668c4fbb94671fb4.gsc>::function_7edf3657 ]](var_3cd5bf76);
}

detour zm_trial_repair_boards<scripts\zm_common\trials\zm_trial_repair_boards.gsc>::on_begin(var_60bdad5f, var_36c3cc24, var_4ee27b15, var_3bc46181, var_1f6e1e99)
{
	FourPlayers();
	return [[ @zm_trial_repair_boards<scripts\zm_common\trials\zm_trial_repair_boards.gsc>::on_begin ]](var_60bdad5f, var_36c3cc24, var_4ee27b15, var_3bc46181, var_1f6e1e99);
}

// the trials that bring back players in places made for four
detour zm_trial_red_boss_fight<scripts\zm_common\trials\zm_trial_red_boss_fight.gsc>::function_7d23aaf2(player, var_feed7374)
{
	MorePlaces("s_boss_arena_teleport");
	return [[ @zm_trial_red_boss_fight<scripts\zm_common\trials\zm_trial_red_boss_fight.gsc>::function_7d23aaf2 ]](player, var_feed7374);
}

detour zm_trial_towers_boss<scripts\zm_common\trials\zm_trial_towers_boss.gsc>::function_8318a404()
{
	MorePlaces("s_zm_towers_port_to_boss");
	return [[ @zm_trial_towers_boss<scripts\zm_common\trials\zm_trial_towers_boss.gsc>::function_8318a404 ]]();
}

// a player past the fourth is being revived: their revive icon's text and ring (MorePlayersHud.Lua), the engine's are for clients 0 to 3
MorePlayersReviving(n_player, n_reviver, n_time, n_done)
{
	foreach (player in getplayers())
	{
		if (!isbot(player))
			player luinotifyevent(#"enh_reviving", 4, n_player, n_reviver, n_time, n_done);
	}
}

detour zm_laststand<scripts\zm_common\zm_laststand.gsc>::revive_do_revive(e_revivee, w_reviver, w_revive_tool, t_secondary)
{
	if (!isplayer(e_revivee) || e_revivee getentitynumber() <= 3)
		return [[ @zm_laststand<scripts\zm_common\zm_laststand.gsc>::revive_do_revive ]](e_revivee, w_reviver, w_revive_tool, t_secondary);

	n_player = e_revivee getentitynumber();
	n_time = self zm_laststand::revive_get_revive_time(e_revivee);
	n_done = 0;

	if (isdefined(e_revivee.var_6fc48a11) && n_time > 0)
		n_done = e_revivee.var_6fc48a11 / n_time;

	if (n_done < 0)
		n_done = 0;

	MorePlayersReviving(n_player, self getentitynumber() + 1, int(n_time * 1000), int(n_done * 1000));
	revived = [[ @zm_laststand<scripts\zm_common\zm_laststand.gsc>::revive_do_revive ]](e_revivee, w_reviver, w_revive_tool, t_secondary);
	MorePlayersReviving(n_player, 0, 0, 0);
	return revived;
}

// a player past the fourth went down: their revive icon (MorePlayersHud.Lua), told by the server as far players aren't in a client's snapshot
MorePlayersLaststand()
{
	if (MorePlayersOn() && self getentitynumber() > 3)
		level thread MorePlayersDown(self, self getentitynumber());
}

MorePlayersDown(player, n_player)
{
	level notify("enh_down_" + n_player);
	level endon("enh_down_" + n_player);

	// (the time is set after the callback)
	waitframe(1);

	n_total = 0;
	n_next = 0;

	while (isdefined(player) && isdefined(player.laststand) && player.laststand)
	{
		if (gettime() >= n_next)
		{
			n_next = gettime() + 1000;
			n_left = 45;

			if (isdefined(player.bleedout_time))
				n_left = player.bleedout_time;

			if (n_left > n_total)
				n_total = n_left;

			MorePlayersTellDown(n_player, 1, int(n_left * 1000), int(n_total * 1000));
		}

		wait 0.1;
	}

	MorePlayersTellDown(n_player, 0, 0, 0);
}

MorePlayersTellDown(n_player, n_down, n_left, n_total)
{
	foreach (player in getplayers())
	{
		if (!isbot(player))
			player luinotifyevent(#"enh_down", 4, n_player, n_down, n_left, n_total);
	}
}

// who of the bots revives whom: the game's has a path made for every bot and every downed player, at each spawn, down, revive and death (60 players: the server fell behind)
detour bot<scripts\core_common\bots\bot.gsc>::function_301f229d(team)
{
	if (!MorePlayersOn())
		return [[ @bot<scripts\core_common\bots\bot.gsc>::function_301f229d ]](team);

	if (isdefined(level.enh_revive_assign) && level.enh_revive_assign)
		return;

	level.enh_revive_assign = 1;
	level thread MorePlayersReviveAssign(team);
}

// the nearest bots to the downed, once for all that happened meanwhile
MorePlayersReviveAssign(team)
{
	wait 0.5;
	level.enh_revive_assign = 0;

	a_down = [];
	a_bots = [];

	foreach (player in getplayers(team))
	{
		if (!isalive(player))
			continue;

		if (isdefined(player.revivetrigger))
		{
			if (!(isdefined(player.revivetrigger.beingrevived) && player.revivetrigger.beingrevived))
				a_down[a_down.size] = player;

			continue;
		}

		if (isbot(player) && isdefined(player.bot) && !(isdefined(player.is_reviving_any) && player.is_reviving_any) && player ai::get_behavior_attribute("revive"))
			a_bots[a_bots.size] = player;
	}

	// those on their way go on
	a_covered = [];
	a_free = [];

	foreach (e_bot in a_bots)
	{
		e_target = e_bot bot::get_revive_target();

		if (isdefined(e_target) && isinarray(a_down, e_target) && !isdefined(a_covered[e_target getentitynumber()]) && distancesquared(e_bot.origin, e_target.origin) < 2000 * 2000)
		{
			a_covered[e_target getentitynumber()] = 1;
			continue;
		}

		a_free[a_free.size] = e_bot;
	}

	a_idle = a_free;

	foreach (e_target in a_down)
	{
		if (isdefined(a_covered[e_target getentitynumber()]))
			continue;

		v_target = getclosestpointonnavmesh(e_target.origin, 64, 32);

		if (!isdefined(v_target))
			continue;

		for (n_try = 0; n_try < 2; n_try++)
		{
			e_bot = arraygetclosest(v_target, a_free, 2000);

			if (!isdefined(e_bot))
				break;

			arrayremovevalue(a_free, e_bot);

			if (!(e_bot MorePlayersReach(v_target)))
				continue;

			arrayremovevalue(a_idle, e_bot);
			e_bot bot::set_revive_target(e_target);
			e_bot bot_position::reset();
			break;
		}
	}

	foreach (e_bot in a_idle)
	{
		if (isdefined(e_bot bot::get_revive_target()))
		{
			e_bot bot::clear_revive_target();
			e_bot bot_position::reset();
		}
	}
}

// a way to there, not over 2000
MorePlayersReach(v_target)
{
	if (tracepassedonnavmesh(self.origin, v_target, 15))
		return true;

	v_start = getclosestpointonnavmesh(self.origin, 64, 32);

	if (!isdefined(v_start))
		return false;

	path = generatenavmeshpath(v_start, v_target, self);
	return isdefined(path) && isdefined(path.pathpoints) && path.pathpoints.size > 0 && path.pathdistance <= 2000;
}

// a downed player's trigger asks every player ten times a second, twice: the answers that are sure, without the rest
MorePlayersWaterRevive()
{
	return isdefined(level.can_revive_use_depthinwater_test) && level.can_revive_use_depthinwater_test;
}

detour zm_laststand<scripts\zm_common\zm_laststand.gsc>::can_revive(e_revivee, ignore_sight_checks, ignore_touch_checks)
{
	// (far from the trigger)
	if (MorePlayersOn() && !(isdefined(ignore_touch_checks) && ignore_touch_checks) && !isdefined(level.revive_trigger_should_ignore_sight_checks) && !MorePlayersWaterRevive()
		&& isdefined(e_revivee.revivetrigger) && distancesquared(self.origin, e_revivee.revivetrigger.origin) > 300 * 300)
		return false;

	return [[ @zm_laststand<scripts\zm_common\zm_laststand.gsc>::can_revive ]](e_revivee, ignore_sight_checks, ignore_touch_checks);
}

// (the sceptre's and the gravity spikes' revive only while it's on that player; the game looked up their place in the map first)
detour zm_weap_scepter<scripts\zm\weapons\zm_weap_scepter.gsc>::function_d5c9a81(e_revivee)
{
	if (MorePlayersOn() && !(isdefined(e_revivee.var_4fc8bf2a) && e_revivee.var_4fc8bf2a) && !MorePlayersWaterRevive())
		return false;

	return [[ @zm_weap_scepter<scripts\zm\weapons\zm_weap_scepter.gsc>::function_d5c9a81 ]](e_revivee);
}

detour zm_weap_gravityspikes<scripts\zm\weapons\zm_weap_gravityspikes.gsc>::function_d5c9a81(e_revivee)
{
	if (MorePlayersOn() && !(isdefined(e_revivee.var_4fc8bf2a) && e_revivee.var_4fc8bf2a) && !MorePlayersWaterRevive())
		return false;

	return [[ @zm_weap_gravityspikes<scripts\zm\weapons\zm_weap_gravityspikes.gsc>::function_d5c9a81 ]](e_revivee);
}

// a trace ahead each time someone aims, for enemy players: none in zombies
detour dialog_shared<scripts\core_common\dialog_shared.gsc>::enemy_threat()
{
	if (MorePlayersOn())
		return;

	return [[ @dialog_shared<scripts\core_common\dialog_shared.gsc>::enemy_threat ]]();
}
