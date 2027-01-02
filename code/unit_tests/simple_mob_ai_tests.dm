/mob/living/simple_animal/hostile/unit_test_ai
	name = "AI test hostile"
	icon_state = "mouse_gray"
	icon_living = "mouse_gray"
	icon_dead = "mouse_gray_dead"
	melee_damage_lower = 5
	melee_damage_upper = 5
	wander = FALSE

/mob/living/simple_animal/unit_test_ai_target
	name = "AI test target"
	icon_state = "mouse_brown"
	icon_living = "mouse_brown"
	icon_dead = "mouse_brown_dead"
	wander = FALSE

/mob/living/simple_animal/hostile/unit_test_ai_tactical
	name = "AI tactical test hostile"
	icon_state = "mouse_gray"
	icon_living = "mouse_gray"
	icon_dead = "mouse_gray_dead"
	ai_holder_type = /datum/ai_holder/simple_animal/humanoid/hostile
	melee_damage_lower = 5
	melee_damage_upper = 5
	wander = FALSE

/datum/ai_holder/simple_animal/hostile/unit_test_callbacks
	var/acquired = FALSE
	var/lost = FALSE
	var/attacked = FALSE

/datum/ai_holder/simple_animal/hostile/unit_test_callbacks/on_target_acquired(atom/new_target, atom/old_target)
	acquired = new_target

/datum/ai_holder/simple_animal/hostile/unit_test_callbacks/on_target_lost(atom/old_target)
	lost = old_target

/datum/ai_holder/simple_animal/hostile/unit_test_callbacks/post_melee_attack(atom/the_target)
	attacked = the_target

/mob/living/simple_animal/hostile/unit_test_ai_callbacks
	name = "AI callback test hostile"
	icon_state = "mouse_gray"
	icon_living = "mouse_gray"
	icon_dead = "mouse_gray_dead"
	ai_holder_type = /datum/ai_holder/simple_animal/hostile/unit_test_callbacks
	melee_damage_lower = 1
	melee_damage_upper = 1
	wander = FALSE

/mob/living/simple_animal/hostile/giant_spider/bombardier/unit_test_ai
	var/shots_fired = 0

/mob/living/simple_animal/hostile/giant_spider/bombardier/unit_test_ai/Shoot(var/target, var/start, var/mob/user, var/bullet = 0)
	shots_fired++

/datum/unit_test/simple_mob_ai
	name = "SIMPLE MOBS: Polaris AI holder integration"
	groups = list("generic", "simple mob ai")

