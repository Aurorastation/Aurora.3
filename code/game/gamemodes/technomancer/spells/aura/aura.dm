/obj/item/spell/aura
	name = "aura template"
	desc = "If you can read me, the game broke!  Yay!"
	icon_state = "generic"
	cast_methods = CAST_INNATE
	aspect = null
	var/glow_color = "#FFFFFF"

/obj/item/spell/aura/Initialize()
	. = ..()
	if(aspect != ASPECT_PSIONIC)
		set_light_range_power_color(calculate_spell_power(7), calculate_spell_power(4), glow_color)
		set_light_on(TRUE)

	if(cast_methods & CAST_INNATE)
		START_PROCESSING(SSprocessing, src)
		log_and_message_admins("has started casting [src].")

/obj/item/spell/aura/Destroy()
	STOP_PROCESSING(SSprocessing, src)
	log_and_message_admins("has stopped maintaining [src].")
	return ..()

/obj/item/spell/aura/process(seconds_per_tick)
	return
