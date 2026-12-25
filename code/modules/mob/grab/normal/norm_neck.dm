/singleton/grab/normal/neck
	desc = "A chokehold restrains the target and allows throwing. Click to begin strangling."
	name = "chokehold"
	upgrade = /singleton/grab/normal/kill
	downgrade = /singleton/grab/normal/aggressive
	drop_headbutt = FALSE
	shift = -10
	grab_flags = GRAB_STOP_MOVE | GRAB_REVERSE_FACING | GRAB_SHIELDS_YOU | GRAB_SHARE_TILE | GRAB_CAN_THROW | GRAB_FORCE_HARM | GRAB_RESTRAINS | GRAB_FORCE_STAND
	point_blank_mult = 2
	damage_stage = 2
	grab_text_state = "kill"
	grab_color = "#E80000"
	grab_special_state = /obj/effect/overlay/temp/grab_special_animation
	break_chance_table = list(3, 18, 45, 100)

	action_verb = "restraining"

/singleton/grab/normal/neck/process_effect(obj/item/grab/G)
	var/mob/living/grabbed = G.get_grabbed_mob()
	if(!istype(grabbed))
		return
	for(var/obj/item/grab/outgoing as anything in grabbed.get_active_grabs())
		if(!QDELETED(outgoing))
			qdel(outgoing)
	if(QDELETED(G))
		return
	grabbed.drop_held_items()
	if(grabbed.lying)
		grabbed.Weaken(4)
	grabbed.adjustOxyLoss(1)
