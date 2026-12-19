/obj/item/gun/energy/decloner
	name = "biological demolecularisor"
	desc = "A gun that discharges high amounts of controlled radiation to slowly break a target into component elements."
	icon = 'icons/obj/guns/decloner.dmi'
	icon_state = "decloner"
	item_state = "decloner"
	has_item_ratio = FALSE
	fire_sound = 'sound/weapons/pulse3.ogg'
	origin_tech = list(TECH_COMBAT = 5, TECH_MATERIAL = 4, TECH_POWER = 3)
	max_shots = 10
	projectile_type = /obj/projectile/energy/declone

/obj/item/gun/energy/floragun
	name = "floral somatoray"
	desc = "A tool that discharges controlled radiation which induces mutation in plant cells."
	icon = 'icons/obj/guns/flora.dmi'
	icon_state = "floramut100"
	item_state = "floramut"
	has_item_ratio = FALSE
	fire_sound = 'sound/effects/stealthoff.ogg'
	charge_cost = 100
	max_shots = 10
	projectile_type = /obj/projectile/energy/floramut
	origin_tech = list(TECH_MATERIAL = 2, TECH_BIO = 3, TECH_POWER = 3)
	modifystate = "floramut"
	self_recharge = TRUE
	var/singleton/plantgene/gene = null

	firemodes = list(
		list(mode_name="induce mutations", projectile_type=/obj/projectile/energy/floramut, modifystate="floramut"),
		list(mode_name="increase yield", projectile_type=/obj/projectile/energy/florayield, modifystate="florayield"),
		list(mode_name="induce specific mutations", projectile_type=/obj/projectile/energy/floramut/gene, modifystate="floramut"),
		)

	needspin = FALSE

/obj/item/gun/energy/floragun/afterattack(obj/target, mob/user, adjacent_flag)
	//allow shooting into adjacent hydrotrays regardless of intent
	if(adjacent_flag && istype(target,/obj/structure/machinery/portable_atmospherics/hydroponics))
		fire_gun(target,user)
		return
	..()

/obj/item/gun/energy/floragun/verb/select_gene()
	set name = "Select Gene"
	set category = "Object"
	set src in view(1)

	if(GET_SKILL_LEVEL(usr, XENOBOTANY_SKILL_COMPONENT) < SKILL_LEVEL_FAMILIAR)
		to_chat(usr, SPAN_WARNING("You lack the xenobotanical knowledge to calibrate \the [src]'s targeted gene matrix."))
		return

	var/list/gene_choices = list()
	for(var/mask in SSplants.plant_gene_datums)
		var/singleton/plantgene/P = SSplants.plant_gene_datums[mask]
		var/label = P ? format_plant_gene_mask(usr, P.gene_tag, mask) : mask
		gene_choices[label] = mask

	var/selected_label = tgui_input_list(usr, "Choose a gene locus to modify.", "Select Gene", gene_choices)
	if(!selected_label)
		return
	var/genemask = gene_choices[selected_label]
	gene = SSplants.plant_gene_datums[genemask]

	to_chat(usr, SPAN_INFO("You set \the [src]'s targeted genetic locus to [selected_label]."))

/obj/item/gun/energy/floragun/consume_next_projectile()
	. = ..()
	if(istype(., /obj/projectile/energy/floramut/gene))
		var/obj/projectile/energy/floramut/gene/projectile = .
		projectile.gene = gene

//*ADMIN SPAWN ONLY*/

/obj/item/gun/energy/meteorgun
	name = "meteor gun"
	desc = "For the love of god, make sure you're aiming this the right way!"
	icon = 'icons/obj/guns/meteor_gun.dmi'
	icon_state = "meteor_gun"
	item_state = "meteor_gun"
	has_item_ratio = FALSE
	slot_flags = SLOT_BELT|SLOT_BACK
	w_class = WEIGHT_CLASS_BULKY
	max_shots = 10
	projectile_type = /obj/projectile/meteor
	self_recharge = TRUE
	recharge_time = 5 //Time it takes for shots to recharge (in ticks)
	charge_meter = 0
	can_turret = TRUE
	turret_sprite_set = "meteor"

/obj/item/gun/energy/meteorgun/pen
	name = "meteor pen"
	desc = "The pen is mightier than the sword."
	icon = 'icons/obj/bureaucracy.dmi'
	contained_sprite = FALSE
	icon_state = "pen"
	item_state = "pen"
	w_class = WEIGHT_CLASS_TINY
	slot_flags = SLOT_BELT
	can_turret = FALSE

