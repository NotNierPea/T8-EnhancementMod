// the most zombies at once: the option's, as many as the client has room for (16 actors more for all else)
ZombiesAtOnce()
{
	return int(min(GetDvarInt(#"shield_enh_ZombiesAtOnce", 24), GetDvarInt(#"shield_max_actors", 40) - 16));
}

// (the game's own is 24)
ZombiesAtOnceInit()
{
	n_zombies = ZombiesAtOnce();

	if (n_zombies <= 24)
		return;

	level flagsys::wait_till(#"zombie_vars_init");

	while (!isdefined(level.zombie_ai_limit) || !isdefined(level.zombie_actor_limit))
		wait 0.05;

	level.enh_zombies_at_once = n_zombies;
	level.zombie_ai_limit = int(max(level.zombie_ai_limit, n_zombies));
	level.zombie_actor_limit = int(max(level.zombie_actor_limit, n_zombies + 16));

	// (only how many at once: a round's total stays the game's, zombie_max_ai is its base)

	ShieldLog("^6Zombies at once: " + n_zombies);
}

// so much faster that a round takes as long to get there
ZombiesAtOnceDelay(n_delay)
{
	if (!isdefined(level.enh_zombies_at_once))
		return n_delay;

	return max(n_delay * 24 / level.enh_zombies_at_once, 0.1);
}
