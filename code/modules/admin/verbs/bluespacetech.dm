/*
// Bluespace Technition and all their items.
// Only avaliable to people with +DEV and +DEVELOPER
// All items are ave canremove = 0 to avoid loos and thefts
// They are invincible.
// Suicide with them to exit in an rp way
//
// I really didn't expect most of this to work right but hey it does.
// - SoundScopes
*/

/client
	var/bst_cooldown	// So people can't spam BSTs.

/client/proc/bst_spawn_cooldown()
	bst_cooldown = null

/client/proc/cmd_dev_bst()
	set category = "Debug"
	set name = "Spawn Bluespace Tech"
	set desc = "Spawns a Bluespace Tech to debug stuff"

	if (bst_cooldown)
		to_chat(src, "You've used this verb too recently, please wait a moment before trying again.")
		return

	if(!check_rights(R_DEV|R_ADMIN) && !isstoryteller(src.mob))
		return

	if(!holder && !isstoryteller(src.mob))
		return //how did they get here?

	if(!ROUND_IS_STARTED)
		to_chat(src, SPAN_ALERT("The game hasn't started yet!"))
		return

	bst_cooldown = TRUE

	//I couldn't get the normal way to work so this works.
	//This whole section looks like a hack, I don't like it.
	var/T = get_turf(usr)
	var/mob/living/carbon/human/bst/bst = new(T)
	if(isliving(mob) || isstoryteller(mob))
		bst.original_mob = WEAKREF(mob)

	bst.anchored = 1
	bst.ckey = usr.ckey
	bst.name = "Bluespace Technician"
	bst.real_name = "Bluespace Technician"
	bst.voice_name = "Bluespace Technician"
	bst.h_style = "Crewcut"

	//Items
	var/obj/item/clothing/under/U = new /obj/item/clothing/under/rank/centcom_officer/bst(bst)
	bst.equip_to_slot_or_del(U, slot_w_uniform_str)
	bst.equip_to_slot_or_del(new /obj/item/radio/headset/ert/bst(bst), slot_l_ear_str)
	bst.equip_to_slot_or_del(new /obj/item/storage/backpack/holding/bst(bst), slot_back_str)
	bst.equip_to_slot_or_del(new /obj/item/storage/box/survival(bst.back), slot_in_backpack_str)
	bst.equip_to_slot_or_del(new /obj/item/clothing/shoes/sneakers/black/bst(bst), slot_shoes_str)
	bst.equip_to_slot_or_del(new /obj/item/clothing/head/beret/centcom/officer/bst(bst), slot_head_str)
	bst.equip_to_slot_or_del(new /obj/item/clothing/glasses/sunglasses/bst(bst), slot_glasses_str)
	bst.equip_to_slot_or_del(new /obj/item/storage/belt/utility/very_full(bst), slot_belt_str)
	bst.equip_to_slot_or_del(new /obj/item/clothing/gloves/swat/bst(bst), slot_gloves_str)
	if(bst.backbag == 1)
		bst.put_in_hands_or_del(new /obj/item/storage/box/ids(bst))
	else
		bst.equip_to_slot_or_del(new /obj/item/storage/box/ids(bst.back), slot_in_backpack_str)
		bst.equip_to_slot_or_del(new /obj/item/t_scanner(bst.back), slot_in_backpack_str)
		bst.equip_to_slot_or_del(new /obj/item/modular_computer/handheld/pda/command/bst(bst.back), slot_in_backpack_str)
		bst.equip_to_slot_or_del(new /obj/item/healthanalyzer(bst.back), slot_in_backpack_str)
		bst.equip_to_slot_or_del(new /obj/item/research(bst.back), slot_in_backpack_str)

		var/obj/item/storage/box/pills = new /obj/item/storage/box(null, TRUE)
		pills.name = "adminordrazine"
		for(var/i = 1, i < 12, i++)
			new /obj/item/reagent_containers/pill/adminordrazine(pills)
		bst.equip_to_slot_or_del(pills, slot_in_backpack_str)

	//Implant because access
	bst.implant_loyalty(bst,TRUE)

	//Sort out ID
	var/obj/item/card/id/bst/id = new/obj/item/card/id/bst(bst)
	id.registered_name = bst.real_name
	id.assignment = "Bluespace Technician"
	id.name = "[id.assignment]"
	bst.equip_to_slot_or_del(id, slot_wear_id_str)
	bst.update_inv_wear_id()
	bst.regenerate_icons()

	//Add the rest of the languages
	//Because universal speak doesn't work right.

	bst.add_language(LANGUAGE_TCB)
	bst.add_language(LANGUAGE_GUTTER)
	bst.add_language(LANGUAGE_SIGN)
	bst.add_language(LANGUAGE_TRADEBAND)
	// Unathi languages
	bst.add_language(LANGUAGE_UNATHI)
	bst.add_language(LANGUAGE_AZAZIBA)
	// Tajara languages
	bst.add_language(LANGUAGE_SIIK_MAAS)
	bst.add_language(LANGUAGE_SIIK_TAJR)
	bst.add_language(LANGUAGE_SIGN_TAJARA)
	// Other station species' languages
	bst.add_language(LANGUAGE_SKRELLIAN)
	bst.add_language(LANGUAGE_SOL_COMMON)
	bst.add_language(LANGUAGE_ELYRAN_STANDARD)
	bst.add_language(LANGUAGE_ROOTSONG)
	bst.add_language(LANGUAGE_VAURCA)
	// Synthetics
	bst.add_language(LANGUAGE_ROBOT)
	bst.add_language(LANGUAGE_DRONE)
	bst.add_language(LANGUAGE_EAL)
	// Antagonist languages
	bst.add_language(LANGUAGE_CHANGELING)
	bst.add_language(LANGUAGE_BORER)

	addtimer(CALLBACK(src, PROC_REF(bst_post_spawn), bst), 5)
	addtimer(CALLBACK(src, PROC_REF(bst_spawn_cooldown)), 5 SECONDS)

	bst.client.init_verbs()

	bst.client.init_verbs()

	LOG_DEBUG("Bluespace Tech Spawned: X:[bst.x] Y:[bst.y] Z:[bst.z] User:[src]")

	feedback_add_details("admin_verb","BST")

	// Load all skills as max for a bst
	for (var/singleton/skill/skill as anything in SSskills.all_skills)
		skill.on_spawn(bst, skill.maximum_level)

	return 1