/datum/unit_test/simple_mob_ai/start_test()
	var/turf/hostile_turf = locate(2, 2, 1)
	var/turf/target_turf = get_step(hostile_turf, NORTH)
	if(!hostile_turf || !target_turf)
		return TEST_FAIL("Could not locate adjacent turfs for the AI integration test.")

	var/mob/living/simple_animal/hostile/unit_test_ai/hostile_mob = new(hostile_turf)
	var/mob/living/simple_animal/unit_test_ai_target/target_mob = new(target_turf)

	if(!istype(hostile_mob.ai_holder, /datum/ai_holder/simple_animal/hostile))
		qdel(hostile_mob)
		qdel(target_mob)
		return TEST_FAIL("Hostile simple mob did not receive a hostile AI holder.")
	if(!istype(target_mob.ai_holder, /datum/ai_holder/simple_animal/passive))
		qdel(hostile_mob)
		qdel(target_mob)
		return TEST_FAIL("Passive simple mob did not receive a passive AI holder.")
	if(hostile_mob.ai_holder.uses_pathfinding())
		qdel(hostile_mob)
		qdel(target_mob)
		return TEST_FAIL("An idle normal mob enabled combat-only pathfinding.")

	hostile_mob.ai_holder.find_target(list(target_mob))
	if(hostile_mob.ai_holder.target != target_mob)
		qdel(hostile_mob)
		qdel(target_mob)
		return TEST_FAIL("Hostile AI failed to acquire a valid adjacent target.")
	if(hostile_mob.ai_holder.uses_pathfinding())
		qdel(hostile_mob)
		qdel(target_mob)
		return TEST_FAIL("A normal mob enabled pathfinding without opting in.")
	hostile_mob.ai_holder.combat_use_pathfinding = TRUE
	if(!hostile_mob.ai_holder.uses_pathfinding())
		qdel(hostile_mob)
		qdel(target_mob)
		return TEST_FAIL("A mob that opted into combat pathfinding did not enable it in combat.")
	hostile_mob.ai_holder.combat_use_pathfinding = FALSE
	if(!hostile_mob.is_fast_processing)
		qdel(hostile_mob)
		qdel(target_mob)
		return TEST_FAIL("Hostile AI did not promote itself to fast processing after acquiring a target.")

	var/old_health = target_mob.health
	hostile_mob.ai_holder.engage_target()
	if(target_mob.health >= old_health)
		qdel(hostile_mob)
		qdel(target_mob)
		return TEST_FAIL("Hostile AI failed to execute its simple mob melee interface.")

	target_mob.ai_holder.admin_paused = TRUE
	target_mob.ai_holder.go_sleep()
	target_mob.ai_holder.react_to_attack(hostile_mob)
	if(target_mob.ai_holder.stance != AI_STANCE_SLEEP || target_mob.ai_holder.target)
		qdel(hostile_mob)
		qdel(target_mob)
		return TEST_FAIL("A staff-paused mob reacted to an attacker.")
	target_mob.ai_holder.admin_paused = FALSE
	if(!target_mob.ai_holder.go_wake() || !target_mob.thinking_enabled || !(target_mob in SSmob_ai.processing))
		qdel(hostile_mob)
		qdel(target_mob)
		return TEST_FAIL("A staff-paused mob could not resume its AI.")
	target_mob.ai_holder.react_to_attack(hostile_mob)
	if(target_mob.ai_holder.stance != AI_STANCE_FLEE || target_mob.ai_holder.target != hostile_mob)
		qdel(hostile_mob)
		qdel(target_mob)
		return TEST_FAIL("Passive AI did not acquire and flee from its attacker through the holder.")

	qdel(target_mob)
	var/obj/structure/table/test_table = new(target_turf)
	var/datum/ai_holder/hostile_ai = hostile_mob.ai_holder
	if(hostile_ai.can_attack(test_table, FALSE) || !hostile_ai.force_attack(test_table) || !hostile_ai.can_attack(test_table, FALSE))
		qdel(test_table)
		qdel(hostile_mob)
		return TEST_FAIL("A structure was not restricted to staff-issued attack orders.")
	var/old_table_health = test_table.health
	hostile_mob.hostile_last_attack = world.time - hostile_mob.get_hostile_attack_delay()
	hostile_ai.engage_target()
	var/damaged_table = QDELETED(test_table) || test_table.health < old_table_health
	qdel(test_table)
	var/respects_door_cover = TRUE
	for(var/door_type in list(/obj/structure/machinery/door/blast, /obj/structure/machinery/door/blast/shutters))
		var/obj/structure/table/covered_table = new(target_turf)
		var/obj/structure/machinery/door/blast/cover = new door_type(target_turf)
		cover.set_density(FALSE)
		var/accepted_open = hostile_ai.force_attack(covered_table)
		cover.set_density(TRUE)
		var/blocked_strike = hostile_mob.AIMeleeAttack(covered_table) == AI_ATTACK_FAILED
		var/rejected_closed = !hostile_ai.force_attack(covered_table) && !hostile_ai.can_attack(covered_table, FALSE)
		respects_door_cover = respects_door_cover && accepted_open && blocked_strike && rejected_closed
		qdel(cover)
		qdel(covered_table)
	var/turf/opaque_target = get_step(hostile_turf, EAST)
	var/turf_order_accepted = FALSE
	if(opaque_target)
		var/original_opacity = opaque_target.opacity
		opaque_target.opacity = TRUE
		turf_order_accepted = !is_in_sight(hostile_mob, opaque_target) && hostile_ai.force_attack(opaque_target) && hostile_ai.can_attack(opaque_target)
		opaque_target.opacity = original_opacity

	hostile_ai.use_pathfinding = TRUE
	hostile_ai.calculate_path(target_turf, 0)
	var/datum/pathfind/jps/first_request = hostile_ai.path_request
	hostile_ai.calculate_path(target_turf, 0)
	var/deduplicated = first_request && hostile_ai.path_request == first_request
	hostile_ai.calculate_path(opaque_target, 0)
	var/datum/pathfind/jps/replacement = hostile_ai.path_request
	var/canceled = first_request && QDELETED(first_request) && !(first_request in SSpathfinder.active_pathing) && replacement && replacement != first_request
	var/cancellation_skipped_backoff = !hostile_ai.path_retry_at
	replacement?.early_exit()
	hostile_ai.calculate_path(opaque_target, 0)
	var/retry_delayed = !hostile_ai.path_request && hostile_ai.path_retry_at > world.time

	hostile_ai.give_destination(target_turf, 0)
	hostile_ai.walk_to_destination()
	var/datum/move_loop/has_target/jps/ai_order/order_loop = hostile_ai.order_move_loop
	order_loop?.recalculate_path()
	var/datum/pathfind/jps/order_request = order_loop?.path_request
	hostile_ai.give_destination(opaque_target, 0)
	hostile_ai.walk_to_destination()
	order_loop?.move()
	var/coalesced = order_request && !QDELETED(order_request) && hostile_ai.order_move_loop == order_loop && order_loop.path_request == order_request && order_loop.target == opaque_target
	hostile_ai.give_up_movement()
	var/order_canceled = order_loop && QDELETED(order_loop) && order_request && QDELETED(order_request)
	qdel(hostile_mob)
	if(!damaged_table)
		return TEST_FAIL("The staff-ordered AI failed to damage a structure in melee range.")
	if(!respects_door_cover)
		return TEST_FAIL("Force attack must respect shutters and blast doors that cover its target.")
	if(!turf_order_accepted)
		return TEST_FAIL("The AI rejected a staff-issued attack order against an opaque turf.")
	if(!deduplicated || !canceled || !cancellation_skipped_backoff || !retry_delayed)
		return TEST_FAIL("AI path requests must deduplicate, cancel superseded searches, and defer retries after a failed search.")
	if(!coalesced || !order_canceled)
		return TEST_FAIL("An AI movement order must keep its active search on retargeting and cancel it when the order ends.")
	return TEST_PASS("Polaris AI holders acquire, attack, and flee through Aurora simple mob interfaces.")

