ABSTRACT_TYPE(/obj/item/organ/internal/augment/phoronic)
/obj/item/organ/internal/augment/phoronic
	icon = 'icons/obj/organs/phoronic_augments.dmi'
	default_action_type = /datum/action/item_action/organ/phoronic
	activable = TRUE
	independent_cooldown = TRUE
	species_restricted = list(
		SPECIES_HUMAN_OFFWORLD,
		SPECIES_HUMAN,
		SPECIES_IPC_BISHOP,
		SPECIES_IPC_G1,
		SPECIES_IPC_G2,
		SPECIES_IPC_SHELL,
		SPECIES_IPC_XION,
		SPECIES_IPC_ZENGHU,
		SPECIES_IPC,
		SPECIES_SKRELL_AXIORI,
		SPECIES_SKRELL,
		SPECIES_TAJARA_MSAI,
		SPECIES_TAJARA_ZHAN,
		SPECIES_TAJARA,
		SPECIES_UNATHI,
		SPECIES_UNATHI_URAWANI,
		SPECIES_UNATHI_ZIRALIXI,
		SPECIES_DIONA,
		SPECIES_DIONA_COEUS,
		SPECIES_VAURCA_WORKER,
		SPECIES_VAURCA_WARRIOR,
		SPECIES_VAURCA_ATTENDANT,
		SPECIES_VAURCA_BULWARK,
		SPECIES_VAURCA_BREEDER,
	)

/obj/item/organ/internal/augment/phoronic/induction
	name = "SMES Induction Link"
	desc = "A NanoTrasen palm implant that uses phoronic superconducting coils to charge a held device."
	icon_state = "phoronic_augment_1"
	action_button_name = "Charge Held Device"
	action_button_icon = "induction_ability"
	organ_tag = "phoronic_induction"
	parent_organ = BP_R_HAND
	cooldown = 10 MINUTES
	/// One third of the standard LR-6 laser rifle's capacity (20 shots at 200 charge each).
	var/charge_per_use = 1333

/obj/item/organ/internal/augment/phoronic/induction/military
	name = "Militarized SMES Induction Link"
	desc = "NanoTrasen's military palm charger uses fast-recovering phoronic superconducting coils."
	cooldown = 5 MINUTES

/obj/item/organ/internal/augment/phoronic/induction/attack_self(mob/user)
	var/obj/item/device = user.get_active_hand()
	var/obj/item/cell/cell = device?.get_cell()
	if(!istype(cell) || QDELETED(cell))
		to_chat(user, SPAN_WARNING("Hold a device with a rechargeable power cell in your active hand."))
		return FALSE
	if(cell.fully_charged())
		to_chat(user, SPAN_NOTICE("\The [device]'s power cell is already full."))
		return FALSE
	if(!..())
		return FALSE

	if(cell.give(charge_per_use))
		if(istype(device, /obj/item/gun))
			var/obj/item/gun/gun = device
			gun.update_maptext()
		device.update_icon()
		to_chat(user, SPAN_NOTICE("Your induction link charges \the [device] to [round(cell.percent())]%."))
	return TRUE

/obj/item/organ/internal/augment/phoronic/magattract
	name = "Superconductive MagAttract Cybernetic"
	desc = "NanoTrasen's phoronic palm magnets can draw a loose, hand-sized item toward the wearer."
	icon_state = "phoronic_augment_1"
	action_button_name = "Target MagAttract"
	action_button_icon = "magattract_ability"
	organ_tag = "phoronic_magattract"
	parent_organ = BP_L_HAND
	var/pull_range = 4
	var/area_pull = FALSE
	var/targeting = FALSE
	var/channeling = FALSE

/obj/item/organ/internal/augment/phoronic/magattract/military
	name = "Militarized Superconductive MagAttract Cybernetic"
	desc = "NanoTrasen's military phoronic magnets run along the arms and draw nearby people and loose items toward the wearer."
	pull_range = 6
	area_pull = TRUE

