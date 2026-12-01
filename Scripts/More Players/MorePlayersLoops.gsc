// more than four players: the game's loops each player has (127 of every one a frame: a fifth of the server's time)

MorePlayersBot()
{
	return MorePlayersOn() && isbot(self);
}

// every second frame a field of every player: one loop for all
detour lightning_chain<scripts\zm\zm_lightning_chain.gsc>::on_player_connect()
{
	if (!MorePlayersOn())
		return [[ @lightning_chain<scripts\zm\zm_lightning_chain.gsc>::on_player_connect ]]();

	self endon(#"disconnect", #"death");
	self waittill(#"spawned_player");
	self.tesla_network_death_choke = 0;
	self.tesla_arc_count = 0;

	if (isdefined(level.enh_tesla_choke))
		return;

	level.enh_tesla_choke = 1;
	level thread MorePlayersTeslaChoke();
}

MorePlayersTeslaChoke()
{
	level endon(#"end_game");

	while (true)
	{
		wait 0.1;

		foreach (player in level.players)
			player.tesla_network_death_choke = 0;
	}
}

// the crossbow's charge effect (a bot's isn't seen)
detour zm_weap_crossbow<scripts\zm\weapons\zm_weap_crossbow.gsc>::function_89ec3604()
{
	if (!self MorePlayersBot())
		return [[ @zm_weap_crossbow<scripts\zm\weapons\zm_weap_crossbow.gsc>::function_89ec3604 ]]();

	self.var_bcc8f4f0 = 0;
}

// the mounted weapons (no bot mounts one)
detour weapons<scripts\core_common\weapons_shared.gsc>::function_e870d33d()
{
	if (!self MorePlayersBot())
		return [[ @weapons<scripts\core_common\weapons_shared.gsc>::function_e870d33d ]]();
}

// a bot's every fifth of a second
detour zm_player<scripts\zm_common\zm_player.gsc>::update_is_player_valid()
{
	if (!self MorePlayersBot())
		return [[ @zm_player<scripts\zm_common\zm_player.gsc>::update_is_player_valid ]]();

	self notify(#"enh_player_valid");
	self endon(#"enh_player_valid", #"disconnect");
	self.am_i_valid = 0;

	while (isdefined(self))
	{
		self.am_i_valid = zm_utility::is_player_valid(self, 1);
		waitframe(4);
	}
}

// the way the player goes, kept for the spawns ahead of them
detour zm_quick_spawning<scripts\zm_common\zm_quick_spawning.gsc>::function_920e8738()
{
	if (!self MorePlayersBot())
		return [[ @zm_quick_spawning<scripts\zm_common\zm_quick_spawning.gsc>::function_920e8738 ]]();
}

// a bot's "low on ammo" and where it is, for a HUD and lines of its own
detour zm_player<scripts\zm_common\zm_player.gsc>::player_track_ammo_count()
{
	if (!self MorePlayersBot())
		return [[ @zm_player<scripts\zm_common\zm_player.gsc>::player_track_ammo_count ]]();
}

detour player<scripts\core_common\player\player_shared.gsc>::last_valid_position(update_rate)
{
	if (self MorePlayersBot())
		update_rate = 0.5;

	return [[ @player<scripts\core_common\player\player_shared.gsc>::last_valid_position ]](update_rate);
}

// (nothing done in it, "goal" comes every frame)
detour bot_position<scripts\core_common\bots\bot_position.gsc>::handle_goal()
{
	if (!MorePlayersOn())
		return [[ @bot_position<scripts\core_common\bots\bot_position.gsc>::handle_goal ]]();
}

// IX: the place's name, the hidden message over the arena, the shield's parts (waiting for flags, looked at every frame)
detour zm_towers_zones<scripts\zm\zm_towers_zones.gsc>::function_8e0b371()
{
	if (!self MorePlayersBot())
		return [[ @zm_towers_zones<scripts\zm\zm_towers_zones.gsc>::function_8e0b371 ]]();
}

detour zm_towers_narrative<scripts\zm\zm_towers_narrative.gsc>::function_cab1990a()
{
	if (!self MorePlayersBot())
		return [[ @zm_towers_narrative<scripts\zm\zm_towers_narrative.gsc>::function_cab1990a ]]();
}

detour namespace_52d8d460<scripts\zm\zm_towers_shield.gsc>::function_cf5cc33b(b_skipped = 0)
{
	if (b_skipped || !MorePlayersOn())
		return [[ @namespace_52d8d460<scripts\zm\zm_towers_shield.gsc>::function_cf5cc33b ]](b_skipped);

	level endon(#"end_game");
	self endon(#"disconnect");
	self.var_12c9426e = [];

	while (!(self flag::get_any(array(#"hash_320a1da5bf925c8b", #"hash_3551c4ab09311644"))))
		self waittill(#"hash_320a1da5bf925c8b", #"hash_3551c4ab09311644");
}

// the players who aren't bots, looked up twice a second
MorePlayersReal()
{
	if (!isdefined(level.enh_real_time) || gettime() - level.enh_real_time >= 500)
	{
		level.enh_real_time = gettime();
		level.enh_real = GetRealPlayers();
	}

	return level.enh_real;
}

// the players alive and up, once a frame
MorePlayersUp()
{
	if (level.enh_up_time !== gettime())
	{
		level.enh_up_time = gettime();
		a_up = [];

		foreach (player in level.players)
		{
			if (isdefined(player) && isalive(player) && !isdefined(player.revivetrigger) && isdefined(player.sessionstate) && player.sessionstate == "playing")
				a_up[a_up.size] = player;
		}

		level.enh_up = a_up;
	}

	return level.enh_up;
}

// the players a zombie can go for, once a frame
MorePlayersValid()
{
	if (level.enh_valid_time !== gettime())
	{
		level.enh_valid_time = gettime();
		b_designated = 0;
		a_valid = [];

		foreach (player in getplayers())
		{
			if (!(isdefined(player.am_i_valid) && player.am_i_valid))
				continue;

			if (isdefined(player.b_is_designated_target) && player.b_is_designated_target)
				b_designated = 1;

			if (isdefined(level.evaluate_zone_path_override) && ![[ level.evaluate_zone_path_override ]](player))
				continue;

			if (isdefined(level.var_6f6cc58) && ![[ level.var_6f6cc58 ]](player))
				continue;

			a_valid[a_valid.size] = player;
		}

		if (b_designated)
		{
			a_designated = [];

			foreach (player in a_valid)
			{
				if (isdefined(player.b_is_designated_target) && player.b_is_designated_target)
					a_designated[a_designated.size] = player;
			}

			a_valid = a_designated;
		}

		level.enh_valid = a_valid;
	}

	return level.enh_valid;
}

// a zombie's player (the game goes over everyone again from the start for each who's down)
detour zm_utility<scripts\zm_common\zm_utility.gsc>::get_closest_valid_player(origin, ignore_player = array(), var_b106b254 = 0)
{
	if (!MorePlayersOn() || (isdefined(level.zombie_targets) && level.zombie_targets.size > 0))
		return [[ @zm_utility<scripts\zm_common\zm_utility.gsc>::get_closest_valid_player ]](origin, ignore_player, var_b106b254);

	players = arraycopy(MorePlayersValid());

	if (isdefined(ignore_player))
	{
		foreach (ignored in ignore_player)
			arrayremovevalue(players, ignored);
	}

	if (players.size == 0)
		return undefined;

	if (!var_b106b254 && isdefined(self.closest_player_override))
		return [[ self.closest_player_override ]](origin, players);

	if (!var_b106b254 && isdefined(level.closest_player_override))
		return [[ level.closest_player_override ]](origin, players);

	return arraygetclosest(origin, players);
}

// asked for by many, a list of all players made each time
detour util<scripts\core_common\util_shared.gsc>::get_active_players(team = #"any")
{
	if (!MorePlayersOn() || (isdefined(team) && team != #"any"))
		return [[ @util<scripts\core_common\util_shared.gsc>::get_active_players ]](team);

	if (level.enh_active_time !== gettime())
	{
		level.enh_active_time = gettime();
		level.enh_active = [[ @util<scripts\core_common\util_shared.gsc>::get_active_players ]](#"any");
	}

	return arraycopy(level.enh_active);
}

// a crowd's bots: one line in so many, none waits for its turn (each asks every frame who else speaks)
detour zm_audio<scripts\zm_common\zm_audio.gsc>::create_and_play_dialog(category, subcategory, force_variant, b_wait_if_busy = 0, var_d0acc84f)
{
	if (isplayer(self) && self MorePlayersBot())
	{
		if (randomint(level.players.size) >= 8)
			return false;

		b_wait_if_busy = 0;
	}

	return self [[ @zm_audio<scripts\zm_common\zm_audio.gsc>::create_and_play_dialog ]](category, subcategory, force_variant, b_wait_if_busy, var_d0acc84f);
}

// the prompts of traps and doors, for those with a screen
detour zm_traps<scripts\zm_common\zm_traps.gsc>::update_trigger_visibility()
{
	if (!MorePlayersOn())
		return self [[ @zm_traps<scripts\zm_common\zm_traps.gsc>::update_trigger_visibility ]]();

	self endon(#"death");

	while (true)
	{
		self MorePlayersPrompt();
		wait 0.25;
	}
}

detour zm_blockers<scripts\zm_common\zm_blockers.gsc>::blocker_update_prompt_visibility()
{
	if (!MorePlayersOn())
		return self [[ @zm_blockers<scripts\zm_common\zm_blockers.gsc>::blocker_update_prompt_visibility ]]();

	self endon(#"kill_door_think", #"kill_debris_prompt_thread", #"death");

	while (true)
	{
		self MorePlayersPrompt();
		wait 0.25;
	}
}

MorePlayersPrompt()
{
	foreach (player in MorePlayersReal())
	{
		if (isdefined(player) && distancesquared(player.origin, self.origin) < 16384)
			self setinvisibletoplayer(player, player zm_utility::is_drinking());
	}
}

// a bot's goals and paths: "goal_changed" and "bot_path_success" come every frame
detour bot_position<scripts\core_common\bots\bot_position.gsc>::handle_goal_changed()
{
	if (!MorePlayersOn())
		return self [[ @bot_position<scripts\core_common\bots\bot_position.gsc>::handle_goal_changed ]]();

	self endon(#"death", #"hash_6cefc75b9a427c7d");
	level endon(#"game_ended");

	while (isdefined(self.bot))
	{
		self waittill(#"goal_changed");
		s_goal = self function_4794d6a3();

		if (self.goalforced)
			self usecovernode(s_goal.node);
		else if (!s_goal.isatgoal)
			self usecovernode(undefined);

		if (!self isingoal(self.origin))
			self bot_position::reset();

		wait 0.25;
	}
}

detour bot_position<scripts\core_common\bots\bot_position.gsc>::handle_path_success()
{
	if (!MorePlayersOn())
		return self [[ @bot_position<scripts\core_common\bots\bot_position.gsc>::handle_path_success ]]();

	self endon(#"death", #"hash_6cefc75b9a427c7d");
	level endon(#"game_ended");

	while (isdefined(self.bot))
	{
		self waittill(#"bot_path_success");
		self bot_action::reset();
		wait 0.25;
	}
}

detour bot_stance<scripts\core_common\bots\bot_stance.gsc>::handle_path_success()
{
	if (!MorePlayersOn())
		return self [[ @bot_stance<scripts\core_common\bots\bot_stance.gsc>::handle_path_success ]]();

	self endon(#"death", #"hash_399ca08ed5c94410");
	level endon(#"game_ended");

	while (isdefined(self.bot))
	{
		self waittill(#"bot_path_success");

		if (!isbot(self))
			return;

		self.bot.var_857c5ea8 = 0;
		wait 0.25;
	}
}

// a squad of bots' plan: the queue for it takes one a frame and waiting in it costs, here they come by themselves in turns
detour plannersquad<scripts\core_common\ai\planner_squad.gsc>::_updateplanner(squad)
{
	if (!MorePlayersOn())
		return [[ @plannersquad<scripts\core_common\ai\planner_squad.gsc>::_updateplanner ]](squad);

	while (isdefined(squad) && !squad.shutdown)
	{
		n_wait = randomfloatrange(0.8, 1.2) * (0.05 + level.players.size * 0.03);
		wait n_wait;

		if (!isdefined(squad) || squad.shutdown)
			return;

		if ((squad.plan.size == 0 || gettime() - squad.lastupdatetime > squad.updaterate) && !squad.planning)
			squad [[ @plannersquad<scripts\core_common\ai\planner_squad.gsc>::_strategize ]](squad);

		[[ @plannersquad<scripts\core_common\ai\planner_squad.gsc>::_executeplan ]](squad);
	}
}

// the way to the nearest of the others
detour zm_bot_position<scripts\zm_common\bots\zm_bot_position.gsc>::function_a3d8f155(params, tacbundle)
{
	if (!MorePlayersOn())
		return self [[ @zm_bot_position<scripts\zm_common\bots\zm_bot_position.gsc>::function_a3d8f155 ]](params, tacbundle);

	foreach (e_ally in arraysortclosest(MorePlayersUp(), self.origin, 2))
	{
		if (e_ally == self || self.team != e_ally.team)
			continue;

		self bot_position::set_position(e_ally.origin);
		return true;
	}

	return false;
}

// a downed player's ten times a second: everyone asked twice, now only those near enough
detour zm_laststand<scripts\zm_common\zm_laststand.gsc>::revive_trigger_think(t_secondary)
{
	if (!MorePlayersOn())
		return [[ @zm_laststand<scripts\zm_common\zm_laststand.gsc>::revive_trigger_think ]](t_secondary);

	self endon(#"disconnect", #"zombified", #"stop_revive_trigger", #"death");
	level endon(#"end_game");

	while (true)
	{
		wait 0.1;
		t_revive = isdefined(t_secondary) ? t_secondary : self.revivetrigger;

		if (!isdefined(t_revive))
			continue;

		t_revive sethintstring("");
		b_afar = self MorePlayersReviveAfar();
		a_players = b_afar ? getplayers() : getplayers(self.team, t_revive.origin, 250);
		n_depth = self depthinwater();

		// (the hint, for those with a screen)
		foreach (e_player in a_players)
		{
			if (isbot(e_player))
				continue;

			if (isdefined(t_secondary))
				b_can = (e_player zm_laststand::can_revive(self, 1, 1) && e_player istouching(t_revive)) || n_depth > 20;
			else
				b_can = n_depth > 20 || e_player zm_laststand::can_revive_via_override(self) || e_player zm_laststand::can_revive(self);

			if (b_can)
			{
				t_revive setrevivehintstring(#"hash_12272c5573321d90", self.team);
				break;
			}
		}

		foreach (e_reviver in a_players)
		{
			if (!b_afar && !(isdefined(e_reviver) && e_reviver usebuttonpressed()))
				continue;

			if (!isdefined(e_reviver) || (self == e_reviver && !isdefined(self.var_6d772cb)) || !(e_reviver zm_laststand::is_reviving(self, t_secondary)))
				continue;

			w_reviver = undefined;
			w_revive_tool = undefined;

			if (!(isdefined(level.var_3ea7f9f4) && level.var_3ea7f9f4 && e_reviver zm_loadout::has_hero_weapon()) && !isdefined(self.var_6d772cb)
				&& (!isdefined(e_reviver.s_revive_override_used) || e_reviver.s_revive_override_used.b_use_revive_tool))
			{
				w_revive_tool = isdefined(e_reviver.weaponrevivetool) ? e_reviver.weaponrevivetool : level.weaponrevivetool;
				w_reviver = e_reviver getcurrentweapon();

				if (w_reviver == w_revive_tool)
					continue;

				e_reviver giveweapon(w_revive_tool);
				e_reviver switchtoweapon(w_revive_tool);
				e_reviver setweaponammostock(w_revive_tool, 1);
				e_reviver disableweaponcycling();
				e_reviver disableoffhandweapons();
				e_reviver disableweaponswitchhero();
				e_reviver thread zm_laststand::revive_give_back_weapons_when_done(w_reviver, w_revive_tool, self);
			}

			if (isdefined(self.revivevox) && !(isdefined(self.var_54cb40e6) && self.var_54cb40e6))
				e_reviver thread zm_audio::create_and_play_dialog(#"revive", self.revivevox);

			b_revived = e_reviver zm_laststand::revive_do_revive(self, w_reviver, w_revive_tool, t_secondary);

			if (isdefined(e_reviver))
				e_reviver notify(#"revive_done");

			if (b_revived)
			{
				if (isdefined(level.a_revive_success_perk_func))
				{
					foreach (func in level.a_revive_success_perk_func)
						self [[ func ]]();
				}

				level.var_ff482f76 zm_laststand_client::close(self);
				level.var_1c957023 self_revive_visuals::close(self);
				self thread zm_laststand::revive_success(e_reviver);
				self notify(#"stop_revive_trigger");
				return;
			}

			if (isdefined(e_reviver))
				e_reviver zm_vo::vo_stop();
		}
	}
}

// whether this player can be revived from afar: by the sceptre, the gravity spikes, the elixir or in deep water
MorePlayersReviveAfar()
{
	return (isdefined(self.var_4fc8bf2a) && self.var_4fc8bf2a) || isdefined(self.var_6d772cb) || (isdefined(self.var_7b2f6755) && self.var_7b2f6755)
		|| (isdefined(level.var_67998b2d) && level.var_67998b2d > 0) || isdefined(level.revive_trigger_should_ignore_sight_checks) || MorePlayersWaterRevive();
}