/client/proc/bst_post_spawn(mob/living/carbon/human/bst/bst)
	playsound(bst, SFX_SPARKS, 100, TRUE, extrarange = SHORT_RANGE_SOUND_EXTRARANGE)
	playsound(bst, SFX_SPARKS, 100, TRUE, extrarange = SHORT_RANGE_SOUND_EXTRARANGE)
	playsound(bst, SFX_SPARKS, 100, TRUE, extrarange = SHORT_RANGE_SOUND_EXTRARANGE)
	bst.anchored = FALSE

/mob/living/carbon/human/bst
	universal_understand = 1
	status_flags = GODMODE|NOFALL

	/// The BST's original mob. Moved here from /datum/holder to support storytellers.
	var/datum/weakref/original_mob

/mob/living/carbon/human/bst/has_vision_cone()
	return FALSE

/mob/living/carbon/human/bst/Destroy(force)
	QDEL_NULL(original_mob)
	return ..()

/mob/living/carbon/human/bst/LateLogin()
	. = ..()
	if(client)
		RegisterSignal(client, COMSIG_CLIENT_DISCONNECT, PROC_REF(on_client_disconnect), override = TRUE)

/mob/living/carbon/human/bst/Logout()
	. = ..()
	var/mob/abstract/ghost/storyteller/storyteller = original_mob?.resolve()
	if(istype(storyteller))
		storyteller.queue_slot_release()

/mob/living/carbon/human/bst/proc/on_client_disconnect(client/disconnecting_client)
	SIGNAL_HANDLER
	if(disconnecting_client.mob != src)
		return

	var/mob/abstract/ghost/storyteller/storyteller = original_mob?.resolve()
	if(istype(storyteller))
		storyteller.begin_disconnect_grace()
	addtimer(CALLBACK(src, PROC_REF(despawn_after_disconnect)), 1 TICKS)

/mob/living/carbon/human/bst/proc/despawn_after_disconnect()
	if(!client)
		qdel(src)

/mob/living/carbon/human/bst/can_inject(var/mob/user, var/error_msg, var/target_zone)
	to_chat(user, SPAN_ALERT("The [src] disarms you before you can inject them."))
	user.drop_item()
	return 0

/mob/living/carbon/human/bst/binarycheck()
	return 1

