/// Keep the original mapped frame paths and in-progress states.
ABSTRACT_TYPE(/obj/item/crafting_frame)
	var/buildstate = 0
	var/stage_icon_prefix

/obj/item/crafting_frame/update_icon()
	icon_state = "[stage_icon_prefix][buildstate]"

/obj/item/crafting_frame/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Open Crafting in the IC tab and select Weapons to continue this build."

ABSTRACT_TYPE(/datum/crafting_recipe/frame)
	var/stage = 0

/// Keep all steps of a build alongside the weapon they eventually produce.
/datum/crafting_recipe/frame/get_category()
	return "Weapons"

/datum/crafting_recipe/frame/preview_state(obj/item/crafting_frame/product)
	if(result)
		return ..()
	return "[initial(product.stage_icon_prefix)][stage + 1]"

/datum/crafting_recipe/frame/matches(obj/item/item, key)
	if(!..())
		return FALSE
	if(istype(item, /obj/item/crafting_frame))
		var/obj/item/crafting_frame/frame = item
		// The other stock or receiver must not be part of another build.
		return frame.buildstate == (key == requirements[1] ? stage : 0)
	if(istype(item, /obj/item/transfer_valve))
		return !length(item.contents)
	return TRUE

/datum/crafting_recipe/frame/make_item(mob/living/user, list/parts)
	var/obj/item/crafting_frame/frame = parts[1]
	if(tool == /obj/item/weldingtool)
		playsound(frame.loc, 'sound/items/welder_pry.ogg', 100, TRUE)
	if(result)
		return ..()
	parts[frame] = 0
	frame.buildstate++
	frame.update_icon()

/datum/crafting_recipe/frame/crossbowframe_1
	title = "Crossbow 1/6 - Fit rod backbone"
	stage = 0
	requirements = list(/obj/item/crossbowframe = 1, /obj/item/stack/rods = 3)

/datum/crafting_recipe/frame/crossbowframe_2
	title = "Crossbow 2/6 - Weld backbone"
	stage = 1
	requirements = list(/obj/item/crossbowframe = 1)
	tool = /obj/item/weldingtool

/datum/crafting_recipe/frame/crossbowframe_3
	title = "Crossbow 3/6 - Wire cell mount"
	stage = 2
	requirements = list(/obj/item/crossbowframe = 1, /obj/item/stack/cable_coil = 5)

/datum/crafting_recipe/frame/crossbowframe_4
	title = "Crossbow 4/6 - Fit plastic limbs"
	stage = 3
	requirements = list(/obj/item/crossbowframe = 1, MATERIAL_PLASTIC = 3)

/datum/crafting_recipe/frame/crossbowframe_5
	title = "Crossbow 5/6 - String cable"
	stage = 4
	requirements = list(/obj/item/crossbowframe = 1, /obj/item/stack/cable_coil = 5)

/datum/crafting_recipe/frame/crossbowframe_6
	title = "Crossbow 6/6 - Secure parts"
	stage = 5
	requirements = list(/obj/item/crossbowframe = 1)
	tool = TOOL_SCREWDRIVER
	result = /obj/item/gun/launcher/crossbow

/datum/crafting_recipe/frame/cannonframe_1
	title = "Pneumatic cannon 1/6 - Fit pipe"
	stage = 0
	requirements = list(/obj/item/cannonframe = 1, /obj/item/pipe = 1)

/datum/crafting_recipe/frame/cannonframe_2
	title = "Pneumatic cannon 2/6 - Weld pipe"
	stage = 1
	requirements = list(/obj/item/cannonframe = 1)
	tool = /obj/item/weldingtool

/datum/crafting_recipe/frame/cannonframe_3
	title = "Pneumatic cannon 3/6 - Build chassis"
	stage = 2
	requirements = list(/obj/item/cannonframe = 1, MATERIAL_STEEL = 5)

/datum/crafting_recipe/frame/cannonframe_4
	title = "Pneumatic cannon 4/6 - Weld chassis"
	stage = 3
	requirements = list(/obj/item/cannonframe = 1)
	tool = /obj/item/weldingtool

/datum/crafting_recipe/frame/cannonframe_5
	title = "Pneumatic cannon 5/6 - Fit empty transfer valve"
	stage = 4
	requirements = list(/obj/item/cannonframe = 1, /obj/item/transfer_valve = 1)

