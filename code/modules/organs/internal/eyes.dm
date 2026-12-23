/obj/item/organ/internal/eyes
	name = "eyeballs"
	desc = "One could say that picking these up would be a sight to behold. Literally."
	icon_state = "eyes"
	gender = PLURAL
	organ_tag = BP_EYES
	parent_organ = BP_HEAD
	robotic_name = "optical sensors"
	max_damage = 45
	min_broken_damage = 25
	relative_size = 5
	toxin_type = CE_OCULOTOXIC
	var/list/eye_colour = list(0,0,0)
	var/singular_name = "eye"
	/// tg-style sight flags this eye organ grants while installed.
	var/sight_flags = 0
	/// tg-style lighting cutoff this eye organ grants while installed. Null means no numeric cutoff.
	var/lighting_cutoff = null
	/// tg-style RGB lighting color cutoffs, in the same 0-100 scale as lighting_cutoff.
	var/list/color_cutoffs = null
	/// Invisibility level these eyes can see.
	var/see_invisible = SEE_INVISIBLE_LIVING
	/// Whether the owner has voluntarily closed this organ.
	var/eyes_closed = FALSE

/obj/item/organ/internal/eyes/verb/toggle_eyes()
	set name = "Open/Close Eyes"
	set desc = "Close your eyes to block your vision and protect them from bright flashes."
	set category = "IC"
	set src in usr

	toggle_eyes_for(usr)

/obj/item/organ/internal/eyes/proc/toggle_eyes_for(mob/user)
	if(user != owner || !can_toggle_eyes())
		return

	eyes_closed = !eyes_closed
	if(eyes_closed)
		owner.custom_emote(VISIBLE_MESSAGE, "closes their eyes.")
	else
		owner.custom_emote(VISIBLE_MESSAGE, "opens their eyes.")

	owner.update_body()
	owner.handle_vision()
	SEND_SIGNAL(owner, COMSIG_HUMAN_HUD_STATUS_CHANGED)
	return TRUE

/obj/item/organ/internal/eyes/proc/can_toggle_eyes()
	if(!owner || owner.incapacitated(INCAPACITATION_STUNNED | INCAPACITATION_KNOCKOUT))
		return FALSE
	return TRUE

/obj/item/organ/internal/eyes/proc/update_colour()
	if(!owner)
		return
	eye_colour = list(
		owner.r_eyes ? owner.r_eyes : 0,
		owner.g_eyes ? owner.g_eyes : 0,
		owner.b_eyes ? owner.b_eyes : 0
		)

/obj/item/organ/internal/eyes/proc/change_eye_color()
	set name = "Change Eye Color"
	set desc = "Changes your robotic eye color."
	set category = "IC"
	set src in usr
	if (owner.incapacitated())
		return
	var/new_eyes = input("Please select eye color.", "Eye Color", rgb(owner.r_eyes, owner.g_eyes, owner.b_eyes)) as color|null
	if(new_eyes)
		var/r_eyes = hex2num(copytext(new_eyes, 2, 4))
		var/g_eyes = hex2num(copytext(new_eyes, 4, 6))
		var/b_eyes = hex2num(copytext(new_eyes, 6, 8))
		if(do_after(owner, 0.5 SECONDS, do_flags = DO_USER_CAN_MOVE | DO_USER_CAN_TURN) && owner.change_eye_color(r_eyes, g_eyes, b_eyes))
			owner.update_eyes()
			owner.visible_message(SPAN_NOTICE("[owner] shifts, their eye color changing."),
									SPAN_NOTICE("You shift, your eye color changing."))

/obj/item/organ/internal/eyes/take_damage(amount, var/silent=0)
	var/oldbroken = is_broken()
	. = ..()
	if(is_broken() && !oldbroken && owner && !owner.stat)
		to_chat(owner, SPAN_DANGER("You go blind!"))

/obj/item/organ/internal/eyes/flash_act(intensity = FLASH_PROTECTION_MODERATE, override_blindness_check = FALSE, affect_silicon = FALSE, ignore_inherent = FALSE, type = /atom/movable/screen/fullscreen/flash, length = 2.5 SECONDS)
	var/burnthrough = intensity - owner.get_flash_protection(ignore_inherent)
	if(burnthrough <= 0)
		return

	var/eye_name = (BP_IS_ROBOTIC(src) && robotic_name) ? robotic_name : "eyes"

	if(burnthrough <= 1)
		to_chat(owner, SPAN_WARNING("Your [eye_name] sting a little."))
		owner.eye_blurry = max(owner.eye_blurry, 6)
		take_damage(1, TRUE)
	else if(burnthrough <= 2)
		to_chat(owner, SPAN_WARNING("Your [eye_name] burn!"))
		owner.eye_blurry = max(owner.eye_blurry, rand(6, 12))
		take_damage(rand(2, 3), TRUE)
	else if(burnthrough > 2)
		to_chat(owner, SPAN_DANGER("[FONT_HUGE("Your [eye_name] burn from the intense light of the flash!")]"))
		take_damage(rand(3, 5), TRUE)
		owner.eye_blurry += rand(12, 20)

	if(is_bruised() && !is_broken() && !(owner.disabilities & NEARSIGHTED))
		to_chat(owner, SPAN_DANGER("The intense light is making it harder to see..."))
		owner.disabilities |= NEARSIGHTED
		addtimer(CALLBACK(owner, /mob/proc/remove_nearsighted), 10 SECONDS)

	return TRUE

/obj/item/organ/internal/eyes/process() //Eye damage replaces the old eye_stat var.
	..()
	if(!owner)
		return
	if(is_bruised())
		owner.eye_blurry = 20
	if(is_broken())
		owner.eye_blind = 20

/obj/item/organ/internal/eyes/do_surge_effects()
	if(owner)
		owner.overlay_fullscreen("noise", /atom/movable/screen/fullscreen/flash/noise)

/obj/item/organ/internal/eyes/clear_surge_effects()
	if(owner)
		owner.clear_fullscreen("noise")

/obj/item/organ/internal/eyes/robotize()
	..()
	verbs |= /obj/item/organ/internal/eyes/proc/change_eye_color