/mob/living/carbon/human/bst/proc/suicide()
	if(key && species.name != SPECIES_HUMAN)
		switch(species.name)
			if(SPECIES_TAJARA)
				bsc()
			if(SPECIES_IPC)
				bsb()
			if(SPECIES_DIONA)
				bsd()
			if(SPECIES_UNATHI)
				bsu()
			if(SPECIES_SKRELL)
				bss()
			if(SPECIES_VAURCA_WORKER)
				bsv()
		return

	src.custom_emote(VISIBLE_MESSAGE,"presses a button on their suit, followed by a polite bow.")
	playsound(src, SFX_SPARKS, 100, TRUE, extrarange = SHORT_RANGE_SOUND_EXTRARANGE)
	QDEL_IN(src, 10)
	animate(src, alpha = 0, time = 9, easing = QUAD_EASING)
	if(key)
		var/mob/origin = original_mob?.resolve()
		if(origin)
			client.transfer_key_to_mob(origin)
			original_mob = null
			origin.client?.init_verbs()
		else
			var/mob/abstract/ghost/observer/ghost = new(src, src)	//Transfer safety to observer spawning proc.
			ghost.key = key
			ghost.mind.name = "[ghost.key] BSTech"
			ghost.name = "[ghost.key] BSTech"
			ghost.real_name = "[ghost.key] BSTech"
			ghost.voice_name = "[ghost.key] BSTech"
			ghost.client.init_verbs()

/mob/living/carbon/human/bst/proc/bsc() //because we all have our unrealistic snowflakes right?
	if(set_species(SPECIES_TAJARA))
		h_style = "Tajaran Ears"
		name = "Bluespace Cat"
		voice_name = "Bluespace Cat"
		real_name = "Bluespace Cat"
		mind.name = "Bluespace Cat"
		if(GetIdCard())
			var/obj/item/card/id/id = GetIdCard()
			id.registered_name = "Bluespace Cat"
		gender = "female"
		regenerate_icons()
	else
		ghostize(0)
		key = null
		suicide()

/mob/living/carbon/human/bst/proc/bsb()
	if(set_species(SPECIES_IPC))
		h_style = "blue IPC screen"
		name = "Bluespace Bot"
		voice_name = "Bluespace Bot"
		real_name = "Bluespace Bot"
		mind.name = "Bluespace Bot"
		if(GetIdCard())
			var/obj/item/card/id/id = GetIdCard()
			id.registered_name = "Bluespace Bot"
		regenerate_icons()
	else
		ghostize(0)
		key = null
		suicide()

/mob/living/carbon/human/bst/proc/bsd()
	if(set_species(SPECIES_DIONA))
		name = "Bluespace Tree"
		voice_name = "Bluespace Tree"
		real_name = "Bluespace Tree"
		mind.name = "Bluespace Tree"
		if(GetIdCard())
			var/obj/item/card/id/id = GetIdCard()
			id.registered_name = "Bluespace Tree"
		regenerate_icons()
	else
		ghostize(0)
		key = null
		suicide()

/mob/living/carbon/human/bst/proc/bsu()
	if(set_species(SPECIES_UNATHI))
		h_style = "Unathi Horns"
		name = "Bluespace Lizard"
		voice_name = "Bluespace Lizard"
		real_name = "Bluespace Lizard"
		mind.name = "Bluespace Lizard"
		if(GetIdCard())
			var/obj/item/card/id/id = GetIdCard()
			id.registered_name = "Bluespace Lizard"
		regenerate_icons()
	else
		ghostize(0)
		key = null
		suicide()

/mob/living/carbon/human/bst/proc/bss()
	if(set_species(SPECIES_SKRELL))
		h_style = "Skrell Average Tentacles"
		name = "Bluespace Squid"
		voice_name = "Bluespace Squid"
		real_name = "Bluespace Squid"
		mind.name = "Bluespace Squid"
		if(GetIdCard())
			var/obj/item/card/id/id = GetIdCard()
			id.registered_name = "Bluespace Squid"
		gender = "female"
		regenerate_icons()
	else
		ghostize(0)
		key = null
		suicide()

/mob/living/carbon/human/bst/proc/bsv()
	if(set_species(SPECIES_VAURCA_WORKER))
		h_style = "Bald"
		name = "Bluespace Bug"
		voice_name = "Bluespace Bug"
		real_name = "Bluespace Bug"
		mind.name = "Bluespace Bug"
		if(GetIdCard())
			var/obj/item/card/id/id = GetIdCard()
			id.registered_name = "Bluespace Bug"
		regenerate_icons()
	else
		ghostize(0)
		key = null
		suicide()

/mob/living/carbon/human/bst/verb/antigrav()
	set name = "Toggle Falling"
	set desc = "Use bluespace technology to ignore gravity."
	set category = "BST"

	status_flags ^= NOFALL
	to_chat(src, SPAN_NOTICE("You will [status_flags & NOFALL ? "no longer fall" : "now fall normally"]."))