/obj/item/organ/internal/augment/phoronic/magattract/attack_self(mob/user)
	if(targeting && user == owner)
		clear_targeting()
		to_chat(user, SPAN_NOTICE("You lower your MagAttract."))
		return TRUE
	if(channeling || !can_activate(user))
		return FALSE
	targeting = TRUE
	RegisterSignal(user, COMSIG_MOB_CLICKON, PROC_REF(select_target))
	if(area_pull)
		to_chat(user, SPAN_NOTICE("Click yourself to pull nearby people and items. Click a loose item to try to catch it as well."))
	else
		to_chat(user, SPAN_NOTICE("Click a loose small or medium item within [pull_range] tiles to pull it toward you."))
	return TRUE

/obj/item/organ/internal/augment/phoronic/magattract/proc/clear_targeting()
	if(targeting && owner)
		UnregisterSignal(owner, COMSIG_MOB_CLICKON)
	targeting = FALSE

/obj/item/organ/internal/augment/phoronic/magattract/removed()
	clear_targeting()
	return ..()

/obj/item/organ/internal/augment/phoronic/magattract/proc/select_target(mob/living/carbon/human/user, atom/target, list/modifiers)
	SIGNAL_HANDLER
	if(!LAZYACCESS(modifiers, LEFT_CLICK) || LAZYACCESS(modifiers, CTRL_CLICK) || LAZYACCESS(modifiers, SHIFT_CLICK) || LAZYACCESS(modifiers, ALT_CLICK))
		return
	clear_targeting()
	INVOKE_ASYNC(src, PROC_REF(channel_pull), user, target)
	return COMSIG_MOB_CANCEL_CLICKON

/obj/item/organ/internal/augment/phoronic/magattract/proc/can_pull(atom/movable/target)
	return !QDELETED(target) && !target.anchored && !target.throwing && isturf(target.loc)

/obj/item/organ/internal/augment/phoronic/magattract/proc/valid_item(mob/user, obj/item/target)
	return istype(target) && can_pull(target) && (area_pull || target.w_class <= WEIGHT_CLASS_NORMAL) && (target in view(pull_range, user))

/obj/item/organ/internal/augment/phoronic/magattract/proc/channel_pull(mob/living/carbon/human/user, atom/target)
	if(channeling || !can_activate(user) || !isturf(user.loc))
		return
	var/obj/item/selected_item
	if(!(area_pull && target == user))
		selected_item = target
		if(!valid_item(user, selected_item))
			to_chat(user, SPAN_WARNING("Choose a loose, visible item within range."))
			return

	channeling = TRUE
	user.visible_message(SPAN_NOTICE("\The [user]'s MagAttract coils begin to hum."), SPAN_NOTICE("You begin charging your MagAttract coils."))
	var/completed = do_after(user, 3 SECONDS, target)
	channeling = FALSE
	if(!completed || !can_activate(user) || !isturf(user.loc))
		return
	if(selected_item && !valid_item(user, selected_item))
		to_chat(user, SPAN_WARNING("The selected item is no longer within reach of your MagAttract."))
		return

	start_recharge()
	var/turf/destination = user.loc
	if(selected_item)
		pull_toward(selected_item, destination)
		if(selected_item.loc == destination || selected_item.Adjacent(user))
			user.put_in_any_hand_if_possible(selected_item)

	if(area_pull)
		for(var/atom/movable/nearby in view(pull_range, user))
			if(nearby == user || nearby == selected_item || !can_pull(nearby))
				continue
			if(isitem(nearby))
				pull_toward(nearby, destination)
			else if(isliving(nearby))
				var/mob/living/subject = nearby
				if(!subject.buckled_to)
					pull_toward(subject, destination)

/obj/item/organ/internal/augment/phoronic/magattract/proc/pull_toward(atom/movable/target, turf/destination)
	for(var/i in 1 to pull_range)
		if(!can_pull(target) || get_dist(target, destination) <= 1 || !step(target, get_dir(target, destination)))
			break

