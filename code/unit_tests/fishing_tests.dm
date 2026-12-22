/datum/unit_test/fishing
	name = "OBJECTS: Fishing tackle, casting and catch preparation"
	groups = list("generic", "fishing")

/datum/unit_test/fishing/start_test()
	var/turf/shore = locate(3, 3, 1)
	var/shore_type = shore.type
	shore = shore.ChangeTurf(/turf/unsimulated/floor)
	var/turf/water = get_step(shore, EAST)
	var/original_type = water.type
	var/mob/living/carbon/human/user = new(shore)
	user.resting = FALSE
	user.sleeping = 0
	user.set_stat(CONSCIOUS)
	var/obj/item/fishing_rod/rod = new(shore)
	TEST_ASSERT(user.put_in_inactive_hand(rod), "Couldn't hold the rod.")
	var/obj/item/fishing_rod/improvised/wooden = new(shore)
	TEST_ASSERT(user.put_in_active_hand(wooden), "Couldn't hold the wooden rod.")
	TEST_ASSERT(/obj/item/fishing_rod/verb/remove_bait in rod.verbs, "The fishing rod is missing the Remove Bait verb.")
	TEST_ASSERT(/obj/item/fishing_rod/verb/remove_bait in wooden.verbs, "The wooden rod is missing the Remove Bait verb.")
	user.set_dir(SOUTH)
	for(var/hand in list(BP_L_HAND, BP_R_HAND))
		var/image/held_rod = user.held_item_overlays[hand]
		TEST_ASSERT(held_rod && held_rod.icon == rod.icon && held_rod.icon_state == rod.icon_state, "Missing fishing rod in [hand].")
		TEST_ASSERT(hand == BP_L_HAND ? held_rod.pixel_x > 0 : held_rod.pixel_x < 0, "Rod drawn on the wrong side for [hand].")
	user.set_dir(WEST)
	var/image/turned_rod = user.held_item_overlays[BP_L_HAND]
	TEST_ASSERT(turned_rod.pixel_x < 0, "The rod didn't turn with the angler.")
	user.drop_item()
	TEST_ASSERT(!user.held_item_overlays[user.get_active_held_item_slot()], "Dropping the wooden rod left a hand overlay.")
	qdel(wooden)
	var/obj/item/fishing_tackle/hook/original_hook = rod.hook
	var/obj/item/fishing_tackle/hook/minnow/lure = new(shore)
	TEST_ASSERT(user.put_in_active_hand(lure), "Couldn't hold the lure.")
	TEST_ASSERT(!rod.use_check(user), "The angler couldn't use a held rod ([rod.use_check(user)]).")
	TEST_ASSERT(original_hook && rod.line, "The stock rod was missing tackle.")
	TEST_ASSERT(findtext(jointext(rod.mechanics_hints(user, 0, TRUE), " "), "sink"), "The standard hook should explain how to let the bar sink.")
	TEST_ASSERT(user.get_active_hand() == lure && user.canUnEquip(lure), "The lure couldn't be taken out of the active hand.")
	lure.resolve_attackby(rod, user)
	TEST_ASSERT_EQUAL(length(rod.atom_overlay_cache), 0, "The rigged rod already has a line and hook in its sprite.")
	TEST_ASSERT(rod.hook == lure, "The lure wasn't installed. Hook [rod.hook], lure located in [lure.loc].")
	var/lure_hints = jointext(rod.mechanics_hints(user, 0, TRUE), " ")
	TEST_ASSERT(findtext(lure_hints, "right mouse button") && findtext(lure_hints, "hover") && !findtext(lure_hints, "sink"), "The rod should explain the minnow lure's controls after swapping hooks.")
	TEST_ASSERT(user.get_active_hand() == original_hook, "The old hook ended up in [original_hook.loc] and the angler held [user.get_active_hand()].")
	user.drop_item()
	qdel(original_hook)
	var/obj/item/reagent_containers/food/snacks/fish/roe/roe = new(shore)
	TEST_ASSERT(user.put_in_active_hand(roe), "Couldn't hold the roe.")
	roe.resolve_attackby(rod, user)
	TEST_ASSERT(!rod.bait && user.get_active_hand() == roe, "The rod accepted an incompatible fish product.")
	user.drop_item()
	qdel(roe)
	var/obj/item/reagent_containers/food/snacks/cheesewedge/filled/cheese = new(shore)
	TEST_ASSERT(user.put_in_active_hand(cheese), "Couldn't hold the bait.")
	cheese.resolve_attackby(rod, user)
	TEST_ASSERT(rod.bait == cheese && cheese.loc == rod, "The rod rejected a filled cheese wedge.")
	user.swap_hand()
	water = water.ChangeTurf(/turf/simulated/floor/beach/water/pool)
	rod.afterattack(water, user, TRUE)
	TEST_ASSERT(!rod.challenge, "Swimming pools should not yield fish.")
	water = water.ChangeTurf(/turf/simulated/floor/exoplanet/water/shallow/sewage)
	TEST_ASSERT(!water.fishing_ground(), "Sewage should not yield fish.")
	water = water.ChangeTurf(/turf/simulated/floor/exoplanet/water/shallow/moghes)
	TEST_ASSERT(user.get_active_hand() == rod && rod.can_cast(user, water), "Angler unable to cast after switching hands.")
	TEST_ASSERT(!rod.can_cast(user, locate(shore.x + rod.cast_range + 1, shore.y, shore.z)), "The rod cast beyond its range.")
	user.next_move = 0
	user.next_click = 0
	user.ClickOn(water, "left=1")
	TEST_ASSERT(rod.challenge && rod.challenge.valid_cast(), "Couldn't cast into adjacent Moghes water.")
	var/datum/fishing_ground/ground = water.fishing_ground()
	TEST_ASSERT(/obj/item/caught_fish/orszi in ground.species, "Missing local fish.")
	var/obj/effect/fishing_float/bobber = rod.challenge.bobber
	var/obj/effect/mark/cast_line = rod.challenge.line
	var/image/casting_rod = user.held_item_overlays[user.get_bp_holding(rod)]
	TEST_ASSERT(casting_rod.icon == initial(rod.icon) && casting_rod.icon_state == "rod_bare", "The cast should use the same rod without its hanging hook.")
	TEST_ASSERT(icon_exists(casting_rod.icon, casting_rod.icon_state), "The cast rod sprite is missing.")
	TEST_ASSERT(cast_line.loc == water && length(cast_line.atom_overlay_cache) >= 4, "The fishing line didn't reach the float.")
	TEST_ASSERT_EQUAL(abs(cast_line.pixel_x + world.icon_size - casting_rod.pixel_x), 15, "The line missed the side of the rod tip.")
	TEST_ASSERT_EQUAL(cast_line.pixel_y, casting_rod.pixel_y + 13, "The line missed the rod tip.")
	var/old_x = cast_line.pixel_x
	user.set_dir(user.dir == WEST ? EAST : WEST)
	TEST_ASSERT(cast_line.pixel_x != old_x, "The line stayed behind when the angler turned.")
	var/mutable_appearance/first_piece = cast_line.atom_overlay_cache[1]
	TEST_ASSERT(first_piece.icon_state == "line_overlay", "The cast didn't use the rod's fishing line.")
	var/mutable_appearance/last_piece = cast_line.atom_overlay_cache[length(cast_line.atom_overlay_cache)]
	// The two ends of a hanging line must point in different directions.
	var/matrix/start_pose = first_piece.transform
	var/matrix/end_pose = last_piece.transform
	TEST_ASSERT(abs(start_pose.b * end_pose.e - start_pose.e * end_pose.b) > 0.001, "The fishing line was straight.")
	user.drop_item()
	TEST_ASSERT(!rod.challenge && QDELETED(bobber) && QDELETED(cast_line) && rod.bait == cheese, "Dropping the rod left a cast active or spent bait.")
	TEST_ASSERT(rod.icon == initial(rod.icon) && rod.icon_state == initial(rod.icon_state), "Dropping the rod didn't restore its hanging hook.")
	TEST_ASSERT(user.put_in_active_hand(rod), "Couldn't recover the rod.")
	rod.afterattack(water, user, TRUE)
	TEST_ASSERT(rod.challenge, "Couldn't cast again after cancelling.")
	cheese.forceMove(shore)
	TEST_ASSERT(!rod.bait && !rod.challenge, "The rod retained a cast or a reference to removed bait.")
	var/image/idle_rod = user.held_item_overlays[user.get_bp_holding(rod)]
	TEST_ASSERT(idle_rod.icon == initial(rod.icon) && idle_rod.icon_state == initial(rod.icon_state), "Cancelling the cast didn't restore the held rod.")
	user.swap_hand()
	var/obj/item/fishing_cage/cage = new(water)
	cage.anchored = TRUE
	TEST_ASSERT(user.put_in_active_hand(cheese), "Couldn't retrieve the bait.")
	cheese.resolve_attackby(cage, user)
	TEST_ASSERT(cage.bait == cheese && cage.catch_timer, "Couldn't bait a deployed cage.")
	cheese.forceMove(shore)
	TEST_ASSERT(!cage.catch_timer && !cage.bait, "Removing bait left a cage running.")
	TEST_ASSERT(user.put_in_active_hand(cheese), "Couldn't retrieve the cage bait.")
	cheese.resolve_attackby(cage, user)
	TEST_ASSERT(cage.catch_timer, "Couldn't bait the cage a second time.")
	deltimer(cage.catch_timer)
	cage.catch_shellfish()
	TEST_ASSERT(cage.caught && !cage.bait && QDELETED(cheese), "A cage didn't trade its bait for a single catch.")
	qdel(cage)
	user.swap_hand()
	rod.afterattack(water, user, TRUE)
	TEST_ASSERT(rod.challenge, "Couldn't cast without bait.")
	// Supply a deterministic bite and a clientless TGUI panel for the last reel tick.
	var/datum/fishing_challenge/cast = rod.challenge
	cast.species = /obj/item/caught_fish/orszi
	cast.fight = new(rod, cast.species, ground.difficulty, 2 SECONDS)
	var/datum/asset/spritesheet/fishing_hud/sheet = get_asset_datum(/datum/asset/spritesheet/fishing_hud)
	TEST_ASSERT("fish" in sheet.sprites, "The fishing gauge is missing its fish marker.")
	var/list/catch_states = list()
	for(var/catch_type in typesof(/obj/item/caught_fish))
		var/obj/item/caught_fish/sample = new catch_type(shore)
		TEST_ASSERT(icon_exists(sample.icon, sample.icon_state), "Missing landed sprite for [catch_type].")
		TEST_ASSERT(!(sample.icon_state in catch_states), "Multiple fish share the [sample.icon_state] catch sprite.")
		catch_states += sample.icon_state
		for(var/slot in list(BP_L_HAND, BP_R_HAND))
			var/image/held = sample.get_mob_overlay(user, sample.item_icons[slot], sample.item_state || sample.icon_state, slot)
			TEST_ASSERT(held.icon == sample.icon && held.icon_state == sample.icon_state, "Missing held [catch_type] sprite for [slot].")
		qdel(sample)
	cast.panel = new(user, cast, "Fishing")
	cast.panel.status = UI_INTERACTIVE
	cast.ui_act("reel", list("direction" = 17), cast.panel)
	TEST_ASSERT_EQUAL(cast.fight.input_direction, 0, "The reel accepted an invalid speed.")
	cast.ui_act("reel", list("direction" = -1), cast.panel)
	TEST_ASSERT_EQUAL(cast.fight.input_direction, -1, "The fitted minnow lure couldn't move down.")
	cast.fight.completion = 99.99
	cast.fight.bait_position = 0
	cast.fight.fish.position = 0
	cast.fight_started = world.time - 0.1 SECONDS
	cast.update_fight()
	var/obj/item/caught_fish/orszi/landed = locate() in user
	TEST_ASSERT(landed && !rod.challenge && QDELETED(cast), "A successful fight didn't produce one catch and clear the cast.")
	user.unEquip(landed, target = water)
	landed.throw_impact(water)
	TEST_ASSERT(QDELETED(landed), "A released fish stayed in its native water as an item.")
	rod.attack_self(user)
	TEST_ASSERT(rod.auto_reel, "Using an idle rod didn't enable automatic reeling.")
	rod.afterattack(water, user, TRUE)
	TEST_ASSERT(rod.challenge, "Couldn't recast after a successful fight.")
	water.ChangeTurf(original_type)
	TEST_ASSERT(!rod.challenge, "Removing the water left a cast active.")
	lure.forceMove(shore)
	TEST_ASSERT(!rod.hook && rod.icon_state == "rod_bare", "Removing the hook left it visible on the rod.")
	qdel(lure)
	user.drop_item()
	qdel(rod)

	var/obj/structure/table/standard/table = new(shore)
	var/obj/item/material/knife/knife = new(shore)
	var/obj/item/caught_fish/orszi/fish = new(shore)
	var/expected = fish.fillets
	TEST_ASSERT(user.put_in_active_hand(knife), "Couldn't hold the knife.")
	knife.resolve_attackby(fish, user)
	TEST_ASSERT(QDELETED(fish), "Filleting didn't consume the catch.")
	var/count = 0
	for(var/obj/item/reagent_containers/food/snacks/fish/fishfillet/fillet in shore)
		if(fillet.fish_type == /obj/item/caught_fish/orszi::name)
			count++
			qdel(fillet)
	TEST_ASSERT_EQUAL(count, expected, "Incorrect fillet yield.")
	user.drop_item()
	qdel(knife)
	qdel(table)
	qdel(user)
	shore.ChangeTurf(shore_type)
	TEST_PASS("Tackle, water selection, cleanup and filleting work.")
	return TRUE

