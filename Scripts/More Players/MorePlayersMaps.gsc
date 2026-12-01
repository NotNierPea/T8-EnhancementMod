// more than four players: the maps' quests, which have four of everything

// ----- IX -----

// the arena's plates, four of them
detour zm_towers_main_quest<scripts\zm\zm_towers_main_quest.gsc>::function_90b397fa()
{
	if (!MorePlayersOn())
		return [[ @zm_towers_main_quest<scripts\zm\zm_towers_main_quest.gsc>::function_90b397fa ]]();

	level endon(#"end_game");

	while (level.var_bb194b17 < QuestPlayers())
		waitframe(1);

	level flag::set(#"hash_50e2bacfe0486f6a");
}

// ----- Voyage of Despair -----

// the count of players a boss is made for
detour zodt8_eye<scripts\zm\zm_zodt8_eye.gsc>::function_732f7da0()
{
	[[ @zodt8_eye<scripts\zm\zm_zodt8_eye.gsc>::function_732f7da0 ]]();

	if (MorePlayersOn())
		level.var_f3c4bd00 = int(min(4, level.var_f3c4bd00));
}

detour zodt8_eye<scripts\zm\zm_zodt8_eye.gsc>::function_9bc4f8cb()
{
	if (!MorePlayersOn())
		return [[ @zodt8_eye<scripts\zm\zm_zodt8_eye.gsc>::function_9bc4f8cb ]]();

	self.spectator_respawn = self PlayerPlace(level.a_s_respawn_locs);
	self zm_player::spectator_respawn();
}

detour zodt8_sentinel<scripts\zm\zm_zodt8_sentinel_trial.gsc>::function_28228fa2(s_tree)
{
	MorePlaces(#"hash_78dd4413a014e785");
	return [[ @zodt8_sentinel<scripts\zm\zm_zodt8_sentinel_trial.gsc>::function_28228fa2 ]](s_tree);
}

// ----- Blood of the Dead -----

// the plates of C-29, four of them
detour paschal<scripts\zm\zm_escape_paschal.gsc>::function_256e70d7(var_3104b082)
{
	if (!MorePlayersOn())
		return [[ @paschal<scripts\zm\zm_escape_paschal.gsc>::function_256e70d7 ]](var_3104b082);

	self endon(#"death");
	level endon(#"hash_12a631be319641a1", #"hash_7680c620ba7315e5");

	self.m_pap_force_stream = spawn("trigger_box_use", var_3104b082 + (0, 12, 61), 0, 16, 16, 61);
	self.m_pap_force_stream sethintstring(#"hash_6d663dca450595ef");
	self.m_pap_force_stream setcursorhint("HINT_NOICON");
	self.m_pap_force_stream triggerignoreteam();
	self.m_pap_force_stream setvisibletoplayer(self);

	while (true)
	{
		s_info = self.m_pap_force_stream waittill(#"trigger");

		if (!array::contains(level.var_845ca238, s_info.activator))
		{
			if (!isarray(level.var_845ca238))
				level.var_845ca238 = [];

			level.var_845ca238[level.var_845ca238.size] = s_info.activator;

			if (level.var_845ca238.size >= QuestPlayers())
				level notify(#"hash_12a631be319641a1");
		}

		wait 0.15;
	}
}

// the Warden's last fight: health by a division of the players
detour paschal<scripts\zm\zm_escape_paschal.gsc>::function_f1eda79e()
{
	if (!MorePlayersOn() || util::get_active_players().size <= 4)
		return [[ @paschal<scripts\zm\zm_escape_paschal.gsc>::function_f1eda79e ]]();

	level flag::wait_till_timeout(16, #"richtofen_sacrifice");

	e_spawner = getent("spawner_zm_brutus_special", "targetname");
	ai_warden = zombie_utility::spawn_zombie(e_spawner);

	while (!isdefined(ai_warden))
	{
		ai_warden = zombie_utility::spawn_zombie(e_spawner);
		waitframe(1);
	}

	ai_warden.health = 2961;
	ai_warden.b_ignore_cleanup = 1;
	ai_warden thread [[ @zombie_brutus_util<scripts\zm_common\util\ai_brutus_util.gsc>::brutus_spawn ]](undefined, undefined, undefined, undefined, "zone_west_side_exterior_upper_03");
	ai_warden.var_ece4a895 = @paschal<scripts\zm\zm_escape_paschal.gsc>::function_bba62242;
	ai_warden ai::set_behavior_attribute("can_ground_slam", 1);
	ai_warden.var_db8b3627 = 1;
	ai_warden.script_noteworthy = "spawner_zm_brutus_special_ai";
	ai_warden clientfield::set("" + #"hash_df589cc30f4c7dd", 1);
	ai_warden val::set(#"boss_special", "takedamage", 0);
	level notify(#"hash_7fbbfdf42f9d741");
	ai_warden thread [[ @paschal<scripts\zm\zm_escape_paschal.gsc>::function_81771803 ]]();

	level waittill(#"raise_fire");

	ai_warden clientfield::set("" + #"hash_df589cc30f4c7dd", 0);
	ai_warden ai::stun(2.9);
	level.var_b491030 = 1;
	ai_warden val::reset(#"boss_special", "takedamage");
	ai_warden waittill(#"death");
	level.var_dcff743c = 0;
	level flag::set(#"main_quest_completed");
}

// into C-29
detour paschal<scripts\zm\zm_escape_paschal.gsc>::function_e9910473()
{
	if (MorePlayersOn() && !isdefined(self.var_5dfdbf1))
		self.var_5dfdbf1 = 1 + self getentitynumber() % 16;

	if (MorePlayersOn())
		MorePlacesC29();

	return [[ @paschal<scripts\zm\zm_escape_paschal.gsc>::function_e9910473 ]]();
}

detour paschal<scripts\zm\zm_escape_paschal.gsc>::function_fd915ab5()
{
	MorePlacesC29();
	return [[ @paschal<scripts\zm\zm_escape_paschal.gsc>::function_fd915ab5 ]]();
}

// (numbered names, one place each)
MorePlacesC29()
{
	if (!MorePlayersOn() || isdefined(level.enh_c29))
		return;

	level.enh_c29 = true;

	for (i = 5; i <= 18; i++)
	{
		n_base = 1 + (i - 1) % 4;
		s_base = struct::get(#"c29_teleport_" + n_base);

		if (isdefined(s_base))
			level.var_77fe0a41["targetname"][#"c29_teleport_" + i] = array(MorePlaceCopy(s_base, int((i - 1) / 4)));
	}
}

detour paschal<scripts\zm\zm_escape_paschal.gsc>::function_1c2b53df()
{
	MorePlaces("p_s_4_spawn_start", "targetname", true);
	return [[ @paschal<scripts\zm\zm_escape_paschal.gsc>::function_1c2b53df ]]();
}

detour paschal<scripts\zm\zm_escape_paschal.gsc>::function_5bcc5537(e_revivee, s_return)
{
	MorePlaces("p_s_4_spawn_start", "targetname", true);
	MorePlaces("catwalk_04_respawn_points", "targetname", true);
	MorePlaces("west_side_exterior_upper_02_respawn_points", "targetname", true);
	return [[ @paschal<scripts\zm\zm_escape_paschal.gsc>::function_5bcc5537 ]](e_revivee, s_return);
}

// ----- Dead of the Night -----

detour mansion_boss_ww<scripts\zm\zm_mansion_boss_ww.gsc>::function_732f7da0()
{
	[[ @mansion_boss_ww<scripts\zm\zm_mansion_boss_ww.gsc>::function_732f7da0 ]]();

	if (MorePlayersOn())
		level.var_f3c4bd00 = int(min(4, level.var_f3c4bd00));
}

detour mansion_boss_ww<scripts\zm\zm_mansion_boss_ww.gsc>::function_9bc4f8cb()
{
	if (!MorePlayersOn())
		return [[ @mansion_boss_ww<scripts\zm\zm_mansion_boss_ww.gsc>::function_9bc4f8cb ]]();

	self.spectator_respawn = self PlayerPlace(level.a_s_respawn_locs);
	self zm_player::spectator_respawn();
}

// the stone's visions: a room a player, the same four for the later ones (only their cameras are there)
detour mansion_pap<scripts\zm\zm_mansion_pap_quest.gsc>::function_9e7129d2(e_player, s_stone, var_6cf4ded4, str_hint)
{
	if (MorePlayersOn() && !isdefined(level.enh_crystal_rooms))
	{
		level.enh_crystal_rooms = true;

		for (i = 4; i < 18; i++)
		{
			s_base = struct::get("s_crystal_ball_room_" + i % 4);

			if (isdefined(s_base))
				level.var_77fe0a41["targetname"]["s_crystal_ball_room_" + i] = array(s_base);
		}
	}

	return [[ @mansion_pap<scripts\zm\zm_mansion_pap_quest.gsc>::function_9e7129d2 ]](e_player, s_stone, var_6cf4ded4, str_hint);
}

// the teleports' streaming
detour zm_mansion<scripts\zm\zm_mansion.gsc>::function_af65fe93(t_teleporter)
{
	if (!MorePlayersOn())
		return [[ @zm_mansion<scripts\zm\zm_mansion.gsc>::function_af65fe93 ]](t_teleporter);

	self TeleportStreamer(t_teleporter, 1);
}

TeleportStreamer(t_teleporter, n_hint)
{
	if (!isplayer(self) || !isdefined(t_teleporter) || !isdefined(t_teleporter.stub))
		return;

	s_loc = struct::get(t_teleporter.stub.script_string + "_end_" + self getentitynumber() % 4);

	if (!isdefined(s_loc))
		return;

	self util::create_streamer_hint(s_loc.origin, s_loc.angles, n_hint);
	self util::delay("fasttravel_over", "disconnect", &util::clear_streamer_hint);
}

detour mansion_util<scripts\zm\zm_mansion_util.gsc>::function_b1fb2b71()
{
	if (!MorePlayersOn())
		return [[ @mansion_util<scripts\zm\zm_mansion_util.gsc>::function_b1fb2b71 ]]();

	if (!isarray(level.a_s_respawn_locs))
		return;

	n_player = self getentitynumber();

	foreach (s_loc in level.a_s_respawn_locs)
	{
		if (isdefined(s_loc.script_int) && s_loc.script_int == n_player % 4)
		{
			self.spectator_respawn = MorePlaceCopyOr(s_loc, int(n_player / 4));
			break;
		}
	}

	if (isdefined(self.spectator_respawn))
		self zm_player::spectator_respawn();
}

MorePlaceCopyOr(s_base, n_ring)
{
	return n_ring > 0 ? MorePlaceCopy(s_base, n_ring) : s_base;
}

// ----- Ancient Evil -----

detour zm_red_fasttravel<scripts\zm\zm_red_fasttravel.gsc>::function_af65fe93(t_teleporter)
{
	if (!MorePlayersOn())
		return [[ @zm_red_fasttravel<scripts\zm\zm_red_fasttravel.gsc>::function_af65fe93 ]](t_teleporter);

	self TeleportStreamer(t_teleporter, 5);
}

detour zm_red_pap_quest<scripts\zm\zm_red_pap_quest.gsc>::function_fe0a763c()
{
	MorePlaces("s_zm_red_p_t_d_s");
	return [[ @zm_red_pap_quest<scripts\zm\zm_red_pap_quest.gsc>::function_fe0a763c ]]();
}

detour zm_red<scripts\zm\zm_red.gsc>::function_f0bd229(player, var_feed7374)
{
	MorePlaces("s_trials_dark_side_spawn_points");
	return [[ @zm_red<scripts\zm\zm_red.gsc>::function_f0bd229 ]](player, var_feed7374);
}

detour zm_red<scripts\zm\zm_red.gsc>::function_f8822ae1(player, var_feed7374)
{
	MorePlaces("initial_spawn_points");
	return [[ @zm_red<scripts\zm\zm_red.gsc>::function_f8822ae1 ]](player, var_feed7374);
}

detour zm_red_power_quest<scripts\zm\zm_red_power_quest.gsc>::function_d1435bda(player, var_feed7374)
{
	MorePlaces("s_trials_power_quest_player_spawns");
	return [[ @zm_red_power_quest<scripts\zm\zm_red_power_quest.gsc>::function_d1435bda ]](player, var_feed7374);
}

detour zm_red_power_quest<scripts\zm\zm_red_power_quest.gsc>::function_e059d0e1()
{
	MorePlaces(#"hash_5bc8479768b4a60e");
	return [[ @zm_red_power_quest<scripts\zm\zm_red_power_quest.gsc>::function_e059d0e1 ]]();
}

// the bowls of the challenges: four, the later players share theirs
detour zm_red_challenges<scripts\zm\zm_red_challenges.gsc>::function_7e8e23a6()
{
	if (!MorePlayersOn() || !isarray(level.var_3e72dc3c) || self getentitynumber() < level.var_3e72dc3c.size)
		return [[ @zm_red_challenges<scripts\zm\zm_red_challenges.gsc>::function_7e8e23a6 ]]();

	s_bowl = level.var_3e72dc3c[self getentitynumber() % level.var_3e72dc3c.size];
	self clientfield::set_to_player("" + #"hash_4bde11d71410ea67", s_bowl.var_e668d197);
	return s_bowl;
}

detour zm_red_challenges<scripts\zm\zm_red_challenges.gsc>::function_fddf3397()
{
	if (MorePlayersOn())
	{
		self endon(#"death");
		level flag::wait_till("fl_challenges_initialized");

		if (!isdefined(level.var_edbe6a7f[self getentitynumber()]))
			level.var_edbe6a7f[self getentitynumber()] = 0;
	}

	return [[ @zm_red_challenges<scripts\zm\zm_red_challenges.gsc>::function_fddf3397 ]]();
}

// the play: a light for each wonder weapon, so four players of all
detour zm_red_main_quest<scripts\zm\zm_red_main_quest.gsc>::function_9ccbf284()
{
	if (!MorePlayersOn())
		return [[ @zm_red_main_quest<scripts\zm\zm_red_main_quest.gsc>::function_9ccbf284 ]]();

	level endon(#"end_game", #"play" + "_ended_early", #"hash_2fd7b0f35f31ef25");

	while (level.var_28dcf408.n_players_ready < QuestPlayers())
		waitframe(1);

	return 1;
}

detour zm_red_main_quest<scripts\zm\zm_red_main_quest.gsc>::clear_lockon_after_grappleattackstart()
{
	if (!MorePlayersOn())
		return [[ @zm_red_main_quest<scripts\zm\zm_red_main_quest.gsc>::clear_lockon_after_grappleattackstart ]]();

	level endon(#"end_game", #"play" + "_ended_early", #"play_all_players_ready");

	while (true)
	{
		n_ready = 0;

		foreach (e_player in util::get_active_players())
		{
			if (zm_utility::is_player_valid(e_player) && e_player [[ @zm_red_main_quest<scripts\zm\zm_red_main_quest.gsc>::function_dc5aa56f ]]() && [[ @zm_red_main_quest<scripts\zm\zm_red_main_quest.gsc>::is_wonder_weapon ]](e_player getcurrentweapon(), undefined, 0))
				n_ready++;
		}

		if (n_ready < QuestPlayers())
		{
			level notify(#"hash_2fd7b0f35f31ef25");
			return;
		}

		waitframe(1);
	}
}

detour red_boss_battle<scripts\zm\zm_red_boss_battle.gsc>::function_9bc4f8cb()
{
	if (!MorePlayersOn())
		return [[ @red_boss_battle<scripts\zm\zm_red_boss_battle.gsc>::function_9bc4f8cb ]]();

	self.spectator_respawn = self PlayerPlace(level.s_boss_battle.registersarah_defeated_gore_);
	self zm_player::spectator_respawn();
}

// Pegasus: a colour a player (1 to 4, 5 is its end)
detour zm_weap_thunderstorm<scripts\zm\weapons\zm_weap_thunderstorm.gsc>::pegasus_think()
{
	if (!MorePlayersOn() || !isdefined(self.player) || self.player getentitynumber() < 4)
		return [[ @zm_weap_thunderstorm<scripts\zm\weapons\zm_weap_thunderstorm.gsc>::pegasus_think ]]();

	self clientfield::set("" + #"hash_7006a7d528a6f05c", 1 + self.player getentitynumber() % 4);
	self thread scene::play("aib_zm_red_vign_peg_inair_flapattack_01", "loop", self);
	self clientfield::set("" + #"electric_storm", 1);
	self waittill(#"hash_7a19b162c9e303dc");
	self clientfield::set("" + #"electric_storm", 0);
	self clientfield::set("" + #"hash_7006a7d528a6f05c", 5);
	wait 0.1;
	self delete();
}

// ----- Alpha Omega -----

detour zm_white_insanity_mode<scripts\zm\zm_white_insanity_mode.gsc>::function_1541f1c9()
{
	MorePlaces("insanity_mode_teleport_location");
	return [[ @zm_white_insanity_mode<scripts\zm\zm_white_insanity_mode.gsc>::function_1541f1c9 ]]();
}

// ----- Classified -----

detour zm_office<scripts\zm\zm_office.gsc>::function_335eca01()
{
	MorePlaces("initial_spawn_points");
	return [[ @zm_office<scripts\zm\zm_office.gsc>::function_335eca01 ]]();
}

// ----- Tag der Toten -----

detour zm_orange_fasttravel_flinger<scripts\zm\zm_orange_fasttravel_flinger.gsc>::fling_player(v_flinger)
{
	if (MorePlayersOn() && isdefined(v_flinger))
		v_flinger.var_4f952763 = MorePlacesIn(v_flinger.var_4f952763, 18);

	return [[ @zm_orange_fasttravel_flinger<scripts\zm\zm_orange_fasttravel_flinger.gsc>::fling_player ]](v_flinger);
}