/obj/item/organ/internal/augment/phoronic/neural_wiring
	name = "NT PhoronBoost Neural Wiring"
	desc = "NanoTrasen and Jeonshi Biotech superconducting neural wiring. Overclocking briefly sharpens an eligible combat skill and lets the wearer dash up to two tiles. Overclocking again within twenty minutes risks a seizure and brain damage."
	icon_state = "phoronic_augment_2"
	action_button_name = "Overclock Neural Wiring"
	action_button_icon = "neural_overclock_ability"
	organ_tag = "phoronboost_neural_wiring"
	parent_organ = BP_HEAD
	cooldown = 10 MINUTES
	var/side_effect_chance = 10
	var/side_effect_interval = 20 MINUTES
	var/risk_side_effects = FALSE
	var/boost_all_combat_skills = FALSE
	var/dash_range = 2
	var/overclock_timer
	var/datum/action/item_action/organ/phoronic/dash/dash_action
	/// Components raised for this activation, with a true value for temporary components.
	var/list/datum/component/skill/boosted_components

/obj/item/organ/internal/augment/phoronic/neural_wiring/military
	name = "Militarized NT PhoronBoost Neural Wiring"
	desc = "Military superconducting neural wiring by NanoTrasen and Jeonshi Biotech. Overclocking boosts combat skills and lets the wearer burst up to three tiles in a flash of color. Overclocking again within ten minutes risks a seizure and brain damage."
	cooldown = 5 MINUTES
	side_effect_chance = 5
	side_effect_interval = 10 MINUTES
	boost_all_combat_skills = TRUE
	dash_range = 3

/obj/item/organ/internal/augment/phoronic/neural_wiring/attack_self(mob/user)
	if(!can_activate(user))
		return FALSE

	var/list/eligible = list()
	for(var/singleton/skill/skill as anything in SSskills.all_skills)
		if(skill.type == /singleton/skill/tenacity || skill.type == /singleton/skill/leadership)
			continue
		if(skill.category == /singleton/skill_category/combat && skill.component_type)
			eligible[skill.name] = skill
	if(!boost_all_combat_skills)
		var/selection = tgui_input_list(user, "Choose one combat skill to boost for 60 seconds.", "PhoronBoost", eligible)
		if(!selection)
			return FALSE
		var/singleton/skill/selected_skill = eligible[selection]
		eligible = list()
		eligible[selection] = selected_skill
	if(!..())
		return FALSE

	apply_overclock(eligible)
	return TRUE

/obj/item/organ/internal/augment/phoronic/neural_wiring/proc/apply_overclock(list/eligible)
	var/last_overclock = owner.last_phoronboost_overclock
	risk_side_effects = !isnull(last_overclock) && world.time - last_overclock < side_effect_interval
	owner.last_phoronboost_overclock = world.time
	if(risk_side_effects)
		to_chat(owner, SPAN_WARNING("Your neural wiring has not fully recovered. This overclock risks a seizure and brain damage."))

	boosted_components = list()
	for(var/skill_name in eligible)
		var/singleton/skill/skill = eligible[skill_name]
		var/datum/component/skill/component = owner.GetComponent(skill.component_type)
		if(component)
			component.skill_level++
			boosted_components[component] = FALSE
		else
			var/base_level = LAZYACCESS(owner.skills, skill.type) || SKILL_LEVEL_UNFAMILIAR
			component = owner.AddComponent(skill.component_type, base_level + 1)
			if(component)
				boosted_components[component] = TRUE

	overclock_timer = addtimer(CALLBACK(src, PROC_REF(end_overclock)), 60 SECONDS, TIMER_STOPPABLE)
	dash_action = new(src)
	dash_action.Grant(owner)
	to_chat(owner, SPAN_NOTICE("Your neural wiring overclocks for 60 seconds. Select PhoronBoost Dash, then middle-click a clear tile within [dash_range] tiles."))

/obj/item/organ/internal/augment/phoronic/neural_wiring/proc/end_overclock()
	overclock_timer = null
	var/roll_for_side_effects = risk_side_effects
	stop_overclock()
	if(owner)
		to_chat(owner, SPAN_NOTICE("Your neural wiring returns to normal."))
		if(roll_for_side_effects && prob(side_effect_chance))
			owner.adjustBrainLoss(15)
			owner.seizure()