/mob/living/carbon/human/bst/verb/bstwalk()
	set name = "Toggle Incorporeal Movement"
	set desc = "Use bluespace technology to phase through solid matter and move quickly."
	set category = "BST"
	set popup_menu = 0

	if(!src.incorporeal_move)
		src.incorporeal_move = INCORPOREAL_BSTECH
		to_chat(src, SPAN_NOTICE("You will now phase through solid matter."))
	else
		src.incorporeal_move = INCORPOREAL_DISABLE
		to_chat(src, SPAN_NOTICE("You will no-longer phase through solid matter."))
	return

/mob/living/carbon/human/bst/verb/bstrecover()
	set name = "Restore Health"
	set desc = "Use bluespace to teleport in a fresh, healthy body."
	set category = "BST"
	set popup_menu = 0

	src.revive()

/mob/living/carbon/human/bst/verb/bstawake()
	set name = "Wake up"
	set desc = "This is a quick fix to the relogging sleep bug"
	set category = "BST"
	set popup_menu = 0

	src.sleeping = 0

/mob/living/carbon/human/bst/verb/bstquit()
	set name = "Teleport out"
	set desc = "Jump into bluespace and continue wherever you left off. Deletes the BSTech and returns to your original mob if you have one."
	set category = "BST"

	var/mob/origin = original_mob?.resolve()
	if(origin)
		if(origin.key)
			return

		client.transfer_key_to_mob(origin)
		original_mob = null
		origin.client?.init_verbs()
	suicide()

/mob/living/carbon/human/bst/verb/tgm()
	set name = "Toggle Godmode"
	set desc = "For when you want to be vulnerable."
	set category = "BST"

	status_flags ^= GODMODE
	to_chat(src, SPAN_NOTICE("God mode is now [status_flags & GODMODE ? "enabled" : "disabled"]"))

//Equipment. All should have canremove set to 0
//All items with a /bst need the attack_hand() proc overrided to stop people getting overpowered items.

//Bag o Holding
/obj/item/storage/backpack/holding/bst
	canremove = 0
	storage_slots = 56
	max_w_class = WEIGHT_CLASS_GIGANTIC

//Headset
/obj/item/radio/headset/ert/bst
	name = "bluespace technician's headset"
	desc = "A Bluespace Technician's headset. The letters 'BST' are stamped on the side."
	translate_binary = 1
	translate_hivenet = 1
	canremove = 0
	keyslot1 = new /obj/item/encryptionkey/binary
	keyslot2 = new /obj/item/encryptionkey/ert

/obj/item/radio/headset/ert/bst/attack_hand()
	if(!usr)
		return
	if(!istype(usr, /mob/living/carbon/human/bst))
		to_chat(usr, SPAN_ALERT("Your hand seems to go right through the [src]. It's like it doesn't exist."))
		return
	else
		..()

// overload this so we can force translate flags without the required keys
/obj/item/radio/headset/ert/bst/recalculateChannels(var/setDescription = 0)
	..(setDescription)
	translate_binary = 1
	translate_hivenet = 1

//Clothes
/obj/item/clothing/under/rank/centcom_officer/bst
	name = "bluespace technician's uniform"
	desc = "A Bluespace Technician's Uniform. There is a logo on the sleeve that reads 'BST'."
	has_sensor = 0
	sensor_mode = 0
	canremove = 0
	siemens_coefficient = 0
	cold_protection = FULL_BODY
	heat_protection = FULL_BODY

/obj/item/clothing/under/rank/centcom_officer/bst/attack_hand()
	if(!usr)
		return
	if(!istype(usr, /mob/living/carbon/human/bst))
		to_chat(usr, SPAN_ALERT("Your hand seems to go right through the [src]. It's like it doesn't exist."))
		return
	else
		..()

//Gloves
/obj/item/clothing/gloves/swat/bst
	name = "bluespace technician's gloves"
	desc = "A pair of modified gloves. The letters 'BST' are stamped on the side."
	siemens_coefficient = 0
	permeability_coefficient = 0
	canremove = 0

/obj/item/clothing/gloves/swat/bst/attack_hand()
	if(!usr)
		return
	if(!istype(usr, /mob/living/carbon/human/bst))
		to_chat(usr, SPAN_ALERT("Your hand seems to go right through the [src]. It's like it doesn't exist."))
		return
	else
		..()

