/// Keep the original mapped frame paths and in-progress states.
ABSTRACT_TYPE(/obj/item/crafting_frame)
	crafting_category = CRAFTING_CATEGORY_WEAPON_PARTS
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
	return CRAFTING_CATEGORY_WEAPONS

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