/obj/item/organ/internal/augment/phoronic/neural_wiring/proc/stop_overclock()
	risk_side_effects = FALSE
	if(overclock_timer)
		deltimer(overclock_timer)
		overclock_timer = null
	for(var/datum/component/skill/component as anything in boosted_components)
		if(QDELETED(component))
			continue
		if(boosted_components[component])
			qdel(component)
		else
			component.skill_level--
	boosted_components = null
	QDEL_NULL(dash_action)

/obj/item/organ/internal/augment/phoronic/neural_wiring/removed()
	stop_overclock()
	return ..()

/obj/item/organ/internal/augment/phoronic/neural_wiring/Destroy()
	stop_overclock()
	return ..()

/datum/action/item_action/organ/phoronic/dash
	name = "PhoronBoost Dash"
	button_icon_state = "neural_overclock_ability"

/datum/action/item_action/organ/phoronic/dash/Trigger()
	if(!Checks())
		return
	active = !active
	button_icon_color = active ? "#C3FF62" : null
	button?.update_icon()
	if(active)
		RegisterSignal(owner, COMSIG_MOB_CLICKON, PROC_REF(on_middle_click))
		var/obj/item/organ/internal/augment/phoronic/neural_wiring/wiring = target
		to_chat(owner, SPAN_NOTICE("PhoronBoost Dash selected. Middle-click a clear tile within [wiring.dash_range] tiles."))
	else
		UnregisterSignal(owner, COMSIG_MOB_CLICKON)
		to_chat(owner, SPAN_NOTICE("PhoronBoost Dash deselected."))

/datum/action/item_action/organ/phoronic/dash/Remove(mob/living/user)
	if(active)
		UnregisterSignal(user, COMSIG_MOB_CLICKON)
		active = FALSE
		button_icon_color = null
	return ..()

/datum/action/item_action/organ/phoronic/dash/proc/on_middle_click(mob/living/user, atom/clicked, list/modifiers)
	SIGNAL_HANDLER
	if(!LAZYACCESS(modifiers, MIDDLE_CLICK) || LAZYACCESS(modifiers, CTRL_CLICK) || LAZYACCESS(modifiers, SHIFT_CLICK) || LAZYACCESS(modifiers, ALT_CLICK))
		return
	INVOKE_ASYNC(src, PROC_REF(dash_to), get_turf(clicked))
	return COMSIG_MOB_CANCEL_CLICKON

/datum/action/item_action/organ/phoronic/dash/proc/dash_to(turf/destination)
	if(active && Checks())
		owner.perform_maneuver(/singleton/maneuver/phoronboost_dash, destination)

/singleton/maneuver/phoronboost_dash
	name = "dash"
	delay = 0

/singleton/maneuver/phoronboost_dash/proc/get_wiring(mob/living/user)
	if(!ishuman(user))
		return null
	var/mob/living/carbon/human/wearer = user
	var/obj/item/organ/internal/augment/phoronic/neural_wiring/wiring = wearer.internal_organs_by_name["phoronboost_neural_wiring"]
	if(istype(wiring) && wiring.loc == wearer)
		return wiring

/singleton/maneuver/phoronboost_dash/is_granted_to(mob/living/user)
	var/obj/item/organ/internal/augment/phoronic/neural_wiring/wiring = get_wiring(user)
	return wiring?.dash_action?.owner == user