/datum/unit_test/simple_mob_ai_obstacle_pathing
	name = "SIMPLE MOBS: Pathing respects barricade edges, shutters, and decorative stairs"
	groups = list("generic", "simple mob ai")

/datum/unit_test/simple_mob_ai_obstacle_pathing/start_test()
	var/turf/spawn_turf = locate(2, 2, 1)
	TEST_ASSERT(spawn_turf, "Could not locate a turf for obstacle pathing checks.")
	var/datum/can_pass_info/pass_info = new()
	var/obj/structure/barricade/metal/barricade = new(spawn_turf)
	barricade.set_dir(NORTH)
	var/barricade_blocks_edge = !barricade.CanAStarPass(NORTH, pass_info, spawn_turf) && !barricade.CanAStarExit(NORTH, pass_info, spawn_turf)
	var/barricade_allows_side = barricade.CanAStarPass(EAST, pass_info, spawn_turf) && barricade.CanAStarExit(EAST, pass_info, spawn_turf)
	qdel(barricade)

	var/obj/structure/machinery/door/firedoor/shutter = new(spawn_turf)
	var/open_shutter_passable = shutter.CanAStarPass(NORTH, pass_info, spawn_turf)
	shutter.set_density(TRUE)
	var/closed_shutter_blocks = !shutter.CanAStarPass(NORTH, pass_info, spawn_turf)
	qdel(shutter)

	var/obj/structure/platform_stairs/decorative_stairs = new(spawn_turf)
	var/decorative_stairs_passable = decorative_stairs.CanAStarPass(NORTH, pass_info, spawn_turf)
	qdel(decorative_stairs)
	qdel(pass_info)

	TEST_ASSERT(barricade_blocks_edge, "The barricade's protected edge must block paths in both directions.")
	TEST_ASSERT(barricade_allows_side, "An unrelated edge on a barricade tile must remain passable.")
	TEST_ASSERT(open_shutter_passable && closed_shutter_blocks, "A fire shutter must be passable only while open for an ordinary mover.")
	TEST_ASSERT(decorative_stairs_passable, "Decorative stairs must be passable.")
	return TEST_PASS("Obstacle passability matches the expected movement rules.")

/mob/living/simple_animal/hostile/syndicate/ranged/unit_test_reload
	npc_firearm_type = /obj/item/gun/projectile/automatic/mini_uzi

/datum/unit_test/npc_firearm_reload
	name = "SIMPLE MOBS: NPC reloads a configured firearm with compatible ammunition"
	groups = list("generic", "simple mob ai")

/datum/unit_test/npc_firearm_reload/start_test()
	var/turf/test_turf = locate(2, 2, 1)
	var/mob/living/simple_animal/hostile/syndicate/ranged/unit_test_reload/operative = new(test_turf)
	var/obj/item/gun/projectile/gun = operative.npc_firearm
	new /obj/item/ammo_magazine/a10mm(operative)
	var/obj/item/ammo_magazine/spare = gun?.find_reload_magazine(operative.contents)
	if(!gun?.get_ammo() || !istype(spare, /obj/item/ammo_magazine/c45uzi))
		qdel(operative)
		return TEST_FAIL("The configured gun did not spawn loaded with a compatible spare magazine.")

	var/obj/item/ammo_magazine/empty_magazine = gun.ammo_magazine
	QDEL_LIST(empty_magazine.stored_ammo)
	QDEL_NULL(gun.chambered)
	operative.finish_npc_reload()
	var/reloaded = gun.ammo_magazine == spare && !gun.find_reload_magazine(operative.contents) && gun.get_ammo()
	var/ejected = empty_magazine.loc == test_turf
	qdel(empty_magazine)
	QDEL_LIST(spare.stored_ammo)
	QDEL_NULL(gun.chambered)
	var/exhausted = !operative.AICheckRangedAttack(test_turf)
	var/seeks_supplies = operative.AINeedsWeaponSupplies()
	var/obj/item/ammo_casing/c45/loose_round = new(operative)
	var/recognizes_loose_round = operative.AICheckRangedAttack(test_turf) && !operative.AINeedsWeaponSupplies()
	operative.finish_npc_reload()
	var/repacked = gun.ammo_magazine == spare && (loose_round.loc == spare || gun.chambered == loose_round) && gun.get_ammo()
	QDEL_LIST(spare.stored_ammo)
	QDEL_NULL(gun.chambered)
	operative.npc_unlimited_ammo = TRUE
	var/has_reserve = operative.AICheckRangedAttack(test_turf) && !operative.AINeedsWeaponSupplies()
	operative.finish_npc_reload()
	var/resupplied = QDELETED(spare) && istype(gun.ammo_magazine, /obj/item/ammo_magazine/c45uzi) && gun.get_ammo() == gun.ammo_magazine.max_ammo
	qdel(operative)

	if(!reloaded || !ejected || !exhausted)
		return TEST_FAIL("Reloading must eject the empty magazine, consume the real spare, and leave no ranged attack after ammunition runs out.")
	if(!seeks_supplies || !recognizes_loose_round || !repacked)
		return TEST_FAIL("A finite-ammo NPC must be able to use a real loose round to refill its empty magazine.")
	if(!has_reserve || !resupplied)
		return TEST_FAIL("Unlimited reserves must restore a compatible finite magazine after the carried spares are exhausted.")
	return TEST_PASS("The operative reloads from both finite magazines and optional unlimited reserves.")

