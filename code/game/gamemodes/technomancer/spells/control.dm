/datum/technomancer/spell/control
	name = "Control"
	desc = "Take temporary control of animals and simple robots, then order them to move or attack. Use the function in hand to release them all."
	cost = 100
	obj_path = /obj/item/spell/control
	ability_icon_state = "tech_control"
	category = UTILITY_SPELLS

/obj/item/spell/control
	name = "control"
	icon_state = "control"
	aspect = ASPECT_BIOMED
	cast_methods = CAST_RANGED | CAST_USE
	var/list/controlled_mobs = list()
	var/image/control_overlay

/obj/item/spell/control/Initialize()
	. = ..()
	control_overlay = image('icons/obj/spells.dmi', icon_state = "controlled")

/obj/item/spell/control/Destroy()
	release_all()
	control_overlay = null
	return ..()

/obj/item/spell/control/proc/release_all()
	for(var/mob/living/creature as anything in controlled_mobs.Copy())
		release_creature(creature)

/obj/item/spell/control/proc/release_creature(mob/living/creature)
	SIGNAL_HANDLER
	UnregisterSignal(creature, list(COMSIG_QDELETING, COMSIG_MOB_LOGIN, COMSIG_LIVING_DEATH))
	controlled_mobs -= creature
	creature.CutOverlays(control_overlay)
	var/datum/ai_holder/ai = creature.ai_holder
	if(ai?.commanding_spell == src)
		ai.commanding_spell = null
		ai.lose_follow()
		ai.clear_target()
		ai.attackers.Cut()

/obj/item/spell/control/on_use_cast(mob/user)
	if(!..() || !length(controlled_mobs))
		return
	var/choice = tgui_alert(user, "Release all creatures under your control?", "Release Control", list("No", "Yes"))
	if(choice == "Yes" && !QDELETED(src) && owner == user)
		release_all()
		to_chat(user, SPAN_NOTICE("You release all creatures under your control."))

/obj/item/spell/control/on_ranged_cast(atom/hit_atom, mob/user)
	if(!..() || !within_range(hit_atom))
		return
	if(istype(hit_atom, /mob/living/simple_animal) && !istype(hit_atom, /mob/living/simple_animal/illusion) && !istype(hit_atom, /mob/living/simple_animal/mechanical/monitor_ward))
		var/mob/living/simple_animal/creature = hit_atom
		if(creature in controlled_mobs)
			release_creature(creature)
			to_chat(user, SPAN_NOTICE("You release \the [creature] from your control."))
			return
		if(creature.client || creature.stat || !creature.has_AI() || creature.ai_holder.commanding_spell)
			to_chat(user, SPAN_WARNING("You cannot take control of \the [creature]."))
			return
		if(pay_energy(500))
			creature.ai_holder.forget_everything()
			creature.ai_holder.commanding_spell = src
			controlled_mobs += creature
			creature.AddOverlays(control_overlay)
			RegisterSignal(creature, list(COMSIG_QDELETING, COMSIG_MOB_LOGIN, COMSIG_LIVING_DEATH), PROC_REF(release_creature))
			to_chat(user, SPAN_NOTICE("\The [creature] is now under your control."))
		return

	var/mob/living/attack_target
	var/turf/destination
	if(isliving(hit_atom) && hit_atom != owner)
		attack_target = hit_atom
	else if(isturf(hit_atom))
		destination = hit_atom
	else
		return

	var/list/available_holders = list()
	for(var/mob/living/creature as anything in controlled_mobs)
		var/datum/ai_holder/ai = creature.ai_holder
		if(creature.stat || creature.client || ai?.commanding_spell != src || creature.z != hit_atom.z)
			continue
		if(attack_target && !ai.can_attack(attack_target, vision_required = FALSE))
			continue
		available_holders += ai
	if(!length(available_holders))
		to_chat(user, SPAN_WARNING("You have no controlled creatures that can follow this order."))
		return

	if(!pay_energy(length(available_holders) * (attack_target ? 25 : 10)))
		return
	for(var/datum/ai_holder/ai as anything in available_holders)
		ai.forget_everything()
		if(attack_target)
			ai.give_target(attack_target, urgent = TRUE)
		else
			ai.give_destination(destination, 0)
	adjust_instability(length(available_holders))
	if(attack_target)
		add_logs(user, attack_target, "ordered [length(available_holders)] controlled creatures to attack")
		user.setClickCooldown(8)
		to_chat(user, SPAN_NOTICE("You order your controlled creatures to attack \the [attack_target]."))
	else
		to_chat(user, SPAN_NOTICE("You order your controlled creatures to move to \the [destination]."))