/obj/item/gun/energy/admin_ship_weapon
	name = "ship artillery testing gun"
	desc = "If you are holding this, admin-help, this fires ship-weapon bullets for testing purposes."
	icon = 'icons/obj/guns/meteor_gun.dmi'
	icon_state = "meteor_gun"
	item_state = "meteor_gun"
	slot_flags = SLOT_BELT
	fire_sound='sound/weapons/gunshot/ship_weapons/flak_fire.ogg'
	projectile_type = /obj/projectile/ship_ammo/autocannon
	sel_mode = 1
	accuracy = 1
	max_shots = 1000
	self_recharge = TRUE
	recharge_time = 5
	charge_meter = 0
	can_switch_modes = FALSE

	firemodes = list(
		// Autocannon
		list(mode_name="autocannon", burst=1, projectile_type=/obj/projectile/ship_ammo/autocannon),
		list(mode_name="autocannon frag", burst=1, projectile_type=/obj/projectile/ship_ammo/autocannon/frag),
		list(mode_name="autocannon he", burst=1, projectile_type=/obj/projectile/ship_ammo/autocannon/he),
		// Blaster
		list(mode_name="blaster", burst=1, projectile_type=/obj/projectile/ship_ammo/blaster),
		// Bruiser
		list(mode_name="bruiser canister", burst=1, projectile_type=/obj/projectile/ship_ammo/bruiser),
		list(mode_name="bruiser flechette", burst=1, projectile_type=/obj/projectile/ship_ammo/bruiser/flechette),
		list(mode_name="bruiser he", burst=1, projectile_type=/obj/projectile/ship_ammo/bruiser/he),
		// Coilgun
		list(mode_name="coilgun", burst=1, projectile_type=/obj/projectile/ship_ammo/coilgun),
		list(mode_name="light coilgun", burst=1, projectile_type=/obj/projectile/ship_ammo/coilgun/light),
		// Francisca
		list(mode_name="francisca fmj", burst=1, projectile_type=/obj/projectile/ship_ammo/francisca),
		list(mode_name="francisca ap", burst=1, projectile_type=/obj/projectile/ship_ammo/francisca/ap),
		list(mode_name="francisca frag", burst=1, projectile_type=/obj/projectile/ship_ammo/francisca/frag),
		// Grauwolf
		list(mode_name="grauwolf he", burst=1, projectile_type=/obj/projectile/ship_ammo/grauwolf),
		list(mode_name="grauwolf ap", burst=1, projectile_type=/obj/projectile/ship_ammo/grauwolf/ap),
		// Lammergeier
		list(mode_name="lammergeier", burst=1, projectile_type=/obj/projectile/ship_ammo/lammergeier),
		// Leviathan
		list(mode_name="leviathan", burst=1, projectile_type=/obj/projectile/ship_ammo/leviathan),
		// Longbow
		list(mode_name="longbow ap", burst=1, projectile_type=/obj/projectile/ship_ammo/longbow),
		list(mode_name="longbow he", burst=1, projectile_type=/obj/projectile/ship_ammo/longbow),
		list(mode_name="longbow bunkerbuster", burst=1, projectile_type=/obj/projectile/ship_ammo/longbow),
		// Nephilim
		list(mode_name="nephilim he", burst=1, projectile_type=/obj/projectile/ship_ammo/nephilim),
		list(mode_name="nephilim ap", burst=1, projectile_type=/obj/projectile/ship_ammo/nephilim/ap),
		)

/obj/item/gun/energy/admin_ship_weapon/consume_next_projectile() //Longbow ammo has warhead data that can't simply be set in the firemodes.
	var/obj/projectile/ship_ammo/projectile = ..()
	if(!projectile)
		return projectile

	var/datum/firemode/current_mode = firemodes[sel_mode]
	var/obj/item/ship_ammunition/loaded_ammo
	switch(current_mode?.name)
		if("longbow ap")
			loaded_ammo = new /obj/item/ship_ammunition/longbow/preset_ap()
			projectile.penetrating = 1
		if("longbow he")
			loaded_ammo = new /obj/item/ship_ammunition/longbow/preset_he()
		if("longbow bunkerbuster")
			loaded_ammo = new /obj/item/ship_ammunition/longbow/preset_bb()
			projectile.penetrating = 3

	if(!loaded_ammo)
		return projectile

	loaded_ammo.forceMove(projectile)
	projectile.ammo = loaded_ammo
	projectile.name = loaded_ammo.name
	projectile.desc = loaded_ammo.desc
	return projectile