/singleton/maneuver/phoronboost_dash/can_be_used_by(mob/living/user, atom/target, silent = FALSE)
	if(!..() || movement_disabled || user.throwing || user.anchored)
		return FALSE
	var/obj/item/organ/internal/augment/phoronic/neural_wiring/wiring = get_wiring(user)
	var/dash_range = wiring.dash_range
	if(!isturf(target) || target == user.loc || get_dist(user, target) > dash_range)
		if(!silent)
			to_chat(user, SPAN_WARNING("Choose an open tile within [dash_range] tiles to dash to."))
		return FALSE

	var/list/turf/path = get_line(user.loc, target)
	var/turf/previous = path[1]
	for(var/i in 2 to length(path))
		var/turf/next = path[i]
		var/passing_through = next != target
		var/direction = get_dir(previous, next)
		var/vertical = direction & (NORTH | SOUTH)
		var/horizontal = direction & (EAST | WEST)
		if(vertical && horizontal)
			// A diagonal dash needs clearance on both sides of the corner.
			var/turf/vertical_tile = get_step(previous, vertical)
			var/turf/horizontal_tile = get_step(previous, horizontal)
			if(!is_step_clear(previous, vertical_tile, TRUE) || !is_step_clear(vertical_tile, next, passing_through) || !is_step_clear(previous, horizontal_tile, TRUE) || !is_step_clear(horizontal_tile, next, passing_through))
				if(!silent)
					to_chat(user, SPAN_WARNING("Something blocks your dash."))
				return FALSE
		else if(!is_step_clear(previous, next, passing_through))
			if(!silent)
				to_chat(user, SPAN_WARNING("Something blocks your dash."))
			return FALSE
		previous = next
	return TRUE

/singleton/maneuver/phoronboost_dash/proc/is_step_clear(turf/from, turf/next_tile, ignore_living = FALSE)
	if(!next_tile || next_tile.density || LinkBlocked(from, next_tile))
		return FALSE

	var/direction = get_dir(from, next_tile)
	for(var/atom/movable/obstacle in from)
		if(obstacle.density && (obstacle.atom_flags & ATOM_FLAG_CHECKS_BORDER) && (obstacle.dir & direction))
			return FALSE

	var/reverse_direction = get_dir(next_tile, from)
	for(var/atom/movable/obstacle in next_tile)
		if(ignore_living && isliving(obstacle))
			continue
		if(obstacle.density && (!(obstacle.atom_flags & ATOM_FLAG_CHECKS_BORDER) || (obstacle.dir & reverse_direction)))
			return FALSE
	return TRUE

/singleton/maneuver/phoronboost_dash/perform(mob/living/user, atom/target, strength, reflexively = FALSE)
	if(!..())
		return FALSE
	var/turf/origin = user.loc
	var/turf/destination = target
	if(!user.forceMove(destination))
		return FALSE

	var/static/list/trail_colors = list("#FF3B9D", "#FF7448", "#F965FF", "#AD6AFF", "#6CBFFF", "#51FFE3")
	var/list/turf/path = get_line(origin, destination)
	var/echoes_per_step = 3
	for(var/i in 1 to length(path) - 1)
		var/turf/from = path[i]
		var/turf/next_tile = path[i + 1]
		var/pixel_step_x = (next_tile.x - from.x) * ICON_SIZE_X / echoes_per_step
		var/pixel_step_y = (next_tile.y - from.y) * ICON_SIZE_Y / echoes_per_step
		for(var/echo in 0 to echoes_per_step - 1)
			var/color_index = (((i - 1) * echoes_per_step + echo) % length(trail_colors)) + 1
			new /obj/effect/temp_visual/phoronboost_afterimage(from, user.dir, user, trail_colors[color_index], round(echo * pixel_step_x), round(echo * pixel_step_y))
	new /obj/effect/temp_visual/phoronboost_afterimage(origin, user.dir, user, "#F5FFE6", 0, 0, destination)

	user.visible_message(SPAN_NOTICE("\The [user] moves in a blur, leaving a trail of brilliant color!"), SPAN_NOTICE("Your overclocked reflexes carry you across the gap in a flash."))
	user.post_maneuver()
	return TRUE

/obj/effect/temp_visual/phoronboost_afterimage
	name = "PhoronBoost afterimage"
	duration = 0.7 SECONDS
	randomdir = FALSE

