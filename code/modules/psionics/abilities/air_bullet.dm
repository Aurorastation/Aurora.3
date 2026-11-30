/singleton/psionic_power/air_bullet
	name = "Mind Bullet"
	desc = "Condense psionic energy into up to six mind bullets, then fire them at your enemies. Each bolt pierces armor lightly and inflicts psychic damage that scales with your own psi-sensitivity."
	icon_state = "tech_frostaura"
	point_cost = 3
	ability_flags = PSI_FLAG_ANTAG
	spell_path = /obj/item/spell/projectile/air_bullet

/obj/item/spell/projectile/air_bullet
	name = "mind bullet"
	desc = "Condense psionic energy into bolts that assault both body and mind."
	icon_state = "force_missile"
	cast_methods = CAST_RANGED|CAST_USE
	aspect = ASPECT_PSIONIC
	spell_projectile = /obj/projectile/bullet/pistol/psiren/mind_bullet
	fire_sound = 'sound/weapons/wave.ogg'
	cooldown = 5
	psi_cost = 0
	var/bullets = 0
	var/max_bullets = 6

/obj/item/spell/projectile/air_bullet/make_projectile(obj/projectile/projectile_type, mob/living/user)
	var/obj/projectile/bullet/pistol/psiren/mind_bullet/bullet = ..()
	if(istype(bullet) && ismob(user))
		var/caster_sensitivity = max(0, user.check_psi_sensitivity())
		bullet.psi_damage -= caster_sensitivity * 1.5
	return bullet

/obj/item/spell/projectile/air_bullet/on_use_cast(mob/user)
	. = ..()
	if(!.)
		return
	if(!isliving(user))
		return
	var/mob/living/L = user
	if(bullets < max_bullets)
		if(do_after(L, 0.5 SECONDS))
			to_chat(L, SPAN_NOTICE("You condense some mind bullets between your fingers."))
			bullets = min(bullets + 2, max_bullets)
			maptext = MAPTEXT_TINY_UNICODE(bullets)
			playsound(L, 'sound/weapons/unjam.ogg', 25)
			L.psi.spend_power(3)
			if(bullets >= max_bullets)
				to_chat(L, SPAN_NOTICE("You finish condensing all the mind bullets you can hold."))
				return
			on_use_cast(L)

/obj/item/spell/projectile/air_bullet/on_ranged_cast(atom/hit_atom, mob/living/user, atom/pb_target)
	if(!bullets)
		to_chat(user, SPAN_WARNING("You flick your fingers, but find that you don't have any mind bullets left!"))
		return
	. = ..(hit_atom, user, pb_target)
	if(.)
		bullets--
		maptext = MAPTEXT_TINY_UNICODE(bullets)

/obj/projectile/bullet/pistol/psiren/mind_bullet
	name = "mind bullet"
	damage = 30
	armor_penetration = 40
	psi_damage = -3.0
	psi_sensitivity_multiplier = -1.0
	adpi_chance = 5
	moodlet_type = /datum/moodlet/psiren_psi_damage/psionic_assault
