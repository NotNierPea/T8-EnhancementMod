// health bars stand on the zombie's entity in the HUD (Objectives3D.Lua), no objective ids, so no limit
// "enhancement_healthbar": request, entity number, serial (an entity number comes again), then the request's values:
// 1 add (health in thousandths, kind), 2 health, 3 the white bar, 4 shown (1 or 0), 0 remove
AddZombieHealthBars()
{
	callback::on_spawned(&objective_visibility_init);
	callback::on_ai_spawned(&HealthBarSpawn);
}

EnhSendHealthBar3(req, ent_num, serial)
{
	if (!isdefined(level.players))
		return;
	foreach (player in level.players)
	{
		if (isdefined(player) && !isbot(player) && player EnhPlayerWantsHealthBars())
			player LUINotifyEvent(#"enhancement_healthbar", 3, req, ent_num, serial);
	}
}

EnhSendHealthBar4(req, ent_num, serial, val)
{
	if (!isdefined(level.players))
		return;
	foreach (player in level.players)
	{
		if (isdefined(player) && !isbot(player) && player EnhPlayerWantsHealthBars())
			player LUINotifyEvent(#"enhancement_healthbar", 4, req, ent_num, serial, val);
	}
}

EnhSendHealthBar5(req, ent_num, serial, val1, val2)
{
	if (!isdefined(level.players))
		return;
	foreach (player in level.players)
	{
		if (isdefined(player) && !isbot(player) && player EnhPlayerWantsHealthBars())
			player LUINotifyEvent(#"enhancement_healthbar", 5, req, ent_num, serial, val1, val2);
	}
}

// health in thousandths
HealthBarPart()
{
	if (!isdefined(self.health) || !isdefined(self.maxhealth) || self.maxhealth <= 0)
		return 0;

	return int(max(0, min(1000, self.health * 1000 / self.maxhealth)));
}

objective_visibility_init()
{
	// (a bot has no HUD; 60 of them looking at every zombie were half of all the scripts' time)
	if (isbot(self))
		return;

	// (one loop a player, not one more with every spawn)
	self notify(#"enh_objective_visibility");
	self endon(#"enh_objective_visibility");
	level endon("end_game");
	self endon("disconnect");

	if (!level flag::get("initial_blackscreen_passed"))
		level flag::wait_till("initial_blackscreen_passed");

	// (time for a late joiner's HUD)
	wait 1;

	ShieldLog("starting objective_visibility_init..");

	n_player = self getentitynumber();

	while (true)
	{
		while (!self EnhPlayerWantsHealthBars())
		{
			self waittill(#"enh_settings_updated");
		}

		// the bars of the zombies there before: a player joining late or enabling bars gets their adds
		foreach (zomb in getaiteamarray(level.zombie_team))
		{
			if (!isdefined(zomb.enh_bar_serial))
				continue;

			zomb.enh_bar_seen[n_player] = undefined;
			self LUINotifyEvent(#"enhancement_healthbar", 5, 1, zomb.enh_bar_num, zomb.enh_bar_serial, zomb HealthBarPart(), zomb.enh_bar_kind);
		}

		while (self EnhPlayerWantsHealthBars())
		{
			if (MorePlayersOn())
				wait 0.15;
			else
				wait 0.05;

			// get ALL, even ignored ones
			foreach (zomb in getaiteamarray(level.zombie_team))
			{
				if (!isdefined(zomb.enh_bar_serial))
					continue;

				b_looking = self is_looking_at(zomb);
				b_shown = isdefined(zomb.enh_bar_seen[n_player]);

				if (b_looking == b_shown)
					continue;

				if (b_looking)
					zomb.enh_bar_seen[n_player] = 1;
				else
					zomb.enh_bar_seen[n_player] = undefined;

				self LUINotifyEvent(#"enhancement_healthbar", 4, 4, zomb.enh_bar_num, zomb.enh_bar_serial, b_looking ? 1 : 0);
			}
		}
	}
}

is_looking_at(ent_or_org, n_dot_range = 0.98, do_trace = true, v_offset)
{
	//IPrintLnBold("is looking is read");
	//Assert( isdefined( ent_or_org ), "ent_or_org is required parameter for is_facing function" );

	v_point = (IsVec(ent_or_org) ? ent_or_org : ent_or_org.origin);
	
	if (IsVec(v_offset))
	{
		v_point += v_offset;
	}
	
	b_can_see = false;
	b_use_tag_eye = false;
	
	if (IsPlayer(self) || IsAI(self))
	{
		b_use_tag_eye = true;
	}
	
	n_dot = self math::get_dot_direction(v_point + (0, 0, 50), false, true, "forward", b_use_tag_eye);

	if (n_dot > n_dot_range)
	{
		if (do_trace)
		{
			v_eye = self GetEye();
			trace = BulletTrace(v_eye, v_point + (0, 0, 50), true, self);
			if(IsActor(trace["entity"]) && trace["entity"] == ent_or_org)
				return true;

			else 
				return false;
		}
		else
		{
			b_can_see = true;
		}
	}
	//IPrintLnBold(b_can_see);
	return b_can_see;
}

GetArchetypeIndex(archetype)
{
	if (!isdefined(archetype))
		return 0;
	
	switch(archetype)
	{
		case #"zombie":
		return 1;
		break;

		case #"stoker":
		return 2;
		break;

		case #"blight_father":
		return 3;
		break;

		case #"catalyst":
			switch(self.var_9fde8624)
			{
				case #"catalyst_electric":
				return 4;
				break;
				case #"catalyst_corrosive":
				return 5;
				break;
				case #"catalyst_plasma":
				return 6;
				break;
				case #"catalyst_water":
				return 7;
				break;
			}
		break;

		case #"gladiator":
			switch(self.var_9fde8624)
			{
				case #"gladiator_destroyer":
				return 8;
				break;
				case #"gladiator_marauder":
				return 9;
				break;
			}
		break;
		
		case #"tiger":
		return 10;
		break;

		case #"brutus":
		return 11;
		break;

		case #"zombie_dog":
		return 12;
		break;

		case #"werewolf":
		return 13;
		break;

		case #"nosferatu":
		return 14;
		break;

		case #"nova_crawler":
		return 15;
		break;

		case #"skeleton":
		return 16;
		break;

		case #"gegenees":
		return 17;
		break;

		case #"zombie_electric":
		return 18;
		break;
	}
	
	// unknown, probably boss or anything else.
	return 0;
}

HealthBarSpawn()
{
	self endon(#"death");

	wait 1;

	// (the add needs the HUD: it isn't there before the black screen)
	if (!level flag::get("initial_blackscreen_passed"))
		level flag::wait_till("initial_blackscreen_passed");

	if (!isdefined(self.health) || !isdefined(self.maxhealth))
		return;

	if (!isdefined(level.enh_healthbar_serial))
		level.enh_healthbar_serial = 0;

	level.enh_healthbar_serial++;

	self.enh_bar_seen = [];
	self.enh_bar_num = self getentitynumber();
	self.enh_bar_kind = GetArchetypeIndex(self.archetype);
	self.enh_bar_white = self HealthBarPart();
	self.enh_bar_serial = level.enh_healthbar_serial;

	EnhSendHealthBar5(1, self.enh_bar_num, self.enh_bar_serial, self.enh_bar_white, self.enh_bar_kind);

	self thread HealthBarDeath();

	// Track last damage time
	self.last_damage_time = GetTime();
	self.white_bar_update_delay = 1.15; // seconds to wait after last damage

	self thread MonitorWhiteBarUpdateZMB();

	while (isdefined(self)) // monitor health
	{
		self waittill("damage");
		EnhSendHealthBar4(2, self.enh_bar_num, self.enh_bar_serial, self HealthBarPart());

		// Update last damage time, the white bar waits again
		self.last_damage_time = GetTime();
		self notify(#"reset_white_bar_timer");
	}
}

// the bar runs empty, then goes
HealthBarDeath()
{
	n_num = self.enh_bar_num;
	n_serial = self.enh_bar_serial;

	self util::waittill_any_ents(self, "death", level, "release_objs");

	EnhSendHealthBar4(2, n_num, n_serial, 0);
	EnhSendHealthBar4(3, n_num, n_serial, 0);

	wait 0.45;

	EnhSendHealthBar3(0, n_num, n_serial);
}

MonitorWhiteBarUpdateZMB()
{
	self endon(#"death");

	while (true)
	{
		// Wait for reset or timeout
		self waittilltimeout(self.white_bar_update_delay, #"reset_white_bar_timer");

		// If timeout, update white bar (only when it moved: 80 zombies sending it each 1.15 s were a lot)
		if (GetTime() - self.last_damage_time < self.white_bar_update_delay * 1000)
			continue;

		n_part = self HealthBarPart();

		if (n_part == self.enh_bar_white)
			continue;

		self.enh_bar_white = n_part;
		EnhSendHealthBar4(3, self.enh_bar_num, self.enh_bar_serial, n_part);
	}
}