/obj/effect/temp_visual/phoronboost_afterimage/Initialize(mapload, new_dir, mob/living/runner, tint, offset_x, offset_y, turf/destination)
	. = ..()
	appearance = runner.appearance
	layer = ABOVE_HUMAN_LAYER
	appearance_flags |= KEEP_TOGETHER
	density = FALSE
	opacity = FALSE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	blend_mode = BLEND_ADD
	color = glow_color(tint)
	alpha = destination ? 255 : 240
	pixel_x += offset_x
	pixel_y += offset_y

	if(destination)
		var/turf/origin = loc
		var/target_pixel_x = pixel_x + (destination.x - origin.x) * ICON_SIZE_X
		var/target_pixel_y = pixel_y + (destination.y - origin.y) * ICON_SIZE_Y
		animate(src, pixel_x = target_pixel_x, pixel_y = target_pixel_y, color = glow_color("#51FFE3"), alpha = 180, time = 0.3 SECONDS, easing = QUAD_EASING | EASE_OUT)
		animate(alpha = 0, time = 0.4 SECONDS)
	else
		animate(src, alpha = 0, time = duration, easing = QUAD_EASING | EASE_IN)

/obj/effect/temp_visual/phoronboost_afterimage/proc/glow_color(tint)
	var/list/channels = ReadRGB(tint)
	var/red = channels[1] / 255
	var/green = channels[2] / 255
	var/blue = channels[3] / 255
	// Preserve the sprite's alpha and some shading while lighting even dark clothing in the trail color.
	return list(
		0.15 * red, 0.15 * green, 0.15 * blue, 0,
		0.25 * red, 0.25 * green, 0.25 * blue, 0,
		0.06 * red, 0.06 * green, 0.06 * blue, 0,
		0, 0, 0, 1,
		0.54 * red, 0.54 * green, 0.54 * blue, 0,
	)

/obj/item/organ/internal/augment/phoronic/ftlcast
	name = "Bluespace FTLCast Implant"
	desc = "A NanoTrasen emergency bluespace communicator implanted in the wrist. It broadcasts an evacuation request from the wearer's current vessel or site."
	icon_state = "phoronic_augment_3"
	action_button_name = "Broadcast FTLCast Distress Signal"
	action_button_icon = "ftlcast_ability"
	organ_tag = "phoronic_ftlcast"
	parent_organ = BP_R_HAND

/obj/item/organ/internal/augment/phoronic/ftlcast/attack_self(mob/user)
	if(!can_activate(user))
		return FALSE
	var/turf/origin = get_turf(user)
	var/obj/effect/overmap/visitable/sector = origin ? get_map_sector(origin) : null
	if(!istype(sector) || sector.has_called_distress_beacon)
		to_chat(user, SPAN_WARNING("No distress signal can be sent from your current location."))
		return FALSE
	if(tgui_alert(user, "Broadcast an emergency evacuation request to nearby vessels?", "FTLCast", list("Broadcast", "Cancel")) != "Broadcast")
		return FALSE
	var/turf/current_turf = get_turf(user)
	if(!current_turf || get_map_sector(current_turf) != sector || QDELETED(sector) || sector.has_called_distress_beacon || !..())
		return FALSE
	SSdistress.trigger_overmap_distress_beacon(sector, "Emergency evacuation requested by [user.real_name] aboard [sector.name].", user)
	to_chat(user, SPAN_NOTICE("Your FTLCast transmits the distress signal."))
	return TRUE

/obj/item/organ/internal/augment/phoronic/fangs
	name = "Organophoronic Fangs Bioaugment"
	desc = "Zeng-Hu Pharmaceuticals' modified fangs deliver an organophoronic toxin from a small reservoir. The toxin also leaks into the wearer's bloodstream."
	robotic = FALSE
	species_restricted = list(SPECIES_HUMAN, SPECIES_HUMAN_OFFWORLD, SPECIES_SKRELL, SPECIES_SKRELL_AXIORI, SPECIES_TAJARA, SPECIES_TAJARA_MSAI, SPECIES_TAJARA_ZHAN, SPECIES_UNATHI, SPECIES_UNATHI_URAWANI, SPECIES_UNATHI_ZIRALIXI)
	icon_state = "phoronic_augment_3"
	action_button_name = "Bite With Organophoronic Fangs"
	action_button_icon = "organophoronic_fangs_ability"
	organ_tag = "organophoronic_fangs"
	parent_organ = BP_HEAD
	var/loaded = TRUE