/obj/item/gun/energy/admin_ship_weapon/attack_self(mob/user) //So admins can shoot this at the ship from out of sight.
	toggle_scope(2.0, user)

/obj/item/gun/energy/admin_ship_weapon/crew
	name = "horizon artillery testing gun"
	desc = "If you are holding this, admin-help, this fires the horizon's guns"

	firemodes = list(
		// Francisca
		list(mode_name="francisca fmj", burst=1, projectile_type=/obj/projectile/ship_ammo/francisca),
		list(mode_name="francisca ap", burst=1, projectile_type=/obj/projectile/ship_ammo/francisca/ap),
		list(mode_name="francisca frag", burst=1, projectile_type=/obj/projectile/ship_ammo/francisca/frag),
		// Grauwolf
		list(mode_name="grauwolf he", burst=1, projectile_type=/obj/projectile/ship_ammo/grauwolf),
		list(mode_name="grauwolf ap", burst=1, projectile_type=/obj/projectile/ship_ammo/grauwolf/ap),
		// Longbow
		list(mode_name="longbow ap", burst=1, projectile_type=/obj/projectile/ship_ammo/longbow),
		list(mode_name="longbow he", burst=1, projectile_type=/obj/projectile/ship_ammo/longbow),
		list(mode_name="longbow bunkerbuster", burst=1, projectile_type=/obj/projectile/ship_ammo/longbow),
		)

//*END OF ADMIN SPAWN ONLY*//

/obj/item/gun/energy/mindflayer
	name = "mind flayer"
	desc = "A custom-built weapon of some kind."
	icon = 'icons/obj/guns/faction/nanotrasen_corporation/xray.dmi'
	icon_state = "xray"
	item_state = "xray"
	has_item_ratio = FALSE
	projectile_type = /obj/projectile/beam/mindflayer
	fire_sound = 'sound/weapons/laser1.ogg'
	can_turret = TRUE
	turret_sprite_set = "xray"

/obj/item/gun/energy/mousegun
	name = "\improper Arodentia Pesti-Shock gun"
	desc = "The NT \"Arodentia\" Pesti-Shock is a highly sophisticated and probably safe beamgun designed for rapid pest-control."
	icon = 'icons/obj/guns/faction/nanotrasen_corporation/pestishock.dmi'
	icon_state = "pestishock"
	item_state = "pestishock"
	has_item_ratio = FALSE
	w_class = WEIGHT_CLASS_NORMAL
	fire_sound = 'sound/weapons/taser2.ogg'
	force = 11
	projectile_type = /obj/projectile/beam/mousegun
	slot_flags = SLOT_HOLSTER | SLOT_BELT
	max_shots = 6
	sel_mode = 1
	var/emagged = FALSE
	needspin = FALSE

/obj/item/gun/energy/mousegun/antagonist_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "This gun can be emagged to make it fire damaging beams and get more max shots. It doesn't do a lot of damage, but it is concealable."

/obj/item/gun/energy/mousegun/post_fire(mob/user, atom/target, pointblank, announce_reflex)
	var/T = get_turf(user)
	spark(T, 3, GLOB.alldirs)
	..()

/obj/item/gun/energy/mousegun/emag_act(var/remaining_charges, var/mob/user)
	if(!emagged)
		to_chat(user, SPAN_WARNING("You overload \the [src]'s shock modulator."))
		max_shots = initial(max_shots) + 4
		projectile_type = /obj/projectile/beam/mousegun/emag
		emagged = TRUE
		QDEL_NULL(power_supply)
		power_supply = new /obj/item/cell/device/variable(src, max_shots * charge_cost)
		return TRUE

/obj/item/gun/energy/mousegun/xenofauna
	name = "\improper Xenovermino Zap-Blast xenofauna gun"
	desc = "The NT \"Xenovermino\" Zap-Blast is a highly sophisticated and probably safe beamgun designed to deal with hostile xenofauna."
	icon = 'icons/obj/guns/faction/nanotrasen_corporation/xenogun.dmi'
	icon_state = "xenogun"
	item_state = "xenogun"
	projectile_type = /obj/projectile/beam/mousegun/xenofauna
	max_shots = 12