/mob/living/simple_animal/hostile/hivebot/playable/overseer/unit_test_hivebot_support
	playable = FALSE

/datum/unit_test/hivebot_support
	name = "SIMPLE MOBS: Hivebot support rallies and overcharges eligible allies"
	groups = list("generic", "simple mob ai")

/datum/unit_test/hivebot_support/start_test()
	var/turf/test_turf = locate(2, 2, 1)
	var/mob/living/simple_animal/hostile/hivebot/support/commander/commander = new(test_turf)
	var/mob/living/simple_animal/hostile/hivebot/playable/overseer/unit_test_hivebot_support/overseer = new(test_turf)
	var/mob/living/simple_animal/hostile/hivebot/support/logistics/logistics = new(test_turf)
	var/mob/living/simple_animal/hostile/hivebot/bomber/bomber = new(test_turf)
	var/mob/living/simple_animal/hostile/hivebot/range/ally = new(test_turf)
	var/mob/living/simple_animal/hostile/hivebot/enemy = new(test_turf)
	enemy.faction = "enemy"

	commander.process_support()
	var/rallied = ally.ai_holder.leader == commander && ally.get_linked_commander() == commander && !enemy.get_linked_commander()
	var/commander_delay = ally.get_hostile_attack_delay()
	MOB_STOP_THINKING(overseer)
	overseer.Life(2, 1)
	commander.process_support()
	var/overseer_priority = ally.ai_holder.leader == overseer && ally.get_linked_commander() == overseer && ally.get_hostile_attack_delay() < commander_delay && !enemy.get_linked_commander()
	var/bomber_ignored_by_commanders = !bomber.ai_holder.leader && !bomber.get_linked_commander()
	COOLDOWN_START(ally, logistics_overcharge, 6 SECONDS)
	var/strongest_only = ally.get_support_speed_multiplier() == overseer.command_speed_multiplier
	COOLDOWN_RESET(ally, logistics_overcharge)
	qdel(commander)
	qdel(overseer)
	var/signal_lost = !ally.get_linked_commander()

	logistics.process_support()
	var/overcharged = ally.get_support_speed_multiplier() == 1.4 && enemy.get_support_speed_multiplier() == 1
	COOLDOWN_RESET(ally, logistics_overcharge)
	logistics.process_support()
	var/expired_and_on_cooldown = ally.get_support_speed_multiplier() == 1
	qdel(ally)
	COOLDOWN_RESET(logistics, resupply_cooldown)
	logistics.process_support()
	var/bomber_ignored_by_logistics = COOLDOWN_FINISHED(bomber, logistics_overcharge)
	qdel(logistics)
	qdel(enemy)
	qdel(bomber)

	if(!rallied || !overseer_priority || !strongest_only || !signal_lost || !overcharged || !expired_and_on_cooldown)
		return TEST_FAIL("Hivebot support must affect allies only, apply the strongest boost, and respect overcharge expiration and cooldown.")
	if(!bomber_ignored_by_commanders || !bomber_ignored_by_logistics)
		return TEST_FAIL("Commanders, Overseers, and logistics units must ignore bombers.")
	return TEST_PASS("Hivebot commanders, overseers, and logistics units support nearby allies.")

/datum/unit_test/hivebot_beacon_reinforcements
	name = "SIMPLE MOBS: Hivebot beacon delays and orders support reinforcements"
	groups = list("generic", "simple mob ai")