/datum/unit_test/fishing_fight
	name = "OBJECTS: Fishing fight and stock limits"
	groups = list("generic", "fishing")

/datum/unit_test/fishing_fight/start_test()
	var/turf/shore = locate(3, 3, 1)
	var/obj/item/fishing_rod/improvised/rod = new(shore)
	var/datum/fishing_ground/deep/ground = new
	var/datum/fishing_fight/fight = new(rod, /obj/item/caught_fish/angler, ground.difficulty, 2 SECONDS)
	fight.fish.short_chance = 0
	fight.fish.long_chance = 0
	fight.fish.position = 0
	fight.bait_position = 0
	fight.advance_to(0.13 SECONDS)
	TEST_ASSERT_EQUAL(fight.steps, 2, "The fight advanced past the last full simulation step.")
	fight.advance_to(0.5 SECONDS)
	TEST_ASSERT_EQUAL(fight.steps, 10, "A delayed update shortened the time available to reel.")
	fight.advance_to(0.5 SECONDS)
	TEST_ASSERT_EQUAL(fight.steps, 10, "The same elapsed time was counted twice.")
	fight.advance_to(20 SECONDS)
	TEST_ASSERT_EQUAL(fight.completion, 100, "Holding the fish in the bar should win.")
	TEST_ASSERT(fight.size_multiplier() > 1, "A clean fight didn't improve the catch.")
	fight.fish.position = 900
	for(var/i in 1 to 800)
		fight.advance()
	TEST_ASSERT_EQUAL(fight.completion, 0, "Losing the fish should drain progress.")
	TEST_ASSERT(fight.size_multiplier() < 1, "A poor fight didn't reduce quality.")
	qdel(fight)
	var/mob/living/carbon/human/user = new(shore)
	ground.capacity = 1
	TEST_ASSERT(ground.land(user, /obj/item/caught_fish/angler), "Couldn't land a prized catch.")
	TEST_ASSERT(!ground.land(user, /obj/item/caught_fish/angler), "Two casts took the same last fish.")
	ground.release(/obj/item/caught_fish/angler)
	TEST_ASSERT_EQUAL(ground.remaining(), 1, "Releasing a fish didn't restore stock.")
	ground.restock_times += world.time - 1
	TEST_ASSERT_EQUAL(ground.remaining(), 1, "Expired stock didn't replenish.")
	qdel(user.get_active_hand())
	qdel(user)
	qdel(ground)
	qdel(rod)
	TEST_PASS("Fishing scores and shared stock behave as expected.")
	return TRUE