/obj/item/gun/energy/net
	name = "net gun"
	desc = "A gun designed to deploy energy nets to capture animals or unruly crew members."
	icon = 'icons/obj/guns/netgun.dmi'
	icon_state = "netgun"
	item_state = "netgun"
	has_item_ratio = FALSE
	projectile_type = /obj/projectile/beam/energy_net
	fire_sound = 'sound/weapons/plasma_cutter.ogg'
	slot_flags = SLOT_HOLSTER | SLOT_BELT
	w_class = WEIGHT_CLASS_NORMAL
	max_shots = 4
	fire_delay = 25
	can_turret = TRUE
	turret_is_lethal = FALSE
	turret_sprite_set = "net"

/obj/item/gun/energy/net/mounted
	max_shots = 2
	self_recharge = TRUE
	use_external_power = TRUE
	has_safety = FALSE
	recharge_time = 30
	can_turret = FALSE

/* Vaurca Weapons */

/obj/item/gun/energy/vaurca
	name = "Alien Firearm"
	desc = "Vaurcae weapons tend to be specialized and highly lethal. This one doesn't do much"
	var/is_charging = 0 //special var for sanity checks in the three guns that currently use charging as a special_check

#define GATLINGLASER_DISPERSION_CONCENTRATED list(1, 2, 3, 4, 5, 6, 7, 8, 9, 10)
#define GATLINGLASER_DISPERSION_SPRAY list(0, 5, 5, 10, 10, 15, 15, 20, 20, 25, 25, 25, 30, 30, 35, 40)

/obj/item/gun/energy/vaurca/gatlinglaser
	name = "gatling laser"
	desc = "A highly sophisticated rapid fire laser weapon."
	icon = 'icons/obj/guns/faction/vaurca_hives/gatling_laser.dmi'
	icon_state = "gatling"
	item_state = "gatling"
	has_item_ratio = FALSE
	fire_sound = 'sound/weapons/laser1.ogg'
	origin_tech = list(TECH_COMBAT = 6, TECH_PHORON = 5, TECH_MATERIAL = 6)
	charge_meter = 0
	slot_flags = SLOT_BACK
	w_class = WEIGHT_CLASS_BULKY
	force = 15
	projectile_type = /obj/projectile/beam/gatlinglaser
	max_shots = 350
	sel_mode = 1
	burst = 10
	burst_delay = 1
	fire_delay = 8
	dispersion = GATLINGLASER_DISPERSION_CONCENTRATED

	is_wieldable = TRUE

	firemodes = list(
		list(mode_name="concentrated burst", burst=12, burst_delay = 1, move_delay=5, dispersion = GATLINGLASER_DISPERSION_CONCENTRATED),
		list(mode_name="spray", burst=22, burst_delay = 1, move_delay = 8, dispersion = GATLINGLASER_DISPERSION_SPRAY),
		list(mode_name="massive spray", burst=32, burst_delay = 1, move_delay = 10, dispersion = GATLINGLASER_DISPERSION_SPRAY),
		)

	charge_cost = 40

/obj/item/gun/energy/vaurca/gatlinglaser/special_check(var/mob/user)
	if(is_charging)
		to_chat(user, SPAN_DANGER("\The [src] is already spinning!"))
		return 0
	if(!wielded)
		to_chat(user, SPAN_DANGER("You cannot fire this weapon with just one hand!"))
		return 0
	playsound(src, 'sound/weapons/saw/chainsawstart.ogg', 90, 1)
	user.visible_message(
					SPAN_DANGER("\The [visual_actor(user)] begins spinning [src]'s barrels!"),
					SPAN_DANGER("You begin spinning [src]'s barrels!"),
					SPAN_DANGER("You hear the spin of a rotary gun!")
					)
	is_charging = 1
	if(!do_after(user, 30))
		is_charging = 0
		return 0
	is_charging = 0
	if(!istype(user.get_active_hand(), src))
		return
	msg_admin_attack("[key_name_admin(user)] shot with \a [src.type] [key_name_admin(src)]'s target (<A href='byond://?_src_=holder;adminplayerobservecoodjump=1;X=[src.x];Y=[src.y];Z=[src.z]'>JMP</a>)",ckey=key_name(user),ckey_target=key_name(src))

	return ..()