/datum/crafting_recipe/frame/cannonframe_6
	title = "Pneumatic cannon 6/6 - Weld valve"
	stage = 5
	requirements = list(/obj/item/cannonframe = 1)
	tool = /obj/item/weldingtool
	result = /obj/item/gun/launcher/pneumatic

/datum/crafting_recipe/frame/stock_1
	title = "Improvised handgun 1/4 - Carve grip"
	stage = 0
	requirements = list(/obj/item/stock = 1)
	tool = /obj/item/material/hatchet

/datum/crafting_recipe/frame/stock_2
	title = "Improvised handgun 2/4 - Fit receiver"
	stage = 1
	requirements = list(/obj/item/stock = 1, /obj/item/receivergun = 1)

/datum/crafting_recipe/frame/stock_3
	title = "Improvised handgun 3/4 - Fit pipe"
	stage = 2
	requirements = list(/obj/item/stock = 1, /obj/item/pipe = 1)

/datum/crafting_recipe/frame/stock_4
	title = "Improvised handgun 4/4 - Shorten barrel"
	stage = 3
	requirements = list(/obj/item/stock = 1)
	tool = /obj/item/weldingtool
	result = /obj/item/gun/projectile/improvised_handgun

/datum/crafting_recipe/frame/receivergun_1
	title = "Pipegun 1/4 - Fit pipe"
	stage = 0
	requirements = list(/obj/item/receivergun = 1, /obj/item/pipe = 1)

/datum/crafting_recipe/frame/receivergun_2
	title = "Pipegun 2/4 - Fit stock"
	stage = 1
	requirements = list(/obj/item/receivergun = 1, /obj/item/stock = 1)

/datum/crafting_recipe/frame/receivergun_3
	title = "Pipegun 3/4 - Tape assembly"
	stage = 2
	requirements = list(/obj/item/receivergun = 1, /obj/item/tape_roll = 1)

/datum/crafting_recipe/frame/receivergun_4
	title = "Pipegun 4/4 - Attach sling"
	stage = 3
	requirements = list(/obj/item/receivergun = 1, /obj/item/stack/cable_coil = 10)
	result = /obj/item/gun/projectile/shotgun/pump/rifle/magazine_fed/pipegun

/datum/crafting_recipe/frame/stock_4/make_item(mob/living/user, list/parts)
	var/obj/item/gun/projectile/improvised_handgun/handgun = ..()
	handgun.jam_chance = rand(1, 100)
	return handgun

/datum/crafting_recipe/flamethrower
	result = /obj/item/flamethrower
	title = "Flamethrower frame"
	requirements = list(/obj/item/weldingtool = 1, /obj/item/stack/rods = 1)

/datum/crafting_recipe/flamethrower/describe_requirements()
	return "1 × unsecured welder, 1 × metal rod"

/datum/crafting_recipe/flamethrower/matches(obj/item/item, key)
	if(key == /obj/item/weldingtool)
		var/obj/item/weldingtool/welder = item
		return istype(welder) && !welder.status && !welder.isOn()
	return ..()

/datum/crafting_recipe/flamethrower/make_item(mob/living/user, list/parts)
	var/obj/item/weldingtool/welder = parts[1]
	parts[welder] = 0
	if(welder.loc == user)
		user.drop_from_inventory(welder)
	welder.add_fingerprint(user)
	return new result(user.loc, welder)

/datum/crafting_recipe/jammer
	result = /obj/item/radiojammer/improvised
	title = "Improvised radio jammer"
	requirements = list(/obj/item/assembly_holder = 1, /obj/item/cell = 1)

/datum/crafting_recipe/jammer/describe_requirements()
	return "1 × dual signaler assembly, 1 × power cell"

/datum/crafting_recipe/jammer/matches(obj/item/item, key)
	if(key == /obj/item/assembly_holder)
		var/obj/item/assembly_holder/assembly = item
		return istype(assembly) && istype(assembly.a_left, /obj/item/assembly/signaler) && istype(assembly.a_right, /obj/item/assembly/signaler)
	return ..()

/datum/crafting_recipe/jammer/make_item(mob/living/user, list/parts)
	for(var/obj/item/item as anything in parts)
		parts[item] = 0
		if(item.loc == user)
			user.drop_from_inventory(item)
	return new result(user.loc, parts[1], parts[2])