/datum/unit_test/hivebot_beacon_reinforcements/start_test()
	var/turf/test_turf = locate(2, 2, 1)
	var/mob/living/simple_animal/hostile/hivebotbeacon/beacon = new(test_turf)
	beacon.activated = TRUE
	beacon.close_destinations = list(test_turf)
	beacon.warpbots()
	var/initial_delay = beacon.support_reinforcement_at > world.time && !(locate(/mob/living/simple_animal/hostile/hivebot/support) in beacon.linked_bots)

	beacon.support_reinforcement_at = world.time
	beacon.maximum_linked_and_alive_hivebots = length(beacon.linked_bots)
	beacon.warpbots()
	var/respected_cap = !(locate(/mob/living/simple_animal/hostile/hivebot/support) in beacon.linked_bots)

	beacon.maximum_linked_and_alive_hivebots += 3
	beacon.warpbots()
	var/logistics_first = (locate(/mob/living/simple_animal/hostile/hivebot/support/logistics) in beacon.linked_bots) && beacon.support_reinforcement_at == world.time + beacon.commander_reinforcement_delay
	beacon.warpbots()
	var/commander_delayed = !(locate(/mob/living/simple_animal/hostile/hivebot/support/commander) in beacon.linked_bots)
	beacon.support_reinforcement_at = world.time
	beacon.warpbots()
	var/commander_second = locate(/mob/living/simple_animal/hostile/hivebot/support/commander) in beacon.linked_bots

	for(var/mob/living/bot as anything in beacon.linked_bots.Copy())
		qdel(bot)
	qdel(beacon)

	if(!initial_delay || !respected_cap || !logistics_first || !commander_delayed || !commander_second)
		return TEST_FAIL("Beacon support must respect spawn caps and deploy Logistics before Commander with separate delays.")
	return TEST_PASS("Beacon reinforcements spawn in the delayed support order.")

/datum/unit_test/simple_mob_ai_tactics
	name = "SIMPLE MOBS: Polaris AI tactics and memory"
	groups = list("generic", "simple mob ai")

/datum/unit_test/simple_mob_ai_tactics/start_test()
	var/turf/hostile_turf = locate(2, 2, 1)
	var/turf/target_turf = get_step(hostile_turf, NORTH)
	if(!hostile_turf || !target_turf)
		return TEST_FAIL("Could not locate adjacent turfs for the AI tactics test.")

	var/mob/living/simple_animal/hostile/unit_test_ai_tactical/hostile_mob = new(hostile_turf)
	var/mob/living/simple_animal/unit_test_ai_target/target_mob = new(target_turf)
	hostile_mob.ai_holder.find_target(list(target_mob))
	if(hostile_mob.ai_holder.stance != AI_STANCE_ALERT)
		qdel(hostile_mob)
		qdel(target_mob)
		return TEST_FAIL("Threatening tactical AI did not enter its warning stance.")

	hostile_mob.ai_holder.threaten_target()
	if(!hostile_mob.ai_holder.threatening)
		qdel(hostile_mob)
		qdel(target_mob)
		return TEST_FAIL("Threatening tactical AI did not issue its initial warning.")

	hostile_mob.ai_holder.last_threaten_time = world.time - hostile_mob.ai_holder.threaten_delay
	hostile_mob.ai_holder.threaten_target()
	if(hostile_mob.ai_holder.stance != AI_STANCE_FIGHT)
		qdel(hostile_mob)
		qdel(target_mob)
		return TEST_FAIL("Threatening tactical AI did not escalate after its warning expired.")

	target_mob.invisibility = INVISIBILITY_MAXIMUM
	hostile_mob.ai_holder.lose_target()
	if(hostile_mob.ai_holder.stance != AI_STANCE_BLINDFIGHT || !hostile_mob.ai_holder.target_last_seen_turf)
		qdel(hostile_mob)
		qdel(target_mob)
		return TEST_FAIL("Tactical AI did not retain and pursue a target's last-seen position.")

	target_mob.confused = 2
	if(!target_mob.ai_holder.is_disabled())
		qdel(hostile_mob)
		qdel(target_mob)
		return TEST_FAIL("AI holder did not recognize confusion as a disabled state.")

	qdel(hostile_mob)
	qdel(target_mob)
	return TEST_PASS("Threat escalation, target memory, and disabled-state handling are active.")

/datum/unit_test/simple_mob_ai_cooperation
	name = "SIMPLE MOBS: Polaris AI cooperation"
	groups = list("generic", "simple mob ai")