/obj/item/gun/energy/vaurca/blaster
	name = "\improper thermic blaster"
	desc = "An opulent Vaurceisan pistol, handcrafted for each wielder by the Court of Queen's master weaponsmiths. For those Ta and few notable Warriors who wield it, the Thermic Blaster is as much a badge of office as it is a fiercely deadly weapon."
	desc_extended = "The Thermic Blaster is a weapon with a history dating back as far as the Vaurcesian Court of Queens, for since its founding, it has forged one of these blasters for every newborn Ta, bestowed as a coming-of-age gift. With every major advancement in technology, the Court's weaponsmiths have gathered together to upgrade the existing batch, resulting in many Thermic Blasters being millennia old, and many Ta add personal flourishes. This iteration of the firearm was developed after the Zo'rane arrival in the Spur and distributed as a celebration for the refounding of the Court of Queens. The Court may occasionally bestow this exceptionally expensive Blaster on an accomplished Warrior, but very few ever leave Vaurca hands and those that do are fiercely prized."
	icon = 'icons/obj/guns/faction/vaurca_hives/thermic_blaster.dmi'
	icon_state = "blaster"
	item_state = "blaster"
	has_item_ratio = FALSE
	origin_tech = list(TECH_COMBAT = 6, TECH_PHORON = 4, TECH_POWER = 4)
	fire_sound = 'sound/weapons/laser1.ogg'
	slot_flags = SLOT_BACK | SLOT_HOLSTER | SLOT_BELT
	self_recharge = TRUE
	recharge_time = 7
	accuracy = 1
	recoil = 1
	force = 15
	projectile_type = /obj/projectile/energy/blaster/incendiary
	max_shots = 7
	burst = 1
	burst_delay = 1
	fire_delay = 5
	can_turret = TRUE
	turret_sprite_set = "laser"


/obj/item/gun/energy/vaurca/typec
	name = "thermal lance"
	desc = "A powerful piece of Zo'rane energy artillery, converted to be portable...if you weigh a metric tonne, that is."
	icon = 'icons/obj/guns/faction/vaurca_hives/megaglaive.dmi'
	sprite_sheets = list(BODYTYPE_VAURCA_BREEDER = 'icons/obj/guns/faction/vaurca_hives/megaglaive.dmi')
	icon_state = "megaglaive0"
	item_state = "megaglaive"
	origin_tech = list(TECH_COMBAT = 6, TECH_PHORON = 8)
	fire_sound = 'sound/magic/lightningbolt.ogg'
	attack_verb = list("sundered", "annihilated", "sliced", "cleaved", "slashed", "pulverized")
	slot_flags = SLOT_BACK
	w_class = WEIGHT_CLASS_HUGE
	accuracy = 3 // It's a massive beam, okay.
	force = 60
	projectile_type = /obj/projectile/beam/megaglaive
	max_shots = 36
	sel_mode = 1
	burst = 10
	burst_delay = 1
	fire_delay = 30
	sharp = 1
	edge = TRUE
	anchored = 0
	armor_penetration = 40
	atom_flags = ATOM_FLAG_NO_BLOOD
	can_embed = 0
	self_recharge = TRUE
	recharge_time = 2
	needspin = FALSE
	is_wieldable = TRUE

/obj/item/gun/energy/vaurca/typec/attack(mob/living/target_mob, mob/living/user, target_zone)
	user.setClickCooldown(16)
	..()

/obj/item/gun/energy/vaurca/typec/pre_attack(var/mob/living/target, var/mob/living/user)
	if(istype(target))
		cleave(user, target)
	..()

/obj/item/gun/energy/vaurca/typec/special_check(var/mob/user)
	if(is_charging)
		to_chat(user, SPAN_DANGER("\The [src] is already charging!"))
		return 0
	if(!wielded)
		to_chat(user, SPAN_DANGER("You could never fire this weapon with merely one hand!"))
		return 0
	user.visible_message(
					SPAN_DANGER("\The [visual_actor(user)] begins charging the [src]!"),
					SPAN_DANGER("You begin charging the [src]!"),
					SPAN_DANGER("You hear a low pulsing roar!")
					)
	is_charging = 1
	if(!do_after(user, 20))
		is_charging = 0
		return 0
	is_charging = 0
	if(!istype(user.get_active_hand(), src))
		return
	msg_admin_attack("[key_name_admin(user)] shot with \a [src.type] [key_name_admin(src)]'s target (<A href='byond://?_src_=holder;adminplayerobservecoodjump=1;X=[src.x];Y=[src.y];Z=[src.z]'>JMP</a>)",ckey=key_name(user),ckey_target=key_name(src))

	return ..()

