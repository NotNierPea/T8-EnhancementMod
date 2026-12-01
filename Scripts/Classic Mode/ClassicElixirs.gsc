ClassicMode_ElixirGum()
{
	if (!GetDvarInt("shield_enh_Gums", 0) || BO4CustomMap())
		return;
	
	ShieldLog("^1Init Classic Mode Custom Elixirs!!");

	level flag::wait_till("all_players_spawned");

	switch(BO4GetMap())
    {
        case "IX":
		Cords = (-255, 578, 75);
		Angles = (0, 0, 0);
        break;

        case "Blood":
		Cords = (9943, 11525, 296);
		Angles = (0, 0, 0);
        break;

        case "AE":
		Cords = (-758.012, -734.014, 105);
		Angles = (0, 0, 0);
        break;

        case "AO":
		Cords = (256.464, -2283.56, -15);
		Angles = (0, 0, 0);
        break;

        case "Dead":
		Cords = (143.65, -1040.32, 40);
		Angles = (0, 0, 0);
        break;

        case "Tag":
		Cords = (582, 3731, 70);
		Angles = (0, 0, 0);
        break;

        case "Classified":
		Cords = (-967, 2499, 60);
		Angles = (0, 0, 0);
        break;

        case "Voyage":
		Cords = (238, -5059, 1155);
		Angles = (0, 0, 0);
        break;
    }
	
	level.GumIsWaiting = false;
	level.GumWaiting = "";

	level.PriceGum = 500;
	level.GumsUsed = 0;

	// BO3's GobbleGum machine (build_bo3_gum.py)
	place = GumMachinePlace(Cords);
	machine = util::spawn_model(#"enh_bo3_gum_machine", place.origin, place.angles);
	machine.lion = util::spawn_model(#"enh_bo3_gum_lion", place.origin, place.angles);
	machine.lion useanimtree("generic");

	// the trigger, at hand height in front of it
	GumMachine = util::spawn_model(#"tag_origin", place.origin + anglestoright(place.angles) * 16 + (0, 0, 40), place.angles);
	GumMachine.machine = machine;
	GumMachine.gum_fx = [];

	GumMachine zm_unitrigger::create(&CheckStringGums, 80);
    GumMachine thread WaitTriggerGums(); // ffs treyarch

	GumMachine GumFxPlay("light", #"enh/bo3_gum_light", machine.origin + (0, 0, 50), machine.angles);
	GumMachine GumBulbModels();
	GumMachine GumIdle();
	GumMachine thread GumRoar();

	level.GumMachine = GumMachine;

	thread MonitorRoundChangeGum();
}

MonitorRoundChangeGum()
{
	while(true)
	{
		level waittill(#"between_round_over");

		level.PriceGum = 500;
		level.GumsUsed = 0;
	}
}

CheckStringGums(e_player) 
{
	if (level.GumIsWaiting)
	{
        if (isDefined(e_player.GumWaiting))
        {
            self sethintstringforplayer(e_player, #"shield/gum_get", e_player.GumWaiting);
            return true;
        }
        else
        {
            self sethintstringforplayer(e_player, "");
            return true;
        }
	}
	
	self sethintstringforplayer(e_player, #"shield/gum_machine", level.PriceGum);
    return true;
}

GiveBGBPack(BGBName)
{
	self endon(#"death", #"stop_old_bgb");

    self.holding_bgb = BGBName;

	if (!isDefined(level.bgb[BGBName]))
	{
		ShieldLog("^1uh oh!!");
		return;
	}

	// anim
	//self bgb::bgb_gumball_anim(BGBName);
	self luinotifyevent(#"zombie_bgb_notification", 1, level.bgb[BGBName].item_index);
    self luinotifyeventtospectators(#"zombie_bgb_notification", 1, level.bgb[BGBName].item_index);

	// lua notify, 1 = in pack, 0 = not in pack
	self luinotifyevent(#"shield_zombie_bgb_pack", 2, 1, level.bgb[BGBName].item_index);

    hold_time = 0.50; // seconds to hold the button
    hold_progress = 0.0;

    while (true)
    {
        if (self changeseatbuttonpressed() && !self adsButtonPressed())
        {
            hold_progress += 0.1;

            if (hold_progress >= hold_time)
            {
                self thread GiveBGB(BGBName, true);
                self thread zm_utility::play_sound_on_ent("purchase");

                // remove from UI
                self luinotifyevent(#"shield_zombie_bgb_pack", 2, 0, level.bgb[BGBName].item_index);
                break;
            }
        }
        else
        {
            if (hold_progress > 0)
            {
                hold_progress = 0.0;
            }
        }

        wait 0.1;
    }

    self.holding_bgb = undefined;
}

WaitTriggerGums()
{
    self endon(#"death");
    while (true) {
        waitresult = undefined;
        waitresult = self waittill(#"trigger_activated");
        e_player = waitresult.e_who;

		if (!e_player zm_score::can_player_purchase(level.PriceGum))
		{
			//e_player iPrintLnBold("no");
			zm_utility::play_sound_on_ent("no_purchase");
            e_player thread zm_audio::create_and_play_dialog("general", "outofmoney");
			continue;
		}

        level.GumIsWaiting = true;

		e_player zm_score::minus_to_player_score(level.PriceGum);
		e_player zm_utility::play_sound_on_ent("purchase");

		level.GumsUsed++;

		level.PriceGum += (level.GumsUsed * 500 * zm_round_logic::get_round_number());

		// logic
		if (isDefined(level.bgb))
			self GumMachineOpen(e_player);

		level.GumIsWaiting = false;

		if (isDefined(e_player))
			e_player.GumWaiting = undefined;
    }
}

GumRandomElixir()
{
	keys = array::randomize(getarraykeys(level.bgb));
	elixir = level.bgb[keys[0]];

	Retrys = 0;

	while(IsBadElixir(elixir.name))
	{
		ShieldLog("bad elixir ):, " + elixir.name);

		Retrys++;
		elixir = level.bgb[keys[Retrys]];
	}

	ShieldLog(ShieldHashLookup(elixir.name));
	return elixir;
}

// BO3's bgb_machine_opens / closes, an elixir for the gum
GumMachineOpen(e_player)
{
	self endon(#"death");

	elixir = GumRandomElixir();
	str_type = GumType(elixir);
	machine = self.machine;

	// the gumballs fly about, one goes up to the lion
	self GumFxStop("available");
	self GumFxPlay("bulbs", #"enh/bo3_gum_bulbs_spin", machine.origin, machine.angles);
	self GumFxPlay("elec", #"enh/bo3_gum_elec", machine.origin + (0, 0, 50), machine.angles);
	self thread GumBlink("idle", 0.2, #"enh_bo3_gum_click");
	self playsound(#"enh_bo3_gum_activate");
	self thread GumElecSound();

	flying = util::spawn_model("enh_bo3_gum_flying_" + str_type + "_" + randomint(3), machine.origin, machine.angles);
	flying useanimtree("generic");
	flying thread GumAnim(randomint(2) ? #"enh_bo3_gum_flying_01" : #"enh_bo3_gum_flying_02");

	wait 1.2;
	self GumFxPlay("halo", #"enh/bo3_gum_halo", machine.origin, machine.angles, flying, "tag_fx_select_gumball_jnt");
	wait 0.75;
	self GumFxStop("halo");
	flying delete();

	// the lion opens its mouth on it
	ball = util::spawn_model("enh_bo3_gum_ball_" + str_type + "_" + GumLook(elixir), machine.origin, machine.angles);
	ball useanimtree("generic");
	ball thread GumAnim(#"enh_bo3_gum_leave");
	machine.lion thread GumAnim(#"enh_bo3_gum_leave");
	self playsound(#"enh_bo3_gum_open");
	self thread GumCloseSound();

	wait 1;

	self GumFxStop("elec");
	self GumFxPlay("bulbs", GumBulbs(str_type), machine.origin, machine.angles);
	self GumFxPlay("eye_le", GumEyes(str_type), machine.origin, machine.angles, machine.lion, "tag_fx_light_lion_lft_eye_jnt");
	self GumFxPlay("eye_ri", GumEyes(str_type), machine.origin, machine.angles, machine.lion, "tag_fx_light_lion_rt_eye_jnt");
	self GumFxPlay("halo", #"enh/bo3_gum_halo", machine.origin, machine.angles, ball, "tag_gumball");
	self thread GumBlink(str_type, 0.4, #"enh_bo3_gum_ready");

	// offered for 5.5 seconds
	if (isDefined(e_player))
		e_player.GumWaiting = GetGumNamePlease(elixir.name);

	b_taken = self GumOffer(e_player);

	if (isDefined(e_player))
		e_player.GumWaiting = undefined;

	self GumFxStop("bulbs");
	self GumFxStop("eye_le");
	self GumFxStop("eye_ri");
	self GumFxStop("halo");
	self GumIdle();

	if (b_taken)
	{
		self notify(#"gum_taken");
		ball delete();

		machine.lion thread GumAnim(#"enh_bo3_gum_take");
		self playsound(#"enh_bo3_gum_take");

		e_player notify(#"stop_old_bgb");
		e_player thread GiveBGBPack(elixir.name);
		e_player thread GumTakeAnim(elixir);

		wait 1.5;
	}
	else
	{
		// the rest of its anim: back into the mouth
		wait 3.35;
		ball delete();
	}

	wait 1;
}

// the game's drink without the drinking (build_elixir_take.py): the bottle held, then put away
GumTakeAnim(elixir)
{
	self endon(#"death", #"disconnect");

	if (!isDefined(elixir.rarity) || elixir.rarity > 5 || self isinmovemode("ufo", "noclip") || self laststand::player_is_in_laststand())
		return;

	// (given up when the hands stay busy)
	n_end = gettime() + 2000;
	while (self isswitchingweapons() || self isusingoffhand() || self isthrowinggrenade() || self ismeleeing() || self getcurrentweapon() == level.weaponnone)
	{
		if (gettime() > n_end)
			return;

		waitframe(1);
	}

	weapon = getweapon("enh_elixir_take_" + elixir.rarity);
	weapon_options = self calcweaponoptions(elixir.camo_index, 0, 0);
	self thread gestures::function_f3e2696f(elixir.name, weapon, weapon_options, 2.5, undefined, undefined, undefined);
}

// true when the buyer took it in time
GumOffer(e_player)
{
	self endon(#"death");

	self thread TimeoutGum();

	while (true)
	{
		waitresult = undefined;
		waitresult = self waittill(#"trigger_activated", #"timeout_gum");

		if (!isDefined(e_player) || waitresult._notify != #"trigger_activated")
			return false;

		if (isDefined(waitresult.e_who) && waitresult.e_who == e_player)
		{
			self notify(#"stop_timeout_gum");
			return true;
		}
	}
}

TimeoutGum()
{
    self endon(#"death", #"stop_timeout_gum");

    wait 5.5;

    self notify(#"timeout_gum");
}

// the second of sparks about the flying gumballs
GumElecSound()
{
	self endon(#"death");

	a_sounds = array(#"enh_bo3_gum_elec_0", #"enh_bo3_gum_elec_1", #"enh_bo3_gum_elec_2", #"enh_bo3_gum_elec_3");

	for (i = 0; i < 3; i++)
	{
		self playsound(a_sounds[randomint(a_sounds.size)]);
		wait 0.35;
	}
}

GumCloseSound()
{
	self endon(#"death", #"gum_taken");

	wait 6.5;
	self playsound(#"enh_bo3_gum_close");
}

GumAnim(str_anim)
{
	self endon(#"death");

	self animation::play(str_anim, self.origin, self.angles, 1, 0, 0, 0, 0, 0, 0);
}

// the lit bulbs, hidden: the seven in each limit type's colour, the idle ones by row
GumBulbModels()
{
	self.gum_bulbs = [];

	foreach (str_kind in array("activated", "event", "rounds", "time", "idle_0", "idle_1", "idle_2", "idle_3"))
	{
		self.gum_bulbs[str_kind] = util::spawn_model("enh_bo3_gum_bulbs_" + str_kind, self.machine.origin, self.machine.angles);
		self.gum_bulbs[str_kind] hide();
	}
}

GumBulbsOff()
{
	foreach (e_bulbs in self.gum_bulbs)
		e_bulbs hide();
}

GumBulbsShow(str_kind)
{
	if (str_kind != "idle")
	{
		e_bulbs = self.gum_bulbs[str_kind];
		e_bulbs show();
		return;
	}

	for (n_row = 0; n_row < 4; n_row++)
	{
		e_bulbs = self.gum_bulbs["idle_" + n_row];
		e_bulbs show();
	}
}

// BO3's bgb_machine_bulb_flash, with its sound
GumBlink(str_kind, n_time, str_alias)
{
	self notify(#"gum_bulbs");
	self endon(#"death", #"gum_bulbs");

	while (true)
	{
		self GumBulbsOff();
		self GumBulbsShow(str_kind);
		self playsound(str_alias);
		wait n_time;

		self GumBulbsOff();
		wait n_time;
	}
}

GumIdle()
{
	self GumFxPlay("available", #"enh/bo3_gum_available", self.machine.origin, self.machine.angles);
	self thread GumIdleBulbs();
}

// BO3's fx_bgb_machine_available_cycle, with its clicks: up the rows and down again, then two flashes, every 4.5 seconds
GumIdleBulbs()
{
	self notify(#"gum_bulbs");
	self endon(#"death", #"gum_bulbs");

	self GumBulbsOff();
	util::wait_network_frame();

	while (true)
	{
		self GumRow(3, true);
		foreach (n_row in array(0, 1, 2, 1, 0))
		{
			self GumRow(n_row, true);
			self playsound(#"enh_bo3_gum_click");
			wait 0.3;

			self GumRow(n_row, false);
			wait 0.1;
		}

		for (i = 0; i < 2; i++)
		{
			self GumBulbsOff();
			wait 0.5;

			self GumBulbsShow("idle");
			self playsound(#"enh_bo3_gum_click");
			wait 0.5;
		}

		self GumBulbsOff();
		wait 0.5;
	}
}

GumRow(n_row, b_on)
{
	e_bulbs = self.gum_bulbs["idle_" + n_row];

	if (b_on)
		e_bulbs show();
	else
		e_bulbs hide();
}

// BO3's roar at a player who comes near, once in a while
GumRoar()
{
	self endon(#"death");

	while (true)
	{
		foreach (player in getplayers())
		{
			if (isDefined(player.gum_roar_time) && gettime() < player.gum_roar_time)
				continue;

			if (distancesquared(player.origin, self.machine.origin) > 160000 || abs(player.origin[2] - self.machine.origin[2]) > 96)
				continue;

			player.gum_roar_time = gettime() + 130000;
			self thread GumRoarAt(player, randomintrange(1, 4));
		}

		wait 1;
	}
}

GumRoarAt(player, n_wait)
{
	self endon(#"death");

	wait n_wait;

	if (isDefined(player))
		self playsoundtoplayer(#"enh_bo3_gum_roar", player);
}

// an effect on a model of its own (deleted, it stops), linked to a tag when there's one
GumFxPlay(str_key, str_fx, v_origin, v_angles, e_link, str_tag)
{
	self GumFxStop(str_key);

	if (isDefined(e_link))
		v_origin = e_link gettagorigin(str_tag);

	e_fx = util::spawn_model(#"tag_origin", v_origin, v_angles);
	if (!isDefined(e_fx))
		return;

	if (isDefined(e_link))
		e_fx linkto(e_link, str_tag);

	self.gum_fx[str_key] = e_fx;
	e_fx thread GumFxStart(str_fx);
}

GumFxStart(str_fx)
{
	self endon(#"death");

	util::wait_network_frame();
	playfxontag(str_fx, self, "tag_origin");
}

GumFxStop(str_key)
{
	e_fx = self.gum_fx[str_key];
	if (isDefined(e_fx))
		e_fx delete();

	self.gum_fx[str_key] = undefined;
}

GumType(elixir)
{
	switch(elixir.limit_type)
	{
		case "activated": return "activated";
		case "event": return "event";
		case "rounds": return "rounds";
	}

	return "time";
}

// BO3's looks by BO4's rarities (classic, whimsical, common, rare, legendary, epic)
GumLook(elixir)
{
	if (!isDefined(elixir.rarity))
		return "base";

	switch(elixir.rarity)
	{
		case 1: return "pinwheel";
		case 2: return "speckled";
		case 3: return "shiny";
		case 4: return "swirl";
		case 5: return "swirl";
	}

	return "base";
}

GumBulbs(str_type)
{
	switch(str_type)
	{
		case "activated": return #"enh/bo3_gum_bulbs_activated";
		case "event": return #"enh/bo3_gum_bulbs_event";
		case "rounds": return #"enh/bo3_gum_bulbs_rounds";
	}

	return #"enh/bo3_gum_bulbs_time";
}

GumEyes(str_type)
{
	switch(str_type)
	{
		case "activated": return #"enh/bo3_gum_eye_activated";
		case "event": return #"enh/bo3_gum_eye_event";
		case "rounds": return #"enh/bo3_gum_eye_rounds";
	}

	return #"enh/bo3_gum_eye_time";
}

// on the floor under the spot, its back to the nearest wall (the model faces -y); without one, facing the first player
GumMachinePlace(v_spot)
{
	place = spawnstruct();
	place.origin = GumFloor(v_spot);
	place.angles = (0, 0, 0);

	n_best = 100;
	wall = undefined;
	for (n_yaw = 0; n_yaw < 360; n_yaw += 15)
	{
		found = GumWall(place.origin, (0, n_yaw, 0), n_best);
		if (isDefined(found))
		{
			wall = found;
			n_best = found.n_dist;
		}
	}

	if (isDefined(wall))
	{
		v_floor = GumFloor((wall.origin[0], wall.origin[1], place.origin[2] + 40));
		if (abs(v_floor[2] - place.origin[2]) < 24)
		{
			place.origin = v_floor;
			v_out = vectortoangles(wall.normal);
			place.angles = (0, v_out[1] + 90, 0);
		}
	}

	players = getplayers();
	if (!isDefined(wall) && players.size)
	{
		v_out = vectortoangles(players[0].origin - place.origin);
		place.angles = (0, v_out[1] + 90, 0);
	}

	ShieldLog("gum machine at " + place.origin + ", angles " + place.angles);
	return place;
}

GumFloor(v_spot)
{
	trace = bullettrace(v_spot + (0, 0, 10), v_spot - (0, 0, 150), false, undefined);
	return trace[#"fraction"] < 1 ? trace[#"position"] : v_spot - (0, 0, 44);
}

// a wall that way, flat over the machine's height and width, undefined without
GumWall(v_floor, v_angles, n_max)
{
	v_dir = anglestoforward(v_angles);
	v_right = anglestoright(v_angles);
	n_near = undefined;
	n_far = undefined;
	v_hit = undefined;
	v_normal = undefined;

	for (n_up = 16; n_up <= 64; n_up += 24)
	{
		for (n_side = -10; n_side <= 10; n_side += 10)
		{
			v_from = v_floor + (0, 0, n_up) + v_right * n_side;
			trace = bullettrace(v_from, v_from + v_dir * (n_max + 12), false, undefined);
			if (trace[#"fraction"] >= 1)
				return undefined;

			n_dist = distance(v_from, trace[#"position"]);
			if (!isDefined(n_near) || n_dist < n_near)
				n_near = n_dist;

			if (!isDefined(n_far) || n_dist > n_far)
				n_far = n_dist;

			if (n_far - n_near > 10)
				return undefined;

			if (n_up == 40 && n_side == 0)
			{
				v_hit = trace[#"position"];
				v_normal = trace[#"normal"];
			}
		}
	}

	if (n_near >= n_max || abs(v_normal[2]) > 0.3 || vectordot(v_normal, v_dir) > -0.8)
		return undefined;

	wall = spawnstruct();
	wall.n_dist = n_near;
	wall.normal = v_normal;
	// (its back is 11 behind its middle)
	wall.origin = v_hit + vectornormalize((v_normal[0], v_normal[1], 0)) * (12 + n_far - n_near);
	return wall;
}