/datum/unit_test/simple_mob_ai_cooperation/start_test()
	var/turf/caller_turf = locate(2, 2, 1)
	var/turf/helper_turf = get_step(caller_turf, EAST)
	var/turf/target_turf = get_step(caller_turf, NORTH)
	if(!caller_turf || !helper_turf || !target_turf)
		return TEST_FAIL("Could not locate turfs for the AI cooperation test.")

	var/mob/living/simple_animal/hostile/unit_test_ai/caller_mob = new(caller_turf)
	var/mob/living/simple_animal/hostile/unit_test_ai/helper = new(helper_turf)
	var/mob/living/simple_animal/unit_test_ai_target/target_mob = new(target_turf)
	caller_mob.ai_holder.give_target(target_mob, TRUE)
	helper.ai_holder.help_requested(caller_mob, target_mob)
	if(helper.ai_holder.target != target_mob)
		qdel(caller_mob)
		qdel(helper)
		qdel(target_mob)
		return TEST_FAIL("Cooperative AI did not accept a nearby ally's valid target.")

	qdel(caller_mob)
	qdel(helper)
	qdel(target_mob)
	return TEST_PASS("Cooperative holders share nearby threats.")

/datum/unit_test/simple_mob_ai_callbacks
	name = "SIMPLE MOBS: holder target and combat callbacks"
	groups = list("generic", "simple mob ai")

/datum/unit_test/simple_mob_ai_callbacks/start_test()
	var/turf/hostile_turf = locate(2, 2, 1)
	var/turf/target_turf = get_step(hostile_turf, NORTH)
	if(!hostile_turf || !target_turf)
		return TEST_FAIL("Could not locate adjacent turfs for the AI callback test.")

	var/mob/living/simple_animal/hostile/unit_test_ai_callbacks/hostile_mob = new(hostile_turf)
	var/mob/living/simple_animal/unit_test_ai_target/target_mob = new(target_turf)
	var/datum/ai_holder/simple_animal/hostile/unit_test_callbacks/callback_ai = hostile_mob.ai_holder
	callback_ai.give_target(target_mob, TRUE)
	if(callback_ai.acquired != target_mob)
		qdel(hostile_mob)
		qdel(target_mob)
		return TEST_FAIL("Holder acquisition callback did not receive the new target.")
	callback_ai.engage_target()
	if(callback_ai.attacked != target_mob)
		qdel(hostile_mob)
		qdel(target_mob)
		return TEST_FAIL("Holder post-melee callback did not receive the attacked target.")
	callback_ai.remove_target(FALSE)
	if(callback_ai.lost != target_mob)
		qdel(hostile_mob)
		qdel(target_mob)
		return TEST_FAIL("Holder loss callback did not receive the removed target.")

	qdel(hostile_mob)
	qdel(target_mob)
	return TEST_PASS("Target acquisition, loss, and post-attack extensions are holder-owned.")

/datum/unit_test/simple_mob_ai_profiles
	name = "SIMPLE MOBS: Polaris AI profile assignments"
	groups = list("generic", "simple mob ai")

/datum/unit_test/simple_mob_ai_profiles/start_test()
	var/turf/spawn_turf = locate(2, 2, 1)
	if(!spawn_turf)
		return TEST_FAIL("Could not locate a turf for the AI profile test.")

	var/mob/living/simple_animal/hostile/pirate/pirate = new(spawn_turf)
	var/mob/living/simple_animal/slime/slime = new(spawn_turf)
	var/mob/living/simple_animal/hostile/hivebot/range/hivebot = new(spawn_turf)
	var/mob/living/simple_animal/hostile/commanded/bear/commanded_bear = new(spawn_turf)
	if(!istype(pirate.ai_holder, /datum/ai_holder/simple_animal/humanoid/pirate/hostile))
		qdel(pirate)
		qdel(slime)
		qdel(hivebot)
		qdel(commanded_bear)
		return TEST_FAIL("Pirates did not receive the humanoid tactical profile.")
	if(!istype(slime.ai_holder, /datum/ai_holder/simple_animal/slime))
		qdel(pirate)
		qdel(slime)
		qdel(hivebot)
		qdel(commanded_bear)
		return TEST_FAIL("Pet slimes did not receive the compatible slime profile.")
	if(!istype(hivebot.ai_holder, /datum/ai_holder/simple_animal/hivebot/ranged))
		qdel(pirate)
		qdel(slime)
		qdel(hivebot)
		qdel(commanded_bear)
		return TEST_FAIL("Ranged hivebots did not receive their ranged cooperative profile.")
	commanded_bear.change_stance(COMMANDED_MISC)
	if(commanded_bear.stance != COMMANDED_MISC || commanded_bear.ai_holder.stance != AI_STANCE_SPECIAL)
		qdel(pirate)
		qdel(slime)
		qdel(hivebot)
		qdel(commanded_bear)
		return TEST_FAIL("Commanded mob special stances were not preserved by the AI holder.")

	qdel(pirate)
	qdel(slime)
	qdel(hivebot)
	qdel(commanded_bear)
	return TEST_PASS("Specialized Aurora simple mobs receive their intended Polaris profiles.")

/datum/unit_test/simple_mob_ai_special_profiles
	name = "SIMPLE MOBS: migrated special AI profile coverage"
	groups = list("generic", "simple mob ai")