/obj/item/gun/energy/vaurca/typec/attack_hand(mob/user as mob)
	if(loc == user)
		return ..()
	var/mob/living/carbon/human/H = astype(user)
	if(!H || H.mob_size < 30)
		to_chat(user, SPAN_WARNING("\The [src] is far too large for you to pick up."))
		return
	. = ..()
	// Energising anchors the lance, so only do it after a successful pickup.
	if(user.is_holding(src))
		playsound(user, 'sound/weapons/saberon.ogg', 50, 1)
		anchored = TRUE
		to_chat(user, SPAN_NOTICE("\The [src] is now energised."))
		icon_state = "megaglaive1"

/obj/item/gun/energy/vaurca/typec/dropped(mob/user)
	..()
	if(!istype(loc,/mob))
		playsound(user, 'sound/weapons/saberoff.ogg', 50, 1)
		icon_state = "megaglaive0"
		anchored = 0

/obj/item/gun/energy/vaurca/typec/update_icon()
	return

/obj/item/gun/energy/vaurca/thermaldrill
	name = "thermal drill"
	desc = "A rare and immensely potent drill produced by the K'lax Hive, possessing a self-charging isotropic phoron-accelerated core."
	desc_extended = "The latest iteration of the infamous K'laxan Thermal Drill, the original design dating back millennia. Produced on Tret and sold primarily to Hephaestus Industries, each of these drills has a self-charging isotropic phoron-accelerated core and is far more expensive than its traditional counterpart as a result. This is a price many seem willing to tolerate when accounting for the potency of the Thermal Drill and the increased yields facilities equipped with one begin to see. A burst of concentrated energy from the Thermal Drill tears through rock and xenoflaura alike as if both were mere paper. The few independent miners that have obtained this tool almost invariably treat it as a prized possession."
	icon = 'icons/obj/vaurca_items.dmi'
	icon_state = "thermaldrill"
	item_state = "thermaldrill"
	has_item_ratio = FALSE
	origin_tech = list(TECH_COMBAT = 6, TECH_PHORON = 8)
	fire_sound = 'sound/magic/lightningbolt.ogg'
	slot_flags = SLOT_BACK
	w_class = WEIGHT_CLASS_BULKY
	force = 22
	projectile_type = /obj/projectile/beam/thermaldrill
	max_shots = 90
	burst = 10
	burst_delay = 1
	fire_delay = 20
	self_recharge = TRUE
	recharge_time = 1
	recharge_multiplier = 5
	charge_cost = 50
	can_turret = TRUE
	turret_sprite_set = "thermaldrill"

	var/needs_wielding = TRUE
	is_wieldable = TRUE

	firemodes = list(
		list(mode_name="2 second burst", burst=10, burst_delay = 1, fire_delay = 20, fire_delay_wielded = 20),
		list(mode_name="4 second burst", burst=20, burst_delay = 1, fire_delay = 40, fire_delay_wielded = 40),
		list(mode_name="6 second burst", burst=30, burst_delay = 1, fire_delay = 60, fire_delay_wielded = 60),
		list(mode_name="point-burst auto", can_autofire = TRUE, burst = 3, fire_delay = 3, fire_delay_wielded = 3, burst_accuracy = list(0,-1,-1,-2,-2,-2,-3,-3), dispersion = list(1.0, 1.0, 1.0, 1.0, 1.2))
	)

	needspin = FALSE

/obj/item/gun/energy/vaurca/thermaldrill/special_check(var/mob/user)
	var/turf/current_turf = get_turf(user)
	if(is_station_level(current_turf.z))
		to_chat(user, SPAN_DANGER("\The [src] cannot be used on the ship!"))
		return FALSE
	if(is_charging)
		to_chat(user, SPAN_DANGER("\The [src] is already charging!"))
		return FALSE
	if(needs_wielding && !wielded)
		to_chat(user, SPAN_DANGER("You cannot fire this weapon with just one hand!"))
		return FALSE
	if(can_autofire)
		return ..()
	user.visible_message(SPAN_DANGER("\The [visual_actor(user)] begins charging \the [src]!"), SPAN_DANGER("You begin charging \the [src]!"), SPAN_DANGER("You hear a low pulsing roar!"))
	is_charging = TRUE
	if(!do_after(user, 4 SECONDS))
		is_charging = FALSE
		return FALSE
	is_charging = FALSE
	if(needs_wielding && user.get_active_hand() != src)
		return
	msg_admin_attack("[key_name_admin(user)] shot with \a [src.type] [key_name_admin(src)]'s target (<A href='byond://?_src_=holder;adminplayerobservecoodjump=1;X=[src.x];Y=[src.y];Z=[src.z]'>JMP</a>)")
	return ..()

