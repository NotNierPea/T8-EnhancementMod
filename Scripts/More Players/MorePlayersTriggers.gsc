// more than four players: the triggers (the game's zm_unitrigger makes one of every trigger of the zone for each player)

// more than four players can be in this match
MorePlayersOn()
{
	if (!isdefined(level.enh_more_players))
		level.enh_more_players = GetDvarInt(#"shield_com_clients", 0) > 4;

	return level.enh_more_players;
}

// the engine keeps four players' own hint strings a trigger, shield-client (more_players.cpp) the rest
MorePlayersHints()
{
	return self getentitynumber() < 4 || GetDvarInt(#"shield_more_players", 0) > 0;
}

// a trigger of the zone or a moving one for this player: theirs alone only once they come near (UnitriggersNear)
detour zm_unitrigger<scripts\zm_common\zm_unitrigger.gsc>::function_522794c2(stub)
{
	if (!MorePlayersOn())
		return [[ @zm_unitrigger<scripts\zm_common\zm_unitrigger.gsc>::function_522794c2 ]](stub);

	if (!isdefined(stub) || (isdefined(stub.trigger_per_player) && stub.trigger_per_player))
		return;

	return [[ @zm_unitrigger<scripts\zm_common\zm_unitrigger.gsc>::function_522794c2 ]](stub);
}

// a player's triggers kept up to date (the game's loop never ended, one more ran after each respawn)
detour zm_unitrigger<scripts\zm_common\zm_unitrigger.gsc>::function_94419264()
{
	if (!MorePlayersOn())
		return [[ @zm_unitrigger<scripts\zm_common\zm_unitrigger.gsc>::function_94419264 ]]();

	self notify(#"enh_unitriggers");
	self endon(#"enh_unitriggers", #"disconnect");

	if (!isdefined(self.var_13a302d2))
		self.var_13a302d2 = [];

	waitframe(1);

	// (a bot's only for what it's about to use)
	if (isbot(self))
	{
		self UnitriggersBot();
		return;
	}

	if (isdefined(level.var_dc25ba05) && level.var_dc25ba05)
		self thread [[ @zm_unitrigger<scripts\zm_common\zm_unitrigger.gsc>::function_358a2fc7 ]]();

	// (players look around in turns)
	n_next = gettime() + (self getentitynumber() % 4) * 50;
	n_refresh = 0;

	while (true)
	{
		if (gettime() >= n_next)
		{
			n_next = gettime() + 200;
			self UnitriggersNear();
		}

		trigger = self.useholdent;

		if (isdefined(trigger))
		{
			self [[ @zm_unitrigger<scripts\zm_common\zm_unitrigger.gsc>::function_71b67b2a ]](trigger);
		}
		else if (self.var_13a302d2.size > 0)
		{
			if (n_refresh >= self.var_13a302d2.size)
				n_refresh = 0;

			if (isdefined(self.var_13a302d2[n_refresh]))
				self [[ @zm_unitrigger<scripts\zm_common\zm_unitrigger.gsc>::function_71b67b2a ]](self.var_13a302d2[n_refresh]);

			n_refresh++;
		}

		self [[ @zm_unitrigger<scripts\zm_common\zm_unitrigger.gsc>::function_ba088f52 ]](trigger);

		waitframe(1);
	}
}

// the trigger a bot is about to use
BotUnitrigger()
{
	if (!isdefined(self.bot) || !isdefined(self.bot.interact))
		return undefined;

	e_interact = self.bot.interact;

	if (isentity(e_interact))
		return undefined;

	if (isdefined(e_interact.trigger_stub))
		return e_interact.trigger_stub;

	if (isdefined(e_interact.unitrigger_stub))
		return e_interact.unitrigger_stub;

	return isdefined(e_interact.script_unitrigger_type) ? e_interact : undefined;
}

UnitriggersBot()
{
	while (true)
	{
		if (self.var_13a302d2.size > 0 || isdefined(self BotUnitrigger()))
		{
			self UnitriggersNear();

			foreach (trigger in self.var_13a302d2)
			{
				if (isdefined(trigger))
					self [[ @zm_unitrigger<scripts\zm_common\zm_unitrigger.gsc>::function_71b67b2a ]](trigger);
			}
		}

		wait 0.25;
	}
}

// the player within a trigger's reach and n_margin more
UnitriggerInReach(stub, n_margin)
{
	if (!isdefined(stub.enh_reach))
		stub.enh_reach = isdefined(stub.test_radius_sq) ? sqrt(stub.test_radius_sq) : 80;

	v_origin = stub zm_unitrigger::unitrigger_origin();

	if (!isdefined(v_origin))
		return false;

	n_reach = stub.enh_reach + n_margin;
	n_height = (isdefined(stub.script_height) ? stub.script_height : 64) + 160;

	return distance2dsquared(self.origin, v_origin) < n_reach * n_reach && abs(self.origin[2] - v_origin[2]) < n_height;
}

// the player's own triggers: made when they come near, gone when they're away
UnitriggersNear()
{
	n_player = self getentitynumber();
	a_kept = [];

	foreach (trigger in self.var_13a302d2)
	{
		if (!isdefined(trigger))
			continue;

		stub = trigger.stub;
		b_own = isdefined(stub) && isdefined(stub.trigger_per_player) && stub.trigger_per_player;

		if (b_own && self.useholdent !== trigger && !self UnitriggerInReach(stub, 140))
		{
			zm_unitrigger::cleanup_trigger(trigger, self);
			continue;
		}

		a_kept[a_kept.size] = trigger;
	}

	self.var_13a302d2 = a_kept;

	if (!isalive(self) || !self MorePlayersHints())
		return;

	if (isbot(self))
	{
		stub = self BotUnitrigger();

		if (isdefined(stub))
			self UnitriggersMake(array(stub), n_player, 0);

		return;
	}

	n_made = 0;
	str_zone = isdefined(self.cached_zone_name) ? self.cached_zone_name : self.var_50a1b1f6;

	if (isdefined(str_zone) && isdefined(level.zones[str_zone]) && isarray(level.zones[str_zone].unitrigger_stubs))
		n_made = self UnitriggersMake(level.zones[str_zone].unitrigger_stubs, n_player, n_made);

	self UnitriggersMake(level._unitriggers.dynamic_stubs, n_player, n_made);
}

// (three at a time, so a crowd's arrival doesn't come in one frame)
UnitriggersMake(a_stubs, n_player, n_made)
{
	foreach (stub in a_stubs)
	{
		if (n_made >= 3)
			break;

		if (!isdefined(stub) || !(isdefined(stub.registered) && stub.registered) || !(isdefined(stub.trigger_per_player) && stub.trigger_per_player))
			continue;

		if (isdefined(stub.playertrigger) && isdefined(stub.playertrigger[n_player]))
			continue;

		if (!self UnitriggerInReach(stub, 70))
			continue;

		trigger = [[ @zm_unitrigger<scripts\zm_common\zm_unitrigger.gsc>::check_and_build_trigger_from_unitrigger_stub ]](stub, self);
		n_made++;

		if (!isdefined(trigger))
			continue;

		trigger.parent_player = self;
		trigger.stub = stub;

		if (!isinarray(self.var_13a302d2, trigger))
			self.var_13a302d2[self.var_13a302d2.size] = trigger;

		b_usable = zm_unitrigger::assess_and_apply_visibility(trigger, stub, self, 1);
		trigger triggerenable(b_usable);
		self [[ @zm_unitrigger<scripts\zm_common\zm_unitrigger.gsc>::function_71b67b2a ]](trigger);
	}

	return n_made;
}

// a player who left: their own triggers with them (the next in their slot would get them, seen by no one)
UnitriggersDisconnect()
{
	if (!isarray(self.var_13a302d2))
		return;

	foreach (trigger in self.var_13a302d2)
	{
		if (isdefined(trigger) && isdefined(trigger.stub) && isdefined(trigger.stub.trigger_per_player) && trigger.stub.trigger_per_player)
			zm_unitrigger::cleanup_trigger(trigger, self);
	}

	self.var_13a302d2 = [];
}