/datum/unit_test/simple_mob_ai_special_profiles/start_test()
	var/turf/spawn_turf = locate(2, 2, 1)
	if(!spawn_turf)
		return TEST_FAIL("Could not locate a turf for the special AI profile coverage test.")

	var/list/profile_pairs = list(
		list(/mob/living/simple_animal/bee, /datum/ai_holder/simple_animal/passive/bee),
		list(/mob/living/simple_animal/cosmozoan, /datum/ai_holder/simple_animal/passive/cosmozoan),
		list(/mob/living/simple_animal/parrot, /datum/ai_holder/simple_animal/passive/parrot),
		list(/mob/living/simple_animal/hostile/bear, /datum/ai_holder/simple_animal/bear),
		list(/mob/living/simple_animal/hostile/bear/spatial, /datum/ai_holder/simple_animal/bear/spatial),
		list(/mob/living/simple_animal/hostile/giant_spider/nurse, /datum/ai_holder/simple_animal/giant_spider/nurse),
		list(/mob/living/simple_animal/hostile/retaliate/goat, /datum/ai_holder/simple_animal/retaliate/goat),
		list(/mob/living/simple_animal/chicken, /datum/ai_holder/simple_animal/passive/chicken),
		list(/mob/living/simple_animal/hostile/hivebot/guardian, /datum/ai_holder/simple_animal/hivebot/guardian),
		list(/mob/living/simple_animal/hostile/hivebot/bomber, /datum/ai_holder/simple_animal/hivebot/bomber),
		list(/mob/living/simple_animal/hostile/hivebotbeacon, /datum/ai_holder/simple_animal/hivebot/beacon),
		list(/mob/living/simple_animal/hostile/retaliate/hivebotharvester, /datum/ai_holder/simple_animal/retaliate/hivebot_harvester),
		list(/mob/living/simple_animal/hostile/retaliate/minedrone, /datum/ai_holder/simple_animal/retaliate/minedrone),
		list(/mob/living/simple_animal/hostile/greatworm, /datum/ai_holder/simple_animal/hostile/greatworm)
	)
	for(var/list/profile_pair as anything in profile_pairs)
		var/mob_path = profile_pair[1]
		var/holder_path = profile_pair[2]
		var/mob/living/simple_animal/test_mob = new mob_path(spawn_turf)
		if(!istype(test_mob.ai_holder, holder_path))
			var/failure = "[mob_path] received [test_mob.ai_holder?.type] instead of [holder_path]."
			qdel(test_mob)
			return TEST_FAIL(failure)
		qdel(test_mob)

	return TEST_PASS("Former think, Life, and target-hook special behaviors receive dedicated AI holders.")

/datum/unit_test/simple_mob_ai_specialized_hostility
	name = "SIMPLE MOBS: specialized Polaris profiles retain hostility"
	groups = list("generic", "simple mob ai")

/datum/unit_test/simple_mob_ai_specialized_hostility/start_test()
	var/turf/hostile_turf = locate(2, 2, 1)
	var/turf/target_turf = get_step(hostile_turf, NORTH)
	if(!hostile_turf || !target_turf)
		return TEST_FAIL("Could not locate adjacent turfs for the specialized hostility test.")

	var/mob/living/simple_animal/unit_test_ai_target/target_mob = new(target_turf)
	var/list/specialists = list(
		new /mob/living/simple_animal/hostile/giant_spider/hunter(hostile_turf),
		new /mob/living/simple_animal/hostile/giant_spider/bombardier/unit_test_ai(hostile_turf),
		new /mob/living/simple_animal/hostile/icarus_drone(hostile_turf)
	)

	for(var/mob/living/simple_animal/hostile/specialist as anything in specialists)
		if(!specialist.ai_holder?.hostile)
			QDEL_LIST(specialists)
			qdel(target_mob)
			return TEST_FAIL("[specialist] received a tactical holder that was not hostile.")
		if(istype(specialist, /mob/living/simple_animal/hostile/icarus_drone))
			continue // Station drones deliberately reject neutral animals as targets.
		specialist.ai_holder.find_target(list(target_mob))
		if(specialist.ai_holder.target != target_mob)
			QDEL_LIST(specialists)
			qdel(target_mob)
			return TEST_FAIL("[specialist] failed to acquire a valid adjacent target.")
		if(istype(specialist, /mob/living/simple_animal/hostile/giant_spider/bombardier/unit_test_ai))
			var/mob/living/simple_animal/hostile/giant_spider/bombardier/unit_test_ai/bombardier = specialist
			if(bombardier.ai_holder.ranged_attack(target_mob) != AI_ATTACK_SUCCESS || bombardier.shots_fired != 1)
				QDEL_LIST(specialists)
				qdel(target_mob)
				return TEST_FAIL("Greimorian bombardier failed to dispatch its custom acid-spray ranged attack.")

	QDEL_LIST(specialists)
	qdel(target_mob)
	return TEST_PASS("Evasive, kiting, and threatening tactical profiles remain hostile, and Greimorians acquire targets.")