/obj/item/organ/internal/augment/phoronic/fangs/attack_self(mob/user)
	if(!loaded)
		to_chat(user, SPAN_WARNING("Your fangs need a fresh organophoronic applicator."))
		return FALSE
	var/obj/item/grab/grab = user.get_active_hand()
	var/mob/living/carbon/victim = istype(grab) ? grab.affecting : null
	if(!istype(victim) || victim == user || grab.assailant != user || grab.state < GRAB_AGGRESSIVE || !user.Adjacent(victim) || !victim.bloodstr)
		to_chat(user, SPAN_WARNING("Hold someone in an aggressive grab with your active hand to bite them."))
		return FALSE
	if(!..())
		return FALSE
	loaded = FALSE
	// In a standard human the bite deals 54 toxin damage and the leak deals 25.2.
	victim.bloodstr.add_reagent(/singleton/reagent/toxin/organophoronic, 0.6)
	owner.bloodstr?.add_reagent(/singleton/reagent/toxin/organophoronic, 0.28)
	user.visible_message(SPAN_DANGER("\The [user] sinks their fangs into \the [victim]!"))
	admin_attack_log(user, victim, "Bit with organophoronic fangs.", "Bitten with organophoronic fangs.", "bit with organophoronic fangs")
	return TRUE

/obj/item/phoronic_fang_applicator
	name = "organophoronic fang applicator"
	desc = "A sealed Zeng-Hu Pharmaceuticals cartridge that refills a single Organophoronic Fangs reservoir. Use it in hand to refill your installed fangs."
	icon = 'icons/obj/organs/phoronic_augments.dmi'
	icon_state = "phoronic_augment_3"
	w_class = WEIGHT_CLASS_SMALL

/obj/item/phoronic_fang_applicator/attack_self(mob/living/carbon/human/user)
	if(!ishuman(user))
		return
	var/obj/item/organ/internal/augment/phoronic/fangs/fangs = user.internal_organs_by_name["organophoronic_fangs"]
	if(!istype(fangs))
		to_chat(user, SPAN_WARNING("You have no organophoronic fangs to refill."))
		return
	if(fangs.loaded)
		to_chat(user, SPAN_NOTICE("Your fangs' reservoir is already full."))
		return
	fangs.loaded = TRUE
	to_chat(user, SPAN_NOTICE("You refill your fangs' reservoir and discard the spent applicator."))
	qdel(src)

/obj/item/organ/internal/augment/phoronic/ecm
	name = "Integrated SuperECM Emitter"
	desc = "A NanoTrasen phoronic radio jammer that disrupts nearby communications in a brief burst."
	icon_state = "phoronic_augment_3"
	action_button_name = "Pulse SuperECM"
	action_button_icon = "ecm_ability"
	organ_tag = "phoronic_ecm"
	cooldown = 2 MINUTES
	var/obj/item/radiojammer/active/emitter
	var/jamming_timer

/obj/item/organ/internal/augment/phoronic/ecm/attack_self(mob/user)
	if(!..())
		return FALSE
	emitter = new(src)
	jamming_timer = addtimer(CALLBACK(src, PROC_REF(stop_jamming)), 5 SECONDS, TIMER_STOPPABLE)
	to_chat(user, SPAN_NOTICE("Your SuperECM jams nearby radios for five seconds."))
	return TRUE

/obj/item/organ/internal/augment/phoronic/ecm/proc/stop_jamming()
	if(jamming_timer)
		deltimer(jamming_timer)
		jamming_timer = null
	QDEL_NULL(emitter)

/obj/item/organ/internal/augment/phoronic/ecm/removed()
	stop_jamming()
	return ..()

/obj/item/organ/internal/augment/phoronic/ecm/Destroy()
	stop_jamming()
	return ..()
