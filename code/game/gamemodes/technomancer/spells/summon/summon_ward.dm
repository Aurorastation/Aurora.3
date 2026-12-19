/datum/technomancer/spell/summon_ward
	name = "Summon Monitor Ward"
	desc = "Summon a stationary drone that reports nearby creatures, alerts you if attacked, and disrupts hardsuit cloaks within five tiles."
	cost = 25
	obj_path = /obj/item/spell/summon/summon_ward
	ability_icon_state = "tech_track"
	category = UTILITY_SPELLS

/obj/item/spell/summon/summon_ward
	name = "summon ward"
	desc = "A function that summons a drone to watch an area."
	cast_methods = CAST_RANGED
	summoned_mob_type = /mob/living/simple_animal/mechanical/monitor_ward
	cooldown = 10
	instability_cost = 5
	energy_cost = 500

/obj/item/spell/summon/summon_ward/on_summon(mob/living/simple_animal/mechanical/monitor_ward/ward)
	ward.owner = WEAKREF(owner)