/datum/unit_test/xenobio_slime_ai
	name = "SIMPLE MOBS: xenobiology slime Polaris AI adapter"
	groups = list("generic", "simple mob ai")

/datum/unit_test/xenobio_slime_ai/start_test()
	var/turf/slime_turf = locate(2, 2, 1)
	var/turf/target_turf = get_step(slime_turf, NORTH)
	if(!slime_turf || !target_turf)
		return TEST_FAIL("Could not locate adjacent turfs for the xenobiology slime AI test.")

	var/mob/living/carbon/slime/slime = new(slime_turf)
	var/mob/living/simple_animal/unit_test_ai_target/food = new(target_turf)
	if(!istype(slime.ai_holder, /datum/ai_holder/simple_animal/xenobio_slime))
		qdel(slime)
		qdel(food)
		return TEST_FAIL("Xenobiology slime did not receive its Polaris AI holder.")

	slime.nutrition = 100
	slime.ai_holder.find_target(list(food))
	if(slime.ai_holder.target != food)
		qdel(slime)
		qdel(food)
		return TEST_FAIL("Hungry xenobiology slime failed to acquire an edible target.")

	food.lying = TRUE
	var/old_health = food.health
	slime.ai_holder.engage_target()
	if(slime.victim != food || food.health >= old_health || !slime.feeding_timer)
		qdel(slime)
		qdel(food)
		return TEST_FAIL("Xenobiology slime failed to begin timer-driven feeding through its AI combat interface.")

	var/datum/ai_holder/simple_animal/xenobio_slime/parent_ai = slime.ai_holder
	parent_ai.clear_target()
	if(!slime.is_justified_to_discipline())
		qdel(slime)
		qdel(food)
		return TEST_FAIL("Feeding on non-monkey prey must justify discipline even without an AI target.")
	slime.friends[food] = 3
	parent_ai.handle_stop_order(food)
	if(slime.victim || slime.feeding_timer || slime.anchored || !slime.canmove)
		qdel(slime)
		qdel(food)
		return TEST_FAIL("Stopping xenobiology slime feeding did not restore its movement state.")

	slime.amount_grown = 5
	if(!slime.AISlimeEvolve() || !slime.is_adult)
		qdel(slime)
		qdel(food)
		return TEST_FAIL("Xenobiology slime growth interface failed to evolve a ready baby.")

	var/mob/living/carbon/slime/light_pink_slime = new(slime_turf, "light pink")
	if(!istype(light_pink_slime.ai_holder, /datum/ai_holder/simple_animal/xenobio_slime/light_pink) || light_pink_slime.discipline != 10)
		qdel(slime)
		qdel(food)
		qdel(light_pink_slime)
		return TEST_FAIL("Light pink slime did not receive its obedient colour-specific AI profile.")

	if(!slime.AISlimeCanCommand(food))
		qdel(slime)
		qdel(food)
		qdel(light_pink_slime)
		return TEST_FAIL("Xenobiology slime friendship was not exposed to the holder command interface.")

	var/datum/ai_holder/simple_animal/xenobio_slime/slime_ai = light_pink_slime.ai_holder
	light_pink_slime.set_content(TRUE)
	light_pink_slime.nutrition = light_pink_slime.get_max_nutrition()
	for(var/monkey_species in list(SPECIES_MONKEY, SPECIES_MONKEY_SKRELL))
		var/mob/living/carbon/human/monkey_prey = new(target_turf, monkey_species)
		var/is_listed = (monkey_prey in slime_ai.list_targets())
		var/can_target = slime_ai.can_attack(monkey_prey, FALSE)
		var/can_feed = light_pink_slime.AISlimeCanConsume(monkey_prey)
		var/selected = slime_ai.pick_target(list(monkey_prey)) == monkey_prey
		slime_ai.give_target(monkey_prey, TRUE)
		var/justifies_discipline = slime_ai.is_justified_to_discipline()
		slime_ai.clear_target()
		qdel(monkey_prey)
		if(!is_listed || !can_target || !can_feed || !selected || justifies_discipline)
			qdel(slime)
			qdel(food)
			qdel(light_pink_slime)
			return TEST_FAIL("A content, disciplined slime must accept [monkey_species] prey without justifying discipline.")

	parent_ai.discipline = 5
	parent_ai.obedience = 4
	parent_ai.resentment = 0
	parent_ai.rabid = TRUE
	light_pink_slime.inherit_information(slime)
	var/inherited = slime_ai.discipline == 4 && slime_ai.obedience == 3 && slime_ai.resentment == 0 && slime_ai.rabid && light_pink_slime.discipline == 4 && light_pink_slime.rabid
	qdel(slime)
	qdel(food)
	qdel(light_pink_slime)
	if(!inherited)
		return TEST_FAIL("Slime offspring must inherit rabidity and each learned value minus one, floored at zero.")
	return TEST_PASS("Xenobiology slimes target, obey stop orders, and inherit learned behavior through Polaris AI.")