/obj/item/gun/energy/vaurca/thermaldrill/mounted
	name = "mounted thermal drill"
	needs_wielding = FALSE
	use_external_power = TRUE
	charge_cost = 25

/obj/item/gun/energy/vaurca/tachyon
	name = "tachyon carbine"
	desc = "A Vaurcan carbine that fires a beam of concentrated faster than light particles, capable of passing through most forms of matter."
	icon = 'icons/obj/vaurca_items.dmi'
	icon_state = "tachyoncarbine"
	item_state = "tachyoncarbine"
	has_item_ratio = FALSE
	fire_sound = 'sound/weapons/laser3.ogg'
	projectile_type = /obj/projectile/beam/tachyon
	origin_tech = list(TECH_COMBAT = 5, TECH_MATERIAL = 3, TECH_MAGNET = 2, TECH_ILLEGAL = 2)
	max_shots = 10
	accuracy = 1
	fire_delay = 1
	can_turret = FALSE

/obj/item/gun/energy/tesla
	name = "\improper Elektrotek Model anti-personnel rifle"
	desc = "A gun that shoots a projectile that bounces from living thing to living thing. Keep your distance from whatever you are shooting at."
	icon = 'icons/obj/guns/faction/pra/elektrotek.dmi'
	icon_state = "tesla"
	item_state = "tesla"
	has_item_ratio = FALSE
	charge_meter = 0
	w_class = WEIGHT_CLASS_BULKY
	fire_sound = 'sound/magic/LightningShock.ogg'
	force = 33
	projectile_type = /obj/projectile/beam/tesla
	slot_flags = SLOT_BACK
	max_shots = 3
	sel_mode = 1
	fire_delay = 10
	accuracy = 80
	muzzle_flash = 15

/obj/item/gun/energy/tesla/mounted
	name = "mounted tesla carbine"
	self_recharge = TRUE
	use_external_power = TRUE
	recharge_time = 10
	can_turret = FALSE

/obj/item/gun/energy/gravity_gun
	name = "gravity gun"
	desc = "This nifty gun disables the gravity in the area you shoot at. Use with caution."
	icon = 'icons/obj/guns/gravity_gun.dmi'
	icon_state = "gravity_gun"
	item_state = "gravity_gun"
	has_item_ratio = FALSE
	charge_meter = 0
	w_class = WEIGHT_CLASS_BULKY
	fire_sound = 'sound/magic/Repulse.ogg'
	force = 33
	projectile_type = /obj/projectile/energy/gravitydisabler
	slot_flags = SLOT_BACK
	max_shots = 2
	sel_mode = 1
	fire_delay = 20
	accuracy = 40
	muzzle_flash = 10

/obj/item/laserpack
	name = "galatean bioelectrical reactor backpack"
	desc = "An ominously-thrumming backpack-mounted machine, powering an O61 Infantry Laser Rifle."
	icon = 'icons/obj/guns/faction/galatean_technocracy/galatea_laser.dmi'
	icon_state = "laserpack_holstered"
	item_state = "laserpack_holstered"
	contained_sprite = 1
	w_class = WEIGHT_CLASS_BULKY
	slot_flags = SLOT_BACK
	origin_tech = list(TECH_COMBAT = 8, TECH_MATERIAL = 6, TECH_MAGNET = 4, TECH_ILLEGAL = 7)
	action_button_name = "Deploy the Laser Rifle"

	var/obj/item/gun/energy/galatea/gun
	var/armed = FALSE

/obj/item/laserpack/update_icon() // all credit to alb for minigun code, which this is
	..()
	if(armed)
		icon_state = "laserpack"
		item_state = "laserpack"
	else
		icon_state = "laserpack_holstered"
		item_state = "laserpack_holstered"

/obj/item/laserpack/Initialize() // add a gun to the pack
	. = ..()
	gun = make_gun()
	gun.source = src
	gun.forceMove(src)

/obj/item/laserpack/proc/make_gun()
	return new /obj/item/gun/energy/galatea()

/obj/item/laserpack/ui_action_click()
	if(src in usr)
		toggle_lasergun()