//Sunglasses
/obj/item/clothing/glasses/sunglasses/bst
	name = "bluespace technician's glasses"
	desc = "A pair of modified sunglasses. The word 'BST' is stamped on the side."
	vision_flags = (SEE_TURFS|SEE_OBJS|SEE_MOBS)
	lighting_cutoff = LIGHTING_CUTOFF_VERY_HIGH
	canremove = 0
	flash_protection = FLASH_PROTECTION_MAJOR

/obj/item/clothing/glasses/sunglasses/bst/verb/toggle_xray(mode in list("X-Ray without Lighting", "X-Ray with Lighting", "Darkvision", "Normal vision"))
	set name = "Change Vision Mode"
	set desc = "Changes your glasses' vision mode."
	set category = "BST"
	set src in usr

	switch (mode)
		if ("X-Ray without Lighting")
			vision_flags = SEE_TURFS|SEE_OBJS|SEE_MOBS|SEE_SELF
			lighting_cutoff = LIGHTING_CUTOFF_FULLBRIGHT
		if ("X-Ray with Lighting")
			vision_flags = SEE_TURFS|SEE_OBJS|SEE_MOBS|SEE_SELF
			lighting_cutoff = LIGHTING_CUTOFF_VISIBLE
		if ("Darkvision")
			vision_flags = SEE_SELF
			lighting_cutoff = LIGHTING_CUTOFF_VERY_HIGH
		if ("Normal vision")
			vision_flags = 0
			lighting_cutoff = LIGHTING_CUTOFF_VISIBLE

	to_chat(usr, SPAN_NOTICE("\The [src]'s vision mode is now <b>[mode]</b>."))

/obj/item/clothing/glasses/sunglasses/bst/attack_hand()
	if(!usr)
		return
	if(!istype(usr, /mob/living/carbon/human/bst))
		to_chat(usr, SPAN_ALERT("Your hand seems to go right through the [src]. It's like it doesn't exist."))
		return
	else
		..()

//Shoes
/obj/item/clothing/shoes/sneakers/black/bst
	name = "bluespace technician's shoes"
	desc = "A pair of black shoes with extra grip. The letters 'BST' are stamped on the side."
	icon_state = "black"
	item_flags = ITEM_FLAG_NO_SLIP
	canremove = 0

/obj/item/clothing/shoes/sneakers/black/bst/attack_hand()
	if(!usr)
		return
	if(!istype(usr, /mob/living/carbon/human/bst))
		to_chat(usr, SPAN_ALERT("Your hand seems to go right through the [src]. It's like it doesn't exist."))
		return
	else
		..()

	return 1 //Because Bluespace

/obj/item/clothing/head/beret/centcom/officer/bst
	name = "bluespace technician's beret"
	desc = "A Bluespace Technician's beret. The letters 'BST' are stamped on the side."
	siemens_coefficient = 0
	permeability_coefficient = 0
	canremove = 0

/obj/item/clothing/head/beret/centcom/officer/bst/attack_hand()
	if(!usr)
		return
	if(!istype(usr, /mob/living/carbon/human/bst))
		to_chat(usr, SPAN_ALERT("Your hand seems to go right through the [src]. It's like it doesn't exist."))
		return
	else
		..()

//ID
/obj/item/card/id/bst
	icon_state = "centcom"
	desc = "An ID straight from Central Command. This one looks highly classified."

/obj/item/card/id/bst/Initialize(mapload)
	. = ..()
	access = get_all_accesses() + get_all_centcom_access() + get_all_syndicate_access()

/obj/item/card/id/bst/verb/swap_access()
	set name = "Change ID Access"
	set desc = "Change your ID access to one of various jobs."
	set category = "BST"
	set src in usr

	var/list/possible_access = list()
	possible_access["== Default BSTech =="] = get_all_accesses() + get_all_centcom_access() + get_all_syndicate_access()
	for(var/job in subtypesof(/datum/job))
		var/datum/job/J = new job
		possible_access[J.title] = J.job_access
	var/chosen_access = input(usr, "Which access do you want your ID to have?", "ID Access") as null|anything in possible_access
	if(!chosen_access)
		return
	to_chat(usr, SPAN_WARNING("Your ID now has the access of \a [chosen_access]."))
	access = possible_access[chosen_access]

/obj/item/card/id/bst/attack_hand(mob/user)
	if(!istype(user, /mob/living/carbon/human/bst))
		to_chat(user, SPAN_ALERT("Your hand seems to go right through \the [src]. It's like it doesn't exist."))
		return
	else
		..()

/mob/living/carbon/human/bst/restrained()
	return 0

/mob/living/carbon/human/bst/vv_edit_var(var_name, var_value)
	if(var_name == NAMEOF(src, original_mob))
		return FALSE
	return ..()
