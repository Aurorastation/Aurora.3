/obj/item/mech_component/propulsion/spider
	name = "quadlegs"
	exosuit_desc_string = "hydraulic quadlegs"
	desc = "Xion Manufacturing Group's arachnid series boasts more leg per leg than the leading competitor. Useful for vehicles requiring tight, instant turning."
	icon_state = "spiderlegs"
	max_damage = 160
	move_delay = 4
	turn_delay = 1
	reverse_delay = 1 // Faster than usual reverse for legs
	strafe_delay_modifier = 1 // Uniquely the only chassis without a strafe delay
	damaged_delay = 4
	power_use = 1250
	trample_damage = 10
	can_fall_over = FALSE

/obj/item/mech_component/propulsion/spider/heavy
	name = "industrial quadlegs"
	exosuit_desc_string = "hydraulic quadlegs"
	desc = "A titan's take on the arachnid series from Xion Manufacturing Group. Much heavier than its smaller counterpart at the sacrifice of acceleration and power draw."
	icon_state = "spiderlegs-industrial"
	max_damage = 250
	move_delay = 5
	damaged_delay = 5
	turn_delay = 1
	power_use = 3500
	trample_damage = 25

/obj/item/mech_component/propulsion/tracks
	name = "tracks"
	obstacle_pass_flags = NONE
	exosuit_desc_string = "armored tracks"
	desc = "A classic brought back. The Hephaestus' Landmaster class tracks are impervious to most damage and can maintain top speed regardless of load. Watch out for corners."
	icon_state = "tracks"
	max_damage = 450
	move_delay = 2 //Its fast
	damaged_delay = 2
	turn_delay = 7
	reverse_delay = 0 // Uniquely the only chassis without a reverse delay.
	power_use = 3500
	color = COLOR_WHITE
	mech_step_sound = 'sound/mecha/tanktread.ogg'
	trample_damage = 25
	can_strafe = FALSE
	can_fall_over = FALSE