/obj/item/laserpack/verb/toggle_lasergun() // ui button and a verb
	set name = "Deploy the Laser Rifle"
	set category = "Object"
	var/mob/living/carbon/human/user
	if(ishuman(user))
		user = usr
	else
		return

	if(!user)
		return

	if (user.back!= src)
		to_chat(user, SPAN_WARNING("\The [src] must be worn to deploy \the [gun]!"))
		return

	if(use_check_and_message(user))
		return

	if(!gun)
		to_chat(user, SPAN_WARNING("There is no weapon attached to the \the [src]!"))

	if(armed)
		to_chat(user, SPAN_WARNING("\The [src] has been already deployed!"))

	else
		if(!user.put_in_hands(gun))
			to_chat(user, SPAN_WARNING("You need a free hand to hold \the [gun]!"))
			return

		armed = TRUE
		update_icon()
		user.update_inv_back()

/obj/item/laserpack/equipped(mob/user, slot)
	..()
	if(slot != slot_back_str) // if we're not wearing it, remove it
		remove_gun()
		user.update_inv_back()

/obj/item/laserpack/proc/remove_gun()
	if(!gun)
		return
	if(ismob(gun.loc))
		var/mob/M = gun.loc
		if(M.drop_from_inventory(gun, src))
			update_icon()
	else
		gun.forceMove(src)
		update_icon()

	armed = FALSE
	return

/obj/item/laserpack/Destroy()
	if(gun)
		QDEL_NULL(gun)
	return ..()

/obj/item/laserpack/attackby(obj/item/attacking_item, mob/user, params) // if you hit the pack with the gun, "stow" it
	if(use_check_and_message(user) && attacking_item == gun)
		remove_gun()
		update_icon()
		user.update_inv_back()
		return TRUE
	else
		return ..()

/obj/item/gun/energy/galatea
	name = "\improper O61-B laser rifle"
	desc = "The Galatean O61-B, an export model of their advanced Mark 61 Infantry Rifle."
	desc_extended = "Galatean soldiers are heavily bioaugmented, combining soldier and weapon into a cohesive unit. The Mark 61 Infantry Rifle is one such example, drawing on the bioelectricity of the human body \
	through an implant with which to power the gun. Unaugmented users complained of headaches, lethargy, and impossible dreams; The O61B has integrated the bioaugments into the firing mechanism, preventing 'baselines' \
	from even using it. Luckily, this is an export version, the O61-B, which allows foreign users a taste of advanced Technocracy weaponry for the low price of a single bioaugment."
	icon = 'icons/obj/guns/faction/galatean_technocracy/galatea_laser.dmi'
	icon_state = "galatealaser"
	item_state = "galatealaser"
	slot_flags = 0
	has_icon_ratio = FALSE
	has_item_ratio = FALSE
	fire_sound = 'sound/weapons/laser3.ogg'
	needspin = FALSE
	origin_tech = null
	charge_meter = FALSE
	projectile_type = /obj/projectile/beam/xray // can't wear a hardsuit, and it's only 15 damage with a lot of AP
	charge_cost = 100
	max_shots = 20
	self_recharge = TRUE // bioreactor in the backpack; not entirely defenseless against EMPs
	fire_delay = 35
	burst_delay = 2
	can_turret = FALSE

	is_wieldable = TRUE

	fire_delay_wielded = 10
	accuracy_wielded = 0

	var/obj/item/laserpack/source


/obj/item/gun/energy/galatea/dropped(mob/user) // the gun is part of the backpack; prevent weirdness
	..()
	if(source)
		to_chat(user, SPAN_NOTICE("\The [src] snaps back onto \the [source]"))
		INVOKE_ASYNC(source, TYPE_PROC_REF(/obj/item/laserpack, remove_gun))
		source.update_icon()
		user.update_inv_back()

/obj/item/gun/energy/galatea/Move()
	. = ..()
	if(loc != source.loc)
		INVOKE_ASYNC(source, TYPE_PROC_REF(/obj/item/laserpack, remove_gun)) // prevent even weirder shit

/obj/item/gun/energy/galatea/special_check(var/mob/user) // if you don't have the implant, you get one shot before you get floored (thanks matt)
	var/obj/item/implant/export_lasgun/E = locate() in user
	if(E)
		return TRUE
	else
		var/pain_message = pick("All the energy leaves your body with a sickening 'crack'!",
								"You collapse, like a puppet with its strings cut!",
								"You're forced to your knees, vision swimming!")

		to_chat(user, SPAN_WARNING("[pain_message]"))
		user.Weaken(10)
		return TRUE
