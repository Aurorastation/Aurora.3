// Shared stock is created only for areas where somebody examines water or goes fishing.
/turf/proc/fishing_ground()
	var/ground_type = fishing_ground_type()
	if(!ground_type || istype(loc, /area/centcom/shared_dream))
		return
	if(istype(loc, /area/horizon/holodeck))
		ground_type = /datum/fishing_ground/practice
	/// Maps an area, z-level and habitat key to the stock shared by its tiles.
	var/static/list/grounds = list()
	var/key = "[REF(loc)]-[z]-[ground_type]"
	if(!grounds[key])
		grounds[key] = new ground_type
	return grounds[key]

/turf/proc/fishing_ground_type()
	return null

/turf/simulated/floor/exoplanet/water/fishing_ground_type()
	if(has_lattice())
		return null
	return deep ? /datum/fishing_ground/deep : /datum/fishing_ground

/turf/simulated/floor/exoplanet/water/shallow/fishing_ground_type()
	if(reagent_type != /singleton/reagent/water)
		return null
	return ..()

/turf/simulated/floor/exoplanet/water/shallow/moghes/fishing_ground_type()
	if(..())
		return /datum/fishing_ground/moghes

/turf/simulated/floor/exoplanet/water/shallow/sewage/fishing_ground_type()
	return null

/turf/simulated/floor/exoplanet/water/alt/fishing_ground_type()
	return null

/turf/simulated/floor/beach/water/fishing_ground_type()
	return /datum/fishing_ground/coast

/turf/simulated/floor/beach/water/ocean/fishing_ground_type()
	return /datum/fishing_ground/deep

/turf/simulated/floor/beach/water/pool/fishing_ground_type()
	return null

/turf/simulated/floor/beach/water/alt/fishing_ground_type()
	return null

/turf/simulated/floor/exoplanet/water/feedback_hints(mob/user, distance, is_adjacent)
	. = ..()
	var/datum/fishing_ground/ground = fishing_ground()
	if(ground)
		. += ground.describe()

/turf/simulated/floor/beach/water/feedback_hints(mob/user, distance, is_adjacent)
	. = ..()
	var/datum/fishing_ground/ground = fishing_ground()
	if(ground)
		. += ground.describe()

/datum/fishing_ground
	/// Maps whole fish paths to their relative bite weights.
	var/list/species = list(
		/obj/item/caught_fish = 12,
		/obj/item/caught_fish/gupper = 10,
		/obj/item/caught_fish/carp = 8,
		/obj/item/caught_fish/eel = 5,
		/obj/item/caught_fish/salmon = 3,
	)
	var/difficulty = 5
	var/simulated = FALSE
	/// Each entry is the time a landed prized fish will be replaced.
	var/list/restock_times = list()
	var/capacity = 4

/datum/fishing_ground/coast
	species = list(
		/obj/item/caught_fish/plaice = 15,
		/obj/item/caught_fish/cod = 10,
		/obj/item/caught_fish/eel = 6,
		/obj/item/caught_fish/salmon = 4,
	)

/datum/fishing_ground/moghes
	species = list(
		/obj/item/caught_fish/orszi = 25,
		/obj/item/caught_fish/eel = 5,
		/obj/item/caught_fish/sturgeon = 2,
	)

/datum/fishing_ground/deep
	difficulty = 15
	species = list(
		/obj/item/caught_fish/cod = 14,
		/obj/item/caught_fish/plaice = 7,
		/obj/item/caught_fish/eel = 6,
		/obj/item/caught_fish/angler = 4,
		/obj/item/caught_fish/sturgeon = 2,
	)

/datum/fishing_ground/practice
	simulated = TRUE

/datum/fishing_ground/proc/remaining()
	while(length(restock_times) && restock_times[1] <= world.time)
		restock_times.Cut(1, 2)
	return capacity - length(restock_times)

/datum/fishing_ground/proc/describe()
	if(simulated)
		return "You can practice fishing here. Any fish you catch are holograms."
	var/list/names = list()
	var/stock = remaining()
	for(var/obj/item/caught_fish/fish as anything in species)
		if(stock || !initial(fish.prized))
			names += initial(fish.name)
	return "You spot [english_list(names)] here. [stock ? "Prized fish remaining in these waters: [stock]." : "There are no prized fish here right now."]"

/datum/fishing_ground/proc/roll_catch(obj/item/fishing_rod/rod)
	var/list/weights = list()
	var/stock = remaining()
	for(var/obj/item/caught_fish/fish as anything in species)
		if(initial(fish.prized) && (!stock || !rod || rod.auto_reel))
			continue
		var/weight = species[fish]
		if(rod?.bait)
			weight += 5
			if(istype(rod.bait, initial(fish.favourite_bait)))
				weight += 10
		else
			weight *= 0.15
		if(initial(fish.bottom_dweller) && istype(rod?.rig, /obj/item/fishing_tackle/rig/sinker))
			weight *= 1.5
		if(initial(fish.fillets) >= 3)
			if(istype(rod?.hook, /obj/item/fishing_tackle/hook/wood))
				weight *= 0.5
			else if(istype(rod?.hook, /obj/item/fishing_tackle/hook/minnow))
				weight *= 1.5
		weights[fish] = weight
	weights["miss"] = 6
	var/result = pickweight(weights)
	return result == "miss" ? null : result

/// Check stock again at landing. Two simultaneous fights can be for the last prized fish.
/datum/fishing_ground/proc/land(mob/user, obj/item/caught_fish/fish, size_multiplier = 1)
	if(!(fish in species) || (initial(fish.prized) && !remaining()))
		to_chat(user, SPAN_WARNING("The fish slips away!"))
		return FALSE
	if(simulated)
		to_chat(user, SPAN_NOTICE("You land a holographic [initial(fish.name)]! It flickers out of sight."))
		return TRUE
	if(initial(fish.prized))
		restock_times += world.time + 5 MINUTES
	var/obj/item/caught_fish/caught = new fish(get_turf(user), size_multiplier)
	user.visible_message(SPAN_NOTICE("[user] lands \a [caught]!"), SPAN_NOTICE("You land \a [caught] weighing [caught.mass_kg] kg!"))
	user.put_in_hands(caught)
	return TRUE

/datum/fishing_ground/proc/release(obj/item/caught_fish/fish)
	if(initial(fish.prized) && remaining() < capacity)
		restock_times.Cut(1, 2)
