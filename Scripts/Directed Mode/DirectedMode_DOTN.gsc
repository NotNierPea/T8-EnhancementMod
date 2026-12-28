// dead of the night directed mode

// pap visions
detour mansion_pap<scripts\zm\zm_mansion_pap_quest.gsc>::function_16288b92(str_type, s_loc, mdl_key, vol_transform)
{
    if (!GetDvarInt(#"shield_enh_DirectedMode", 0) || BO4GetMap() != "Dead")
        return self [[ @mansion_pap<scripts\zm\zm_mansion_pap_quest.gsc>::function_16288b92 ]](str_type, s_loc, mdl_key, vol_transform);

    if (!isdefined(level.dotn_pap_events))
        level.dotn_pap_events = [];

    s_event = spawnstruct();
    s_event.str_type = str_type;
    s_event.str_hint = self.stub.str_hint;
    s_event.mdl_key = mdl_key;
    s_event.vol_transform = vol_transform;
    level.dotn_pap_events[level.dotn_pap_events.size] = s_event;

    if (str_type == "nos")
        level thread DOTN_NosKeyWatch(s_event);

    self [[ @mansion_pap<scripts\zm\zm_mansion_pap_quest.gsc>::function_16288b92 ]](str_type, s_loc, mdl_key, vol_transform);
    s_event.b_key_ready = 1;
}

// telescope rings
detour namespace_a8113e97<script_9af9e17217da6e6>::ring_rotate(str_pos, var_a352f5ee, var_50cc0d4f)
{
    if (BO4GetMap() == "Dead")
        DOTN_RingCount(self, str_pos, var_a352f5ee, !isdefined(var_50cc0d4f) || var_50cc0d4f);

    return self [[ @namespace_a8113e97<script_9af9e17217da6e6.gsc>::ring_rotate ]](str_pos, var_a352f5ee, var_50cc0d4f);
}

detour namespace_a8113e97<script_9af9e17217da6e6>::ring_reset()
{
    if (isdefined(level.dotn_rings_reset))
        level.dotn_rings = array(level.dotn_rings_reset[0], level.dotn_rings_reset[1], level.dotn_rings_reset[2]);

    return self [[ @namespace_a8113e97<script_9af9e17217da6e6.gsc>::ring_reset ]]();
}

DOTN_RingIndex(str_pos)
{
    if (str_pos === #"outer" || str_pos === "outer")
        return 0;
    if (str_pos === #"middle" || str_pos === "middle")
        return 1;
    if (str_pos === #"inner" || str_pos === "inner")
        return 2;

    return undefined;
}

// turns per wheel
DOTN_RingCount(e_who, str_pos, s_ring, b_scramble)
{
    n_ring = DOTN_RingIndex(str_pos);
    if (!isdefined(n_ring))
        return;

    if (!isdefined(level.dotn_rings))
        level.dotn_rings = array(0, 0, 0);

    n_dir = 1;
    if (isdefined(s_ring) && !(e_who [[ @namespace_a8113e97<script_9af9e17217da6e6.gsc>::function_39b9ecb ]](s_ring)))
        n_dir = -1;

    level.dotn_rings[n_ring] = (level.dotn_rings[n_ring] + n_dir + 12) % 12;
    if (b_scramble)
        level.dotn_rings_reset = array(level.dotn_rings[0], level.dotn_rings[1], level.dotn_rings[2]);
}

DOTN_NosKeyWatch(s_event)
{
    level flag::wait_till("nosferatu_pap_event_done");
    wait 4;
    s_event.b_key_ready = 1;
}

// nosferatu vision zone fix
detour mansion_pap<scripts\zm\zm_mansion_pap_quest.gsc>::function_f7b04d9c(s_key)
{
    level endon(#"nosferatu_pap_event_done", #"end_game");
    level.var_42c74991 = 0;
    if (getplayers().size > 2)
    {
        n_max_zombies = 9;
        n_wait_min = 2.5;
        n_wait_max = 5;
    }
    else if (getplayers().size > 1)
    {
        n_max_zombies = 6;
        n_wait_min = 4;
        n_wait_max = 8;
    }
    else
    {
        n_max_zombies = 3;
        n_wait_min = 5;
        n_wait_max = 10;
    }

    while (true)
    {
        waitresult = self waittill(#"trigger");
        if (isplayer(waitresult.activator))
        {
            e_player = waitresult.activator;
            break;
        }
    }

    e_player thread [[ @mansion_pap<scripts\zm\zm_mansion_pap_quest.gsc>::function_51367ff6 ]](s_key.origin);
    level thread [[ @zm_mansion_special_rounds<scripts\zm\zm_mansion_special_rounds.gsc>::function_93eab559 ]]();
    if (s_key.targetname === "cemetery_pap_key")
        exploder::exploder("fxexp_pap_barrier_nosferatu");
    else
        exploder::exploder("fxexp_pap_barrier_nosferatu_2");

    level thread [[ @mansion_pap<scripts\zm\zm_mansion_pap_quest.gsc>::function_a1d7d92b ]](self, "nosferatu_pap_event_done", "nosferatu_defend");
    level thread [[ @mansion_pap<scripts\zm\zm_mansion_pap_quest.gsc>::function_b7e42989 ]]();
    level.var_84b2907f = @mansion_pap<scripts\zm\zm_mansion_pap_quest.gsc>::function_1ea41244;
    level.var_2f477020 = self;

    s_zone = e_player zm_utility::get_current_zone(1);
    foreach (player in getplayers())
    {
        if (!isdefined(s_zone))
            s_zone = player zm_utility::get_current_zone(1);
    }
    if (!isdefined(s_zone))
    {
        str_zone = [[ @zm_zonemgr<scripts\zm_common\zm_zonemgr.gsc>::get_zone_from_position ]](s_key.origin + (0, 0, 32), 1);
        if (isdefined(str_zone))
            s_zone = level.zones[str_zone];
    }

    a_spawns = [];
    if (isdefined(s_zone))
    {
        if (isdefined(s_zone.a_loc_types[#"bat_location"]))
            a_spawns = arraycombine(a_spawns, s_zone.a_loc_types[#"bat_location"], 0, 0);
        foreach (str_adjacent, s_adjacent in s_zone.adjacent_zones)
        {
            if (!s_adjacent.is_connected || !isdefined(level.zones[str_adjacent]) || !isdefined(level.zones[str_adjacent].a_loc_types[#"bat_location"]))
                continue;
            foreach (s_spawner in level.zones[str_adjacent].a_loc_types[#"bat_location"])
            {
                if (isdefined(s_spawner) && distancesquared(s_spawner.origin, s_key.origin) < 8000 * 8000)
                    a_spawns[a_spawns.size] = s_spawner;
            }
        }
    }

    a_pos = [];
    if (isdefined(s_key.location))
    {
        foreach (s_spawn in a_spawns)
        {
            if (s_spawn.targetname == s_key.location)
                a_pos[a_pos.size] = s_spawn;
        }
    }

    if (a_pos.size == 0 && isdefined(s_key.location))
        a_pos = struct::get_array(s_key.location, "targetname");
    if (a_pos.size == 0)
        a_pos = a_spawns;
    if (a_pos.size == 0)
    {
        ShieldLog("[directed] Nosferatu vision has no spawn points");
        return;
    }

    s_pos = array::random(a_pos);
    s_last = undefined;
    while (!level flag::get("nosferatu_pap_event_done"))
    {
        level flag::wait_till("nosferatu_defend");
        while (level.var_42c74991 > n_max_zombies)
            waitframe(1);

        while (s_last === s_pos && a_pos.size > 1)
        {
            s_pos = array::random(a_pos);
            waitframe(1);
        }

        s_last = s_pos;
        level thread [[ @mansion_pap<scripts\zm\zm_mansion_pap_quest.gsc>::spawn_nosferatu_defend ]](s_pos);
        wait randomfloatrange(n_wait_min, n_wait_max);
    }
}

// force fire shot
DOTN_ForceFire(b_on)
{
    if (b_on)
    {
        level.var_573d960c = 2;
        level.dotn_forced_fire = 1;
    }
    else if (isdefined(level.dotn_forced_fire))
    {
        level.var_573d960c = undefined;
        level.dotn_forced_fire = undefined;
    }
}

DOTN_Flag(str_flag)
{
    return level flag::exists(str_flag) && level flag::get(str_flag);
}

DOTN_Obj(n_id, n_num, n_max)
{
    if (level.dotn_obj !== n_id)
    {
        level.dotn_obj = n_id;
        level.dotn_obj_num = undefined;
        level.dotn_obj_max = undefined;
        ShieldLog("[directed] objective " + n_id);
        level Directed_SetObjective(n_id);
    }

    if (isdefined(n_num) && (level.dotn_obj_num !== n_num || level.dotn_obj_max !== n_max))
    {
        level.dotn_obj_num = n_num;
        level.dotn_obj_max = n_max;
        level Directed_UpdateObjective(n_num, isdefined(n_max) ? n_max : 0);
    }
}

// mark targets
DOTN_SyncMarks(a_targets)
{
    if (!isdefined(level.dotn_marked))
        level.dotn_marked = [];

    a_want = [];
    foreach (target in a_targets)
    {
        if (isdefined(target) && !isinarray(a_want, target))
            a_want[a_want.size] = target;
    }

    a_keep = [];
    foreach (target in level.dotn_marked)
    {
        if (!isdefined(target))
            continue;

        if (isinarray(a_want, target) && target.dotn_hint === target.dotn_hint_shown)
            a_keep[a_keep.size] = target;
        else
            DOTN_Unmark(target);
    }
    level.dotn_marked = a_keep;

    foreach (target in a_want)
    {
        // directed objective ids are 8..19
        if (level.dotn_marked.size >= 12)
            break;

        if (!isinarray(level.dotn_marked, target))
        {
            DOTN_Mark(target);
            level.dotn_marked[level.dotn_marked.size] = target;
        }
    }
}

DOTN_Mark(target)
{
    if (isentity(target))
    {
        v_offset = (0, 0, 24);
        if (isactor(target) || isvehicle(target))
            v_offset = (0, 0, 40);

        v_angles = isdefined(target.angles) ? target.angles : (0, 0, 0);
        target.dotn_mdl = util::spawn_model(#"tag_origin", target.origin + v_offset, v_angles);
        target.dotn_mdl linkto(target);
        target.dotn_hint_shown = target.dotn_hint;
        target.dotn_mdl thread directed_add_new_objective(#"enh_objective", 1, #"death", target.dotn_mdl, #"death", target.dotn_hint);
        target.dotn_mdl thread DOTN_MarkFollow(target);
        return;
    }

    if (!isdefined(target.origin))
        return;

    v_angles = isdefined(target.angles) ? target.angles : (0, 0, 0);
    v_offset = isdefined(target.dotn_offset) ? target.dotn_offset : (0, 0, 24);
    target.dotn_mdl = util::spawn_model(#"tag_origin", target.origin + v_offset, v_angles);
    target.dotn_hint_shown = target.dotn_hint;
    target.dotn_mdl thread directed_add_new_objective(#"enh_objective", 1, #"death", target.dotn_mdl, #"death", target.dotn_hint);
}

DOTN_MarkFollow(target)
{
    self endon(#"death");

    while (isdefined(target) && (!isai(target) || isalive(target)))
        wait 0.25;

    self delete();
}

DOTN_Unmark(target)
{
    if (isdefined(target.dotn_mdl))
    {
        target.dotn_mdl delete();
        target.dotn_mdl = undefined;
    }
}

// point for triggers
DOTN_PosOf(ent)
{
    if (!isdefined(ent))
        return undefined;

    if (!isdefined(ent.dotn_pos))
    {
        ent.dotn_pos = spawnstruct();
        ent.dotn_pos.origin = ent.origin;
        ent.dotn_pos.angles = ent.angles;
    }

    return ent.dotn_pos;
}

// point above an entity
DOTN_PosAbove(ent, n_z)
{
    if (!isdefined(ent))
        return undefined;

    if (!isdefined(ent.dotn_above) || distancesquared(ent.dotn_above_from, ent.origin) > 1)
    {
        ent.dotn_above = spawnstruct();
        ent.dotn_above.origin = ent.origin + (0, 0, n_z);
        ent.dotn_above.angles = ent.angles;
        ent.dotn_above_from = ent.origin;
        ent.dotn_above.dotn_offset = (0, 0, 0);
    }

    return ent.dotn_above;
}

DOTN_AnyHas(a_weapons)
{
    foreach (player in getplayers())
    {
        foreach (w_weapon in a_weapons)
        {
            if (isdefined(w_weapon) && player zm_weapons::has_weapon_or_upgrade(w_weapon))
                return true;
        }
    }

    return false;
}

DOTN_AnySilver()
{
    foreach (player in getplayers())
    {
        a_primaries = player getweaponslistprimaries();
        foreach (w_weapon in a_primaries)
        {
            if (player [[ @zm_utility<scripts\zm_common\zm_utility.gsc>::function_aa45670f ]](w_weapon, 0))
                return true;
        }
    }

    return false;
}

DOTN_BlueprintWatcher()
{
    level endon(#"end_game");

    level.dotn_bp_done = [];
    while (true)
    {
        s_result = level waittill(#"blueprint_completed");
        if (isdefined(s_result.blueprint) && isdefined(s_result.blueprint.name))
            level.dotn_bp_done[level.dotn_bp_done.size] = s_result.blueprint.name;
    }
}

DOTN_BlueprintDone(str_bp)
{
    foreach (str_name in level.dotn_bp_done)
    {
        if (str_name == str_bp)
            return true;
    }

    return false;
}

// blueprint parts on the ground
DOTN_BlueprintItems(str_bp)
{
    a_found = [];
    s_bp = [[ @zm_crafting<scripts\zm_common\zm_crafting.gsc>::function_b18074d0 ]](str_bp);
    if (!isdefined(s_bp) || !isdefined(s_bp.components))
        return a_found;

    a_items = getitemarray();
    foreach (item in a_items)
    {
        if (!isdefined(item) || !isdefined(item.item) || !isdefined(item.item.name))
            continue;

        foreach (w_part in s_bp.components)
        {
            if (isdefined(w_part) && isdefined(w_part.name) && w_part.name == item.item.name)
            {
                a_found[a_found.size] = item;
                break;
            }
        }
    }

    return a_found;
}

DOTN_Tables(str_bp)
{
    a_tables = [];
    if (isdefined(level.var_4fe2f84d) && isdefined(level.var_4fe2f84d[str_bp]))
    {
        foreach (s_stub in level.var_4fe2f84d[str_bp])
            a_tables[a_tables.size] = s_stub;
    }

    return a_tables;
}

DOTN_Werewolves()
{
    a_wolves = [];
    foreach (ai in getaiarchetypearray(#"werewolf"))
    {
        if (isalive(ai))
            a_wolves[a_wolves.size] = ai;
    }

    return a_wolves;
}

// werewolf helper
DOTN_WerewolfHelper(str_done_flag, s_spawn)
{
    if (!GetDvarInt(#"shield_enh_DirectedMode_ForceSpawn_DOTN", 0))
        return;

    level endon(#"end_game");

    n_idle = 15;
    while (!DOTN_Flag(str_done_flag))
    {
        if (DOTN_Werewolves().size > 0)
            n_idle = 0;
        else
            n_idle++;

        if (n_idle >= 15)
        {
            n_idle = 0;
            [[ @zombie_werewolf_util<script_387eab232fe22983.gsc>::function_47a88a0c ]](1, undefined, 1, s_spawn);
        }

        wait 1;
    }
}

DOTN_Nosferatus()
{
    a_nos = [];
    foreach (ai in getaiarchetypearray(#"nosferatu"))
    {
        if (isalive(ai) && ai.var_9fde8624 !== #"crimson_nosferatu")
            a_nos[a_nos.size] = ai;
    }

    return a_nos;
}

// nosferatu helper
DOTN_NosferatuHelper()
{
    if (!GetDvarInt(#"shield_enh_DirectedMode_ForceSpawn_DOTN", 0))
        return;

    level endon(#"end_game");

    while (!DOTN_Flag("bile_collected"))
    {
        if (DOTN_Nosferatus().size < 2)
        {
            s_loc = [[ @zm_ai_nosferatu<scripts\zm\ai\zm_ai_nosferatu.gsc>::function_6502a84d ]]();
            if (isdefined(s_loc))
            {
                ai = [[ @zm_ai_nosferatu<scripts\zm\ai\zm_ai_nosferatu.gsc>::function_74f25f8a ]](1, s_loc, 0, level.round_number);
                if (isdefined(ai))
                {
                    ai.ignore_enemy_count = 1;
                    ai.b_ignore_cleanup = 1;
                    ai.no_powerups = 1;
                    ai forceteleport(s_loc.origin, s_loc.angles);
                }
            }
        }

        wait 4;
    }
}

DOTN_BileDrops()
{
    a_bile = [];
    foreach (e_model in getentarray("script_model", "classname"))
    {
        if (isdefined(e_model.model) && e_model.model == #"hash_36f02781e6db9e53")
            a_bile[a_bile.size] = e_model;
    }

    return a_bile;
}

DOTN_ZodiacName(n_symbol)
{
    a_names = array("Aquarius", "Pisces", "Aries", "Taurus", "Gemini", "Cancer", "Leo", "Virgo", "Libra", "Scorpio", "Sagittarius", "Capricorn");
    if (!isdefined(n_symbol) || n_symbol < 1 || n_symbol > 12)
        return "?";

    return a_names[n_symbol - 1];
}

DOTN_Print(str_text)
{
    foreach (player in level.players)
        player iPrintLn(str_text);
}

DOTN_FrameWatcher()
{
    level endon(#"end_game");
    level waittill(#"hash_2588983e2be22ca5");
    level.dotn_frame_revealed = 1;
}

// stages
DOTN_StagePower()
{
    mdl_artifact = getent("artifact_mind", "script_noteworthy");
    while (!DOTN_Flag(#"power_on1") && !DOTN_Flag(#"hash_2daf5bdda85cc660"))
    {
        DOTN_Obj(1);
        DOTN_SyncMarks(array(mdl_artifact));
        wait 0.5;
    }
}

DOTN_StageShield()
{
    str_bp = #"zblueprint_shield_dual_wield";
    while (!DOTN_BlueprintDone(str_bp))
    {
        a_parts = DOTN_BlueprintItems(str_bp);
        if (a_parts.size > 0)
        {
            DOTN_Obj(2, 3 - a_parts.size, 3);
            DOTN_SyncMarks(a_parts);
        }
        else
        {
            DOTN_Obj(3);
            DOTN_SyncMarks(DOTN_Tables(str_bp));
        }

        wait 0.5;
    }
}

DOTN_StagePAP()
{
    a_stones = [];
    a_stones[0] = array(getent("gazing_stone_main_hall", "targetname"), "bedroom_charged", "main_hall");
    a_stones[1] = array(getent("gazing_stone_library", "targetname"), "library_charged", "library");
    a_stones[2] = array(getent("gazing_stone_cellar", "targetname"), "cellar_charged", "greenhouse");

    s_gate = struct::get("pap_gate_loc");
    while (!DOTN_Flag("open_pap"))
    {
        if (!isdefined(level.dotn_pap_events))
            level.dotn_pap_events = [];

        n_charged = 0;
        n_picked = 0;
        n_placed = 0;
        foreach (a_stone in a_stones)
        {
            if (DOTN_Flag(a_stone[1]))
                n_charged++;
            if (DOTN_Flag("crystal_" + a_stone[2]))
                n_picked++;
            if (DOTN_Flag("crystal_" + a_stone[2] + "_key"))
                n_placed++;
        }

        // key ready to pick up
        a_keys = [];
        s_active = undefined;
        foreach (s_event in level.dotn_pap_events)
        {
            if (!isdefined(s_event.mdl_key))
                continue;

            if (isdefined(s_event.b_key_ready) && s_event.b_key_ready)
                a_keys[a_keys.size] = s_event.mdl_key;
            else if (!isdefined(s_active))
                s_active = s_event;
        }

        if (a_keys.size > 0)
        {
            DOTN_Obj(10);
            DOTN_SyncMarks(a_keys);
        }
        else if (isdefined(s_active))
        {
            DOTN_PapVision(s_active);
        }
        else if (n_picked > n_placed)
        {
            DOTN_Obj(11, n_placed, 3);
            DOTN_SyncMarks(array(s_gate));
        }
        else
        {
            // gaze or charge
            a_gaze = [];
            a_charge = [];
            foreach (a_stone in a_stones)
            {
                if (DOTN_Flag("crystal_" + a_stone[2]))
                    continue;

                b_seen = false;
                foreach (s_event in level.dotn_pap_events)
                {
                    if (isdefined(s_event.mdl_key) && isdefined(s_event.mdl_key.var_db9b80c9) && s_event.mdl_key.var_db9b80c9 == a_stone[2])
                        b_seen = true;
                }

                if (b_seen)
                    continue;

                if (DOTN_Flag(a_stone[1]))
                    a_gaze[a_gaze.size] = a_stone[0];
                else
                    a_charge[a_charge.size] = a_stone[0];
            }

            if (a_gaze.size > 0)
            {
                DOTN_Obj(5);
                DOTN_SyncMarks(a_gaze);
            }
            else
            {
                DOTN_Obj(4, n_charged, 3);
                DOTN_SyncMarks(a_charge);
            }
        }

        wait 0.5;
    }

    DOTN_SyncMarks([]);
}

DOTN_PapVision(s_event)
{
    switch (s_event.str_type)
    {
        case "nos":
            if (isdefined(s_event.vol_transform) && (s_event.vol_transform.targetname === #"vol_transform_library" || s_event.vol_transform.targetname === "vol_transform_library"))
                t_spawn = getent("trigger_shadow_enemy_cemetery", "targetname");
            else
                t_spawn = getent("trigger_shadow_enemy_garden", "targetname");

            DOTN_Obj(6);
            DOTN_SyncMarks(array(DOTN_PosOf(t_spawn)));
            break;

        case "painting":
            e_painting = getent(s_event.str_hint, "targetname");
            DOTN_Obj(7);
            if (!isdefined(e_painting))
                DOTN_SyncMarks([]);
            else if (!DOTN_Flag("painting_clue"))
                DOTN_SyncMarks(array(struct::get(e_painting.target)));
            else
                DOTN_SyncMarks(array(struct::get(e_painting.script_noteworthy)));
            break;

        case "clock":
            s_clock = struct::get(s_event.str_hint, "script_noteworthy");
            DOTN_Obj(8);
            if (isdefined(s_clock) && !DOTN_Flag("clock"))
                DOTN_SyncMarks(array(struct::get(s_clock.target)));
            else
                DOTN_SyncMarks([]);
            break;

        case "trophy":
            DOTN_Obj(9);
            t_portal = getent("trigger_portal", "targetname");
            if (!DOTN_Flag("trophy_prints"))
            {
                if (isdefined(t_portal))
                    level.dotn_portal_org = t_portal.origin;

                DOTN_SyncMarks(array(struct::get(s_event.str_hint)));
            }
            else if (isdefined(t_portal) && isdefined(level.dotn_portal_org) && distancesquared(t_portal.origin, level.dotn_portal_org) > 64)
            {
                if (!isdefined(level.dotn_trophy_portal))
                {
                    level.dotn_trophy_portal = spawnstruct();
                    level.dotn_trophy_portal.origin = t_portal.origin;
                }

                DOTN_SyncMarks(array(level.dotn_trophy_portal));
            }
            else
            {
                DOTN_SyncMarks([]);
            }
            break;

        default:
            DOTN_Obj(5);
            DOTN_SyncMarks([]);
            break;
    }
}

DOTN_StageFolly()
{
    if (DOTN_AnyHas(array(level.var_f086136b, level.var_6fe89212, level.var_7b9ca97a)) || DOTN_Flag("ww_obtained"))
        return;

    while (!isdefined(level.var_79f3b34b) || !isdefined(level.var_44cff72))
        wait 0.5;

    while (!DOTN_Flag("ww_obtained") && !DOTN_AnyHas(array(level.var_f086136b, level.var_6fe89212, level.var_7b9ca97a)))
    {
        if (DOTN_Flag(#"hash_65224b2f37fb9446"))
        {
            DOTN_Obj(14);
            DOTN_SyncMarks(array(level.var_44cff72));
        }
        else
        {
            n_right = 0;
            a_marks = array(level.var_44cff72);
            foreach (e_lock in level.var_79f3b34b)
            {
                if (!isdefined(e_lock) || !isdefined(e_lock.n_solution))
                    continue;

                if (e_lock.n_rotation === e_lock.n_solution)
                {
                    n_right++;
                    continue;
                }

                foreach (s_symbol in struct::get_array("ww_lock_solution_" + e_lock.script_int))
                {
                    if (s_symbol.script_int === e_lock.n_solution)
                    {
                        s_symbol.dotn_offset = (0, 0, 48);
                        a_marks[a_marks.size] = s_symbol;
                    }
                }
            }

            DOTN_Obj(13, n_right, 4);
            DOTN_SyncMarks(a_marks);
        }

        wait 0.5;
    }

    DOTN_SyncMarks([]);
}

DOTN_StageSilver()
{
    s_bench = struct::get("silver_bullet_loc");
    while (!DOTN_AnySilver())
    {
        b_bullets = DOTN_BlueprintDone(#"zblueprint_mansion_silver_bullet") || (isdefined(s_bench) && isdefined(s_bench.s_unitrigger));
        if (b_bullets)
        {
            DOTN_Obj(19);
            DOTN_SyncMarks(array(s_bench));
        }
        else if (DOTN_BlueprintDone(#"zblueprint_mansion_silver_molten"))
        {
            a_parts = DOTN_BlueprintItems(#"zblueprint_mansion_silver_bullet");
            if (a_parts.size > 0)
            {
                DOTN_Obj(17, 3 - a_parts.size, 3);
                DOTN_SyncMarks(a_parts);
            }
            else
            {
                DOTN_Obj(18);
                DOTN_SyncMarks(DOTN_Tables(#"zblueprint_mansion_silver_bullet"));
            }
        }
        else
        {
            a_parts = DOTN_BlueprintItems(#"zblueprint_mansion_silver_molten");
            if (a_parts.size > 0)
            {
                DOTN_Obj(15, 3 - a_parts.size, 3);
                DOTN_SyncMarks(a_parts);
            }
            else
            {
                DOTN_Obj(16);
                DOTN_SyncMarks(DOTN_Tables(#"zblueprint_mansion_silver_molten"));
            }
        }

        wait 0.5;
    }

    DOTN_SyncMarks([]);
}

DOTN_StageWerewolf()
{
    if (DOTN_Flag("flag_player_grabbed_werewolf_prima") || DOTN_Flag("ww_lvl2_crafting_completed") || DOTN_AnyHas(array(level.var_6fe89212, level.var_7b9ca97a)))
        return;

    level thread DOTN_WerewolfHelper("flag_player_grabbed_werewolf_material");

    s_device = struct::get("s_prima_material_device");
    s_spawn = struct::get("s_prima_material_spawn_loc");
    while (!DOTN_Flag("flag_player_grabbed_werewolf_prima"))
    {
        if (DOTN_Flag("flag_player_grabbed_werewolf_material"))
        {
            if (isdefined(level.var_9332cecc) && level.var_9332cecc)
            {
                DOTN_Obj(23);
                DOTN_SyncMarks(array(s_spawn));
            }
            else
            {
                DOTN_Obj(22);
                DOTN_SyncMarks(array(s_device));
            }
        }
        else if (isdefined(level.var_98cb7c84) && isdefined(level.var_98cb7c84[0]) && isdefined(level.var_98cb7c84[0].var_817342a7))
        {
            DOTN_Obj(21);
            DOTN_SyncMarks(array(level.var_98cb7c84[0].var_817342a7));
        }
        else
        {
            DOTN_Obj(20);
            DOTN_SyncMarks(DOTN_Werewolves());
        }

        wait 0.5;
    }

    DOTN_SyncMarks([]);
}

DOTN_StageChaosTheory()
{
    while (!DOTN_Flag("ww_lvl2_crafting_completed") && !DOTN_AnyHas(array(level.var_6fe89212, level.var_7b9ca97a)))
    {
        a_frame = [];
        s_frame_pos = struct::get("s_wwlvl2_quest_pickup_1", "targetname");
        foreach (item in DOTN_BlueprintItems(#"zblueprint_mansion_ww_lvl2"))
        {
            if (isdefined(s_frame_pos) && distancesquared(item.origin, s_frame_pos.origin) < 10000)
                a_frame[a_frame.size] = item;
        }

        if (a_frame.size > 0)
        {
            DOTN_Obj(25);
            DOTN_SyncMarks(a_frame);
        }
        else if (!isdefined(level.dotn_frame_revealed))
        {
            DOTN_Obj(24);
            a_scenes = scene::get_active_scenes(#"p8_fxanim_zm_man_bookcase_04_bundle");
            if (isdefined(a_scenes) && isdefined(a_scenes[0]) && isdefined(a_scenes[0].scene_ents))
                DOTN_SyncMarks(array(a_scenes[0].scene_ents[#"prop 1"]));
            else
                DOTN_SyncMarks([]);
        }
        else
        {
            DOTN_Obj(26);
            DOTN_SyncMarks(DOTN_Tables(#"zblueprint_mansion_ww_lvl2"));
        }

        wait 0.5;
    }

    DOTN_SyncMarks([]);
}

DOTN_StageAnnihilator()
{
    s_device = struct::get("s_prima_material_device");
    s_spawn = struct::get("s_prima_material_spawn_loc");
    s_summon = struct::get("summon_crm_nos");
    while (!DOTN_AnyHas(array(level.var_7b9ca97a)))
    {
        if (!DOTN_Flag("flag_player_grabbed_catalyst_material"))
        {
            DOTN_AnnihilatorBat();
        }
        else if (!DOTN_Flag("flag_player_grabbed_nosferatu_material"))
        {
            DOTN_AnnihilatorNosferatu(s_summon);
        }
        else if (!DOTN_Flag("flag_player_grabbed_bat_prima") || !DOTN_Flag("flag_player_grabbed_nosferatu_prima"))
        {
            n_done = DOTN_Flag("flag_player_grabbed_bat_prima") + DOTN_Flag("flag_player_grabbed_nosferatu_prima");
            DOTN_Obj(34, n_done, 2);
            if (DOTN_Flag(#"hash_1462d174d4023e58"))
                DOTN_SyncMarks(array(s_spawn));
            else
                DOTN_SyncMarks(array(s_device));
        }
        else
        {
            DOTN_AnnihilatorPart();
        }

        wait 0.5;
    }

    DOTN_SyncMarks([]);
}

DOTN_AnnihilatorBat()
{
    if (isdefined(level.var_b434e769))
    {
        DOTN_Obj(29);
        DOTN_SyncMarks(array(level.var_b434e769));
        return;
    }

    a_bats = [];
    foreach (ai_bat in getaiarchetypearray(#"bat"))
    {
        if (isalive(ai_bat) && isdefined(ai_bat.var_126d7bef) && ai_bat.var_126d7bef)
            a_bats[a_bats.size] = ai_bat;
    }

    if (a_bats.size > 0)
    {
        DOTN_Obj(28);
        DOTN_SyncMarks(a_bats);
        return;
    }

    a_lit = [];
    if (isdefined(level.var_c40da3d5))
    {
        foreach (s_lantern in level.var_c40da3d5)
        {
            if (isdefined(s_lantern) && isdefined(s_lantern.mdl_fx))
                a_lit[a_lit.size] = s_lantern.mdl_fx;
        }
    }

    DOTN_Obj(27);
    DOTN_SyncMarks(a_lit);
}

DOTN_AnnihilatorNosferatu(s_summon)
{
    if (isdefined(level.var_8e7ee650) && isdefined(level.var_8e7ee650[0]) && isdefined(level.var_8e7ee650[0].var_817342a7))
    {
        DOTN_Obj(33);
        DOTN_SyncMarks(array(level.var_8e7ee650[0].var_817342a7));
        return;
    }

    a_crimson = [];
    foreach (ai in getaiarchetypearray(#"nosferatu"))
    {
        if (isalive(ai) && ai.var_9fde8624 === #"crimson_nosferatu")
            a_crimson[a_crimson.size] = ai;
    }

    b_summoned = isdefined(s_summon) && isdefined(s_summon.s_unitrigger) && s_summon.s_unitrigger.registered === 0;
    if (a_crimson.size > 0 || b_summoned)
    {
        DOTN_Obj(32);
        DOTN_SyncMarks(a_crimson);
    }
    else if (DOTN_Flag("bile_collected"))
    {
        DOTN_Obj(31);
        DOTN_SyncMarks(array(s_summon));
    }
    else
    {
        if (!isdefined(level.dotn_nos_helper))
        {
            level.dotn_nos_helper = 1;
            level thread DOTN_NosferatuHelper();
        }

        // bile first
        DOTN_Obj(30, isdefined(level.n_bile) ? level.n_bile : 0, 3);
        DOTN_SyncMarks(arraycombine(DOTN_BileDrops(), DOTN_Nosferatus(), 0, 0));
    }
}

DOTN_AnnihilatorPart()
{
    s_pile = undefined;
    foreach (s_pos in struct::get_array("ww_lvl3_part_3_pos"))
    {
        if (isdefined(s_pos.var_3dd3b66e) && s_pos.var_3dd3b66e)
            s_pile = s_pos;
    }

    a_part = [];
    a_items = getitemarray();
    foreach (item in a_items)
    {
        if (isdefined(item) && isdefined(item.item) && item.item.name === #"zitem_chaos_lvl3_part_3")
            a_part[a_part.size] = item;
    }

    if (a_part.size > 0)
    {
        DOTN_Obj(36);
        DOTN_SyncMarks(a_part);
    }
    else if (isdefined(s_pile) && !(isdefined(s_pile.var_ac144521) && s_pile.var_ac144521))
    {
        DOTN_Obj(35);
        DOTN_SyncMarks(array(s_pile));
    }
    else
    {
        DOTN_Obj(37);
        DOTN_SyncMarks(DOTN_Tables(#"zblueprint_chaos_lvl3"));
    }
}

DOTN_StageEffigy()
{
    s_scarecrow = struct::get(#"p8_fxanim_zm_man_wm_01_bundle", "scriptbundlename");
    e_stone = getent("health_stone", "targetname");
    while (!DOTN_Flag(#"cemetery_open"))
    {
        if (!DOTN_Flag(#"gazed_greenhouse"))
        {
            DOTN_Obj(38);
            DOTN_SyncMarks(array(getent("gazing_stone_cellar", "targetname")));
        }
        else if (!DOTN_Flag(#"stick_done"))
        {
            a_marks = [];
            foreach (e_stick in getentarray("stick_man_stick", "script_noteworthy"))
            {
                s_fall = struct::get(e_stick.target);
                if (isdefined(s_fall) && isdefined(s_fall.s_unitrigger))
                {
                    if (s_fall.s_unitrigger.registered !== 0)
                        a_marks[a_marks.size] = s_fall;
                }
                else
                {
                    a_marks[a_marks.size] = e_stick;
                }
            }

            DOTN_Obj(39, isdefined(level.var_94975706) ? level.var_94975706 : 0, 5);
            DOTN_SyncMarks(a_marks);
        }
        else if (!DOTN_Flag(#"portrait_found"))
        {
            DOTN_Obj(40);
            if (isdefined(level.var_ead1145a) && level.dotn_chosen !== level.var_ead1145a)
            {
                level.dotn_chosen = level.var_ead1145a;
                ShieldLog("[DOTN directed] chosen " + level.var_ead1145a.name + " bot " + isbot(level.var_ead1145a) + " grave trigger " + isdefined(level.var_76c1632f));
                DOTN_Print("^3The Effigy: ^7" + level.var_ead1145a.name + "^3 must interact with their grave (1912).");
            }

            DOTN_GraveFallback();
            DOTN_SyncMarks(array(level.var_76c1632f));
        }
        else if (!DOTN_Flag(#"stick_ready") && !DOTN_Flag(#"stick_drag") && !DOTN_Flag(#"stick_rise"))
        {
            level.dotn_stuck_time = undefined;
            DOTN_ForceFire(1);
            DOTN_Obj(41);
            DOTN_SyncMarks(array(s_scarecrow, struct::get("stick_drag_loc")));
        }
        else if (!DOTN_Flag(#"stick_rise"))
        {
            DOTN_ForceFire(1);
            DOTN_Obj(42);
            DOTN_SoloDrag();
            DOTN_SyncMarks(array(struct::get("stick_drag_loc")));
        }
        else if (!DOTN_Flag(#"stone_visible"))
        {
            DOTN_ForceFire(0);
            // ghost spots
            e_spawn = getent("stick_guide", "targetname");
            if (isdefined(level.e_guide) && isdefined(e_spawn) && distancesquared(level.e_guide.origin, e_spawn.origin) > 10000)
            {
                level.dotn_ghost_moved = 1;
                DOTN_Obj(66);
                DOTN_SyncMarks(array(level.e_guide, e_stone));
            }
            else if (isdefined(level.dotn_ghost_moved))
            {
                // spirit uses the stone
                DOTN_Obj(75);
                DOTN_SyncMarks(array(e_stone));
            }
            else
            {
                DOTN_Obj(43);
                DOTN_SyncMarks(struct::get_array("stick_guide_loc"));
            }
        }
        else if (!DOTN_Flag(#"cemetery_defend"))
        {
            DOTN_Obj(44);
            DOTN_SyncMarks(array(e_stone));
        }
        else if (!DOTN_Flag(#"cemetery_done"))
        {
            DOTN_Obj(45);
            DOTN_SyncMarks([]);
        }
        else
        {
            DOTN_Obj(46);
            DOTN_SyncMarks(array(e_stone));
        }

        wait 0.5;
    }

    DOTN_ForceFire(0);
    DOTN_SyncMarks([]);
}

// solo portal fallback
DOTN_SoloDrag()
{
    if (!DOTN_Flag(#"stick_ready") || DOTN_Flag(#"stick_drag") || getplayers().size > 1)
    {
        level.dotn_stuck_time = undefined;
        return;
    }

    if (!isdefined(level.dotn_stuck_time))
        level.dotn_stuck_time = gettime();

    if (gettime() - level.dotn_stuck_time < 3000 || isdefined(level.dotn_drag_ent))
        return;

    s_loc = struct::get("stick_drag_loc");
    if (!isdefined(s_loc))
        return;

    ShieldLog("[DOTN directed] solo: placing the Scarecrow's drag portal");
    level.dotn_drag_ent = util::spawn_model(#"tag_origin", s_loc.origin, (0, 0, 0));
    level.dotn_drag_ent.targetname = "entity_drag";
    level thread DOTN_SoloDragCleanup();
}

DOTN_SoloDragCleanup()
{
    level flag::wait_till_timeout(20, #"stick_drag");
    if (isdefined(level.dotn_drag_ent))
        level.dotn_drag_ent delete();
    level.dotn_drag_ent = undefined;
}

// grave fallback
DOTN_GraveFallback()
{
    s_stub = level.var_76c1632f;
    if (!isdefined(s_stub) || !isdefined(s_stub.origin) || DOTN_Flag(#"portrait_found"))
        return;

    foreach (player in getplayers())
    {
        if (isbot(player) || !isalive(player) || !player usebuttonpressed())
            continue;

        if (distancesquared(player.origin, s_stub.origin) > 9216)
            continue;

        wait 0.5;
        if (DOTN_Flag(#"portrait_found"))
            return;

        e_chosen = level.var_ead1145a;
        if (isdefined(e_chosen) && e_chosen != player && !isbot(e_chosen) && isalive(e_chosen))
            continue;

        ShieldLog("[DOTN directed] grave fallback for " + player.name);
        if (!isdefined(e_chosen) || e_chosen != player)
        {
            if (isdefined(e_chosen) && isdefined(e_chosen.str_name))
                player.str_name = e_chosen.str_name;

            level.var_ead1145a = player;
            level.dotn_chosen = player;
        }

        player.var_d62b4d4 = s_stub.var_d62b4d4;
        player thread [[ @namespace_b6ca3ccc<script_18eb520705898614.gsc>::function_50955e48 ]]();
        zm_unitrigger::unregister_unitrigger(s_stub);
        level flag::set(#"portrait_found");
        return;
    }
}

DOTN_StageTelescope()
{
    str_quest = #"hash_559b7237b8acece2";
    s_device = struct::get(#"p8_fxanim_zm_man_beam_device_bundle", "scriptbundlename");
    e_wheel = getent("mdl_tel_wheel", "targetname");
    e_stone = getent("stone_obs", "targetname");
    while (!DOTN_Flag(#"greenhouse_open"))
    {
        n_step = 0;
        if (isdefined(level._ee) && isdefined(level._ee[str_quest]))
            n_step = level._ee[str_quest].current_step;

        if (!DOTN_Flag(#"gazed_library"))
        {
            DOTN_Obj(47);
            DOTN_SyncMarks(array(getent("gazing_stone_library", "targetname")));
        }
        else if (!DOTN_Flag(#"ley_start"))
        {
            DOTN_Obj(48);
            DOTN_SyncMarks(array(s_device));
        }
        else if (!DOTN_Flag(#"rings_done"))
        {
            n_aligned = 0;
            foreach (e_ring in array(level.var_ddfdc3b6, level.var_6a6d4760, level.var_bfd6fc7e))
            {
                if (isdefined(e_ring) && isdefined(e_ring.v_start) && distancesquared(e_ring.v_start, e_ring.origin) <= 25)
                    n_aligned++;
            }

            // undo the scramble
            a_rings = struct::get_array(#"control_ring", "script_string");
            s_next = undefined;
            n_turns = 0;
            if (isdefined(level.dotn_rings))
            {
                for (n_ring = 0; n_ring < 3 && !isdefined(s_next); n_ring++)
                {
                    if (level.dotn_rings[n_ring] == 0)
                        continue;

                    foreach (s_ring in a_rings)
                    {
                        if (DOTN_RingIndex(s_ring.script_noteworthy) === n_ring)
                            s_next = s_ring;
                    }
                    n_turns = level.dotn_rings[n_ring];
                }
            }

            if (isdefined(s_next) && n_turns > 6)
            {
                DOTN_Obj(67, 12 - n_turns);
                DOTN_SyncMarks(array(s_next));
            }
            else if (isdefined(s_next))
            {
                DOTN_Obj(68, n_turns);
                DOTN_SyncMarks(array(s_next));
            }
            else
            {
                DOTN_Obj(49, n_aligned, 3);
                DOTN_SyncMarks(a_rings);
            }
        }
        else if (!DOTN_Flag(#"combo_done"))
        {
            // dial the signs
            a_marks = [];
            if (isdefined(level.var_d181080c) && level.var_d181080c.size == 3)
            {
                for (i = 0; i < 3; i++)
                {
                    e_symbol = level.var_d181080c[i];
                    if (!isdefined(e_symbol) || !isdefined(e_symbol.script_int))
                        continue;

                    s_pos = DOTN_PosAbove(e_symbol, 32);
                    s_pos.dotn_hint = 40000 + i * 12 + e_symbol.script_int - 1;
                    a_marks[a_marks.size] = s_pos;
                }

                if (level.dotn_zodiac !== level.var_d181080c[0] && isdefined(level.var_d181080c[2]))
                {
                    level.dotn_zodiac = level.var_d181080c[0];
                    DOTN_Print("^3Telescope code: ^7" + DOTN_ZodiacName(level.var_d181080c[0].script_int) + " > " + DOTN_ZodiacName(level.var_d181080c[1].script_int) + " > " + DOTN_ZodiacName(level.var_d181080c[2].script_int));
                }
            }
            a_marks[a_marks.size] = e_wheel;

            DOTN_Obj(50);
            DOTN_SyncMarks(a_marks);
        }
        else if (n_step < 3)
        {
            if (!DOTN_Flag(#"wheel_locked"))
            {
                a_marks = [];
                a_cranks = struct::get_script_bundle_instances("scene", #"p8_fxanim_zm_man_dome_crank_wheel_bundle");
                if (isdefined(a_cranks) && a_cranks.size > 0)
                {
                    s_crank = a_cranks[getfirstarraykey(a_cranks)];
                    if (isdefined(s_crank))
                        a_marks[a_marks.size] = s_crank;
                }

                a_marks[a_marks.size] = DOTN_PosOf(getent("trigger_obs_wheel_lock", "targetname"));
                DOTN_Obj(51);
                DOTN_SyncMarks(a_marks);
            }
            else
            {
                DOTN_Obj(52);
                // trap then telescope
                DOTN_SyncMarks(array(DOTN_PosOf(getent("werewolfer_trap_touch", "targetname")), level.mdl_telescope));
            }
        }
        else if (!DOTN_Flag(#"house_defend"))
        {
            DOTN_Obj(53);
            DOTN_SyncMarks(array(e_stone));
        }
        else if (!DOTN_Flag(#"hash_b240a9137ecc6f9"))
        {
            DOTN_Obj(54);
            DOTN_SyncMarks([]);
        }
        else
        {
            DOTN_Obj(55);
            DOTN_SyncMarks(array(e_stone));
        }

        wait 0.5;
    }

    DOTN_SyncMarks([]);
}

DOTN_StageKnights()
{
    e_stone = getent("stone_forest", "targetname");
    a_sets = [];
    a_sets[0] = array("kp_fireplace_main_hall", #"kp_upg_main", "main_hall");
    a_sets[1] = array("kp_fireplace_cemetery", #"kp_upg_dead", "cemetery");
    a_sets[2] = array("kp_fireplace_greenhouse", #"kp_upg_green", "greenhouse");
    b_helper = false;
    while (!DOTN_Flag(#"forest_open"))
    {
        if (!DOTN_Flag(#"gazed_main_hall"))
        {
            DOTN_Obj(56);
            DOTN_SyncMarks(array(getent("gazing_stone_main_hall", "targetname")));
        }
        else if (!DOTN_Flag(#"kp_upg_main") || !DOTN_Flag(#"kp_upg_dead") || !DOTN_Flag(#"kp_upg_green"))
        {
            n_done = 0;
            a_current = undefined;
            foreach (a_set in a_sets)
            {
                if (DOTN_Flag(a_set[1]))
                {
                    n_done++;
                    continue;
                }

                if (!isdefined(a_current) || (DOTN_FireplaceCount(a_set[2]) > 0 && DOTN_FireplaceCount(a_current[2]) == 0))
                    a_current = a_set;
            }

            n_next = DOTN_FireplaceCount(a_current[2]);
            s_next = undefined;
            foreach (s_fireplace in struct::get_array(a_current[0], "script_noteworthy"))
            {
                if (n_next >= 4 && s_fireplace.script_int === 3)
                    s_next = struct::get(s_fireplace.target);
                else if (s_fireplace.script_int === n_next)
                    s_next = s_fireplace;
            }

            if (n_next >= 4)
            {
                DOTN_Obj(74);
                DOTN_SyncMarks(array(s_next));
            }
            else if (!DOTN_AnyBlue())
            {
                DOTN_BlueFire(s_next);
            }
            else
            {
                DOTN_Obj(57, n_done, 3);
                DOTN_SyncMarks(array(s_next));
            }
        }
        else if (!DOTN_Flag(#"knight_main_hall_stationed") || !DOTN_Flag(#"knight_cemetery_stationed") || !DOTN_Flag(#"knight_greenhouse_stationed"))
        {
            a_knights = [];
            a_knights[0] = array("main_hall", #"hash_775ff2ad49f494a7", #"knight_main_hall_stationed", level.var_fbcb1d5b, "kp_mark_lion");
            a_knights[1] = array("cemetery", #"hash_7583b516d2aab62e", #"knight_cemetery_stationed", level.var_abe1b67c, "kp_mark_cobra");
            a_knights[2] = array("greenhouse", #"hash_4ee2d51615eadbb", #"knight_greenhouse_stationed", level.var_c22f75e6, "kp_mark_wolf");

            a_marks = [];
            n_done = 0;
            foreach (a_knight in a_knights)
            {
                if (DOTN_Flag(a_knight[2]))
                {
                    n_done++;
                }
                else if (!DOTN_Flag(a_knight[1]))
                {
                    foreach (s_loc in struct::get_array("knight_protector_loc"))
                    {
                        if (s_loc.script_string === a_knight[0])
                            a_marks[a_marks.size] = s_loc;
                    }
                }
                else if (isdefined(a_knight[3]))
                {
                    a_marks[a_marks.size] = a_knight[3];
                    a_marks[a_marks.size] = getent(a_knight[4], "script_noteworthy");
                }
            }

            DOTN_Obj(58, n_done, 3);
            DOTN_SyncMarks(a_marks);
        }
        else if (!DOTN_Flag(#"kp1_connect") || !DOTN_Flag(#"kp2_connect") || !DOTN_Flag(#"kp3_connect"))
        {
            a_marks = [];
            n_done = 0;
            a_links = array(array(#"kp1_connect", level.var_fbcb1d5b), array(#"kp2_connect", level.var_abe1b67c), array(#"kp3_connect", level.var_c22f75e6));
            foreach (a_link in a_links)
            {
                if (DOTN_Flag(a_link[0]))
                    n_done++;
                else if (isdefined(a_link[1]))
                    a_marks[a_marks.size] = a_link[1];
            }

            DOTN_Obj(59, n_done, 3);
            DOTN_SyncMarks(a_marks);
        }
        else if (!DOTN_Flag(#"forest_done"))
        {
            if (!b_helper)
            {
                b_helper = true;
                level thread DOTN_WerewolfHelper(#"forest_done", struct::get("zone_forest_n", "script_noteworthy"));
            }

            DOTN_Obj(60);
            DOTN_SyncMarks(DOTN_Werewolves());
        }
        else if (!DOTN_Flag(#"forest_assault"))
        {
            DOTN_Obj(61);
            DOTN_SyncMarks(array(e_stone));
        }
        else if (!DOTN_Flag(#"hash_6402d013069eb3a"))
        {
            DOTN_Obj(62);
            DOTN_SyncMarks([]);
        }
        else
        {
            DOTN_Obj(63);
            DOTN_SyncMarks(array(e_stone));
        }

        wait 0.5;
    }

    DOTN_SyncMarks([]);
}

DOTN_AnyBlue()
{
    foreach (player in getplayers())
    {
        if (isdefined(player.is_blue) && player.is_blue)
            return true;
    }

    return false;
}

// blue fire
DOTN_BlueFire(s_fireplace)
{
    v_ref = isdefined(s_fireplace) ? s_fireplace.origin : (0, 0, 0);
    e_active = undefined;
    e_cored = undefined;
    e_any = undefined;
    if (isdefined(level.var_ba53c5c5))
    {
        foreach (e_trap in level.var_ba53c5c5)
        {
            if (!isdefined(e_trap))
                continue;

            if (isdefined(e_trap._trap_in_use) && e_trap._trap_in_use)
                e_active = e_trap;
            else if (isdefined(e_trap.var_23aecef0) && e_trap.var_23aecef0 && (!isdefined(e_cored) || distancesquared(e_trap.origin, v_ref) < distancesquared(e_cored.origin, v_ref)))
                e_cored = e_trap;
            else if (!isdefined(e_any) || distancesquared(e_trap.origin, v_ref) < distancesquared(e_any.origin, v_ref))
                e_any = e_trap;
        }
    }

    if (isdefined(e_active))
    {
        DOTN_Obj(72);
        DOTN_SyncMarks(array(DOTN_PosOf(e_active)));
    }
    else if (isdefined(e_cored))
    {
        DOTN_Obj(71);
        DOTN_SyncMarks(array(DOTN_TrapSlot(e_cored)));
    }
    else if (isdefined(level.var_940ee624) && level.var_940ee624 > 0 && isdefined(e_any))
    {
        DOTN_Obj(70);
        DOTN_SyncMarks(array(DOTN_TrapSlot(e_any)));
    }
    else
    {
        a_cores = [];
        if (isdefined(level.var_4f17d729))
        {
            foreach (s_stub in level.var_4f17d729)
            {
                if (isdefined(s_stub) && isdefined(s_stub.mdl))
                    a_cores[a_cores.size] = s_stub.mdl;
            }
        }

        DOTN_Obj(69);
        DOTN_SyncMarks(a_cores);
    }
}

// fire trap
DOTN_TrapSlot(e_trap)
{
    if (isdefined(e_trap.var_3a2026c0) && isdefined(e_trap.var_3a2026c0[0]))
        return e_trap.var_3a2026c0[0];

    return DOTN_PosOf(e_trap);
}

// next fireplace
DOTN_FireplaceCount(str_set)
{
    switch (str_set)
    {
        case "main_hall":
            return isdefined(level.var_835c3546) ? level.var_835c3546 : 0;
        case "cemetery":
            return isdefined(level.var_2ba64f64) ? level.var_2ba64f64 : 0;
    }

    return isdefined(level.var_94c6e50c) ? level.var_94c6e50c : 0;
}

DOTN_StageBoss()
{
    s_door = struct::get("s_forest_door");
    while (!DOTN_Flag(#"boss_fight_started"))
    {
        DOTN_Obj(64);
        DOTN_SyncMarks(array(s_door));
        wait 0.5;
    }

    DOTN_SyncMarks([]);
    while (!DOTN_Flag(#"hash_25d8c88ff3f91ee5"))
    {
        n_step = 0;
        if (isdefined(level._ee) && isdefined(level._ee[#"zm_mansion_ww"]))
            n_step = level._ee[#"zm_mansion_ww"].current_step;

        // phase 2: survive
        if (n_step == 1)
        {
            DOTN_Obj(73);
            DOTN_SyncMarks([]);
        }
        else
        {
            DOTN_Obj(65, n_step + 1, 3);
            DOTN_SyncMarks(DOTN_BossMarks());
        }

        wait 0.5;
    }

    DOTN_SyncMarks([]);
}

// sigil statues
DOTN_BossMarks()
{
    a_marks = [];
    if (!isdefined(level.s_boss) || !isdefined(level.s_boss.var_2d102ea7) || !isdefined(level.var_b5fff38b))
        return a_marks;

    n_target = level.s_boss.var_2d102ea7;
    if (isdefined(level.var_60ce0a79) && isdefined(level.var_60ce0a79[n_target]))
        a_marks[a_marks.size] = level.var_60ce0a79[n_target];

    for (i = 1; i <= 3; i++)
    {
        e_statue = level.var_b5fff38b[i];
        if (!isdefined(e_statue) || !isdefined(e_statue.var_d707e889) || !isdefined(e_statue.unitrigger_stub))
            continue;

        if (!(isdefined(e_statue.unitrigger_stub.var_235457fd) && e_statue.unitrigger_stub.var_235457fd))
            continue;

        n_cur = isdefined(e_statue.var_ae187a59) ? e_statue.var_ae187a59 : 0;
        if (n_cur > 0 && e_statue.var_d707e889[n_cur] === n_target)
            continue;

        n_uses = 0;
        for (k = 1; k <= 4; k++)
        {
            if (e_statue.var_d707e889[k] === n_target)
                n_uses = n_cur == 0 ? k : (k - n_cur + 4) % 4;
        }

        s_trig = struct::get("boss_statue_trig_" + i, "targetname");
        if (isdefined(s_trig) && n_uses > 0)
        {
            s_trig.dotn_hint = n_uses;
            a_marks[a_marks.size] = s_trig;
        }
    }

    return a_marks;
}

// skip
DOTN_Skip(n_stage)
{
    if (n_stage <= 0)
        return;

    ShieldLog("[directed] skipping to stage " + n_stage);
    DOTN_Print("^3Directed Mode: skipping ahead, please wait...");

    // power and shield
    if (!DOTN_Flag(#"power_on1"))
    {
        level notify(#"hash_3e80d503318a5674", {#player:level.players[0]});
        level flag::wait_till_timeout(15, #"power_on1");
    }

    s_bp = [[ @zm_crafting<scripts\zm_common\zm_crafting.gsc>::function_b18074d0 ]](#"zblueprint_shield_dual_wield");
    if (isdefined(s_bp) && isdefined(s_bp.var_54a97edd))
    {
        foreach (player in getplayers())
        {
            if (!player hasweapon(s_bp.var_54a97edd))
                player zm_weapons::weapon_give(s_bp.var_54a97edd);
        }
    }
    level.dotn_bp_done[level.dotn_bp_done.size] = #"zblueprint_shield_dual_wield";

    if (n_stage >= 2 && !DOTN_Flag("open_pap"))
        DOTN_SkipPAP();

    a_ww = array(level.var_f086136b, level.var_6fe89212, level.var_7b9ca97a);
    if (n_stage >= 3 && !DOTN_AnyHas(a_ww))
    {
        level flag::set("ww_obtained");
        foreach (player in getplayers())
            player zm_weapons::weapon_give(level.var_f086136b);
    }

    if (n_stage >= 4 && !DOTN_AnySilver())
    {
        foreach (player in getplayers())
            DOTN_SkipSilver(player);
    }

    if (n_stage >= 5 && !DOTN_AnyHas(array(level.var_6fe89212, level.var_7b9ca97a)))
    {
        foreach (player in getplayers())
        {
            player zm_weapons::weapon_take(level.var_f086136b);
            player zm_weapons::weapon_give(level.var_6fe89212);
        }
        level notify(#"ww_lvl2_crafted");
    }

    if (n_stage >= 6 && !DOTN_AnyHas(array(level.var_7b9ca97a)))
    {
        // stops the bat lanterns
        level flag::set("flag_player_grabbed_catalyst_material");
        foreach (player in getplayers())
        {
            player zm_weapons::weapon_take(level.var_6fe89212);
            player zm_weapons::weapon_give(level.var_7b9ca97a);
        }
        level notify(#"ww_lvl3_crafted");
    }

    if (n_stage >= 7 && !DOTN_Flag(#"cemetery_open"))
        DOTN_SkipQuest(#"hash_578d0d7709a00e6e", 2, #"cemetery_open");
    if (n_stage >= 8 && !DOTN_Flag(#"greenhouse_open"))
        DOTN_SkipQuest(#"hash_559b7237b8acece2", 3, #"greenhouse_open");
    if (n_stage >= 9 && !DOTN_Flag(#"forest_open"))
        DOTN_SkipQuest(#"zm_mansion_triad", 3, #"forest_open");

    DOTN_Print("^3Directed Mode: skip done.");
}

DOTN_SkipPAPKeys()
{
    level endon(#"end_game");

    scene::add_scene_func(#"p8_fxanim_zm_man_ooze_clump_bundle", @mansion_pap<scripts\zm\zm_mansion_pap_quest.gsc>::function_93e11617, "trails", level.players[0]);
    foreach (str_key in array("main_hall", "library", "greenhouse"))
        [[ @mansion_pap<scripts\zm\zm_mansion_pap_quest.gsc>::function_94fc7512 ]](str_key);
    [[ @mansion_pap<scripts\zm\zm_mansion_pap_quest.gsc>::function_94fc7512 ]]();
}

DOTN_SkipPAP()
{
    level thread DOTN_SkipPAPKeys();

    s_gate = struct::get("pap_gate_loc");
    if (isdefined(s_gate) && isdefined(s_gate.var_47323b73))
        zm_unitrigger::unregister_unitrigger(s_gate.var_47323b73);

    level flag::wait_till_timeout(30, "open_pap");
    if (!DOTN_Flag("open_pap"))
    {
        ShieldLog("[DOTN directed] PaP gate scene didn't open it, forcing");
        level flag::set("unlock_pap_gate");
        level flag::wait_till_timeout(10, "open_pap");
    }

    // the stone quests start on open_pap
    wait 3;
}

DOTN_SkipSilver(player)
{
    a_primaries = player getweaponslistprimaries();
    foreach (w_weapon in a_primaries)
    {
        if (zm_weapons::is_wonder_weapon(w_weapon))
            continue;

        if (!isdefined(player.var_1ab0a315))
            player thread [[ @mansion_silver_bullet<scripts\zm\zm_mansion_silver_bullet.gsc>::pap_watcher ]]();

        player [[ @zm_utility<scripts\zm_common\zm_utility.gsc>::function_28ee38f4 ]](w_weapon, 0, 1);
        player flag::set(#"hash_56504ef435e17076");
        return;
    }
}

DOTN_SkipQuest(str_quest, n_last, str_done_flag)
{
    DIR_EndSteps(str_quest, 99);
    level flag::wait_till_timeout(15, str_done_flag);
    ShieldLog("[directed] skipped quest, done " + DOTN_Flag(str_done_flag));
}

// end quest steps
DIR_EndSteps(str_quest, n_target)
{
    for (i = 0; i < 60 && !(isdefined(level._ee) && isdefined(level._ee[str_quest]) && level._ee[str_quest].started); i++)
        wait 0.5;

    if (!isdefined(level._ee) || !isdefined(level._ee[str_quest]) || !level._ee[str_quest].started)
    {
        ShieldLog("[directed] can't skip, quest not started");
        return false;
    }

    s_ee = level._ee[str_quest];
    for (n_guard = 0; n_guard < 60 && !s_ee.completed && s_ee.current_step < n_target; n_guard++)
    {
        n_current = s_ee.current_step;
        s_step = s_ee.steps[n_current];
        if (isdefined(s_step) && s_step.started)
            s_step notify(#"end_early");

        for (j = 0; j < 60 && s_ee.current_step == n_current && !s_ee.completed; j++)
            wait 0.25;
        wait 0.5;
    }

    ShieldLog("[directed] skipped to step " + s_ee.current_step);
    return true;
}

// power switches
DIR_PowerOn()
{
    foreach (e_switch in getentarray("use_elec_switch", "targetname"))
    {
        str_flag = isdefined(e_switch.script_int) ? "power_on" + e_switch.script_int : "power_on";
        if (!DOTN_Flag(str_flag))
        {
            e_switch notify(#"trigger", {#activator:level.players[0]});
            wait 0.5;
        }
    }
}

DIR_Give(player, w_weapon)
{
    if (isdefined(w_weapon) && w_weapon != level.weaponnone && !player hasweapon(w_weapon))
        player zm_weapons::weapon_give(w_weapon);
}

DOTNDirectedMode()
{
    level thread DOTN_BlueprintWatcher();
    level thread DOTN_FrameWatcher();

    wait 1;
    Directed_WaitForSave();

    level thread Directed_SetRoundCap(4);
    DOTN_StagePower();

    level thread Directed_SetRoundCap(7);
    DOTN_StageShield();
    DOTN_StagePAP();

    level thread Directed_SetRoundCap(10);
    DOTN_StageFolly();
    DOTN_StageSilver();
    DOTN_StageWerewolf();
    DOTN_StageChaosTheory();

    level thread Directed_SetRoundCap(12);
    DOTN_StageAnnihilator();

    level thread Directed_SetRoundCap(16);
    DOTN_StageEffigy();

    level thread Directed_SetRoundCap(18);
    DOTN_StageTelescope();

    level thread Directed_SetRoundCap(20);
    DOTN_StageKnights();

    level thread Directed_SetRoundCap(25);
    DOTN_StageBoss();

    DOTN_SyncMarks([]);
    level thread Directed_SetObjective(999);
    level thread Directed_Change_GameOver_Screen();
}
