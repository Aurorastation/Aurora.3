/obj/item/organ/internal/machine/access_port
	name = "universal access port"
	desc = "A slot built into nearly all synthetics for universal access to information such as diagnostics or internal processes."
	icon = 'icons/obj/organs/ipc_organs.dmi'
	icon_state = "ipc_port"
	organ_tag = BP_ACCESS_PORT
	parent_organ = BP_HEAD

	action_button_name = "Extend or Retract Cable"

	max_damage = 30
	relative_size = 15

	/// Our access cable, which can be extended to connect into things.
	var/obj/item/access_cable/access_cable = /obj/item/access_cable/synthetic
	/// The internal port. This is where things get connected to to retrieve information or do effects.
	var/obj/item/internal_port

/obj/item/organ/internal/machine/access_port/Initialize()
	. = ..()
	access_cable = new access_cable(src, src, owner)
	RegisterSignal(access_cable, COMSIG_QDELETING, PROC_REF(clear_cable))
	add_verb(owner, /mob/living/carbon/human/proc/access_cable)

/obj/item/organ/internal/machine/access_port/Destroy()
	QDEL_NULL(access_cable)
	QDEL_NULL(internal_port)
	return ..()

/obj/item/organ/internal/machine/access_port/replaced(mob/living/carbon/human/target, obj/item/organ/external/affected)
	. = ..()
	add_verb(owner, /mob/living/carbon/human/proc/access_cable)

/obj/item/organ/internal/machine/access_port/removed(mob/living/carbon/human/target, mob/living/user)
	access_cable?.end_cable_chat()
	remove_verb(owner, /mob/living/carbon/human/proc/access_cable)
	. = ..()

/obj/item/organ/internal/machine/access_port/attack_self(mob/user)
	. = ..()
	if(user.stat == DEAD)
		return

	if(user.incapacitated(INCAPACITATION_KNOCKOUT|INCAPACITATION_STUNNED))
		return

	if(!access_cable)
		to_chat(user, SPAN_WARNING("You don't have an access cable anymore!"))
		return

	// it's an organ, should never be not human type
	var/mob/living/carbon/human/synth = user
	if(synth.get_active_hand())
		to_chat(synth, SPAN_WARNING("You need a free hand to retrieve your universal access cable!"))
		return

	if(access_cable.loc != src)
		// not sure how NOT having a target and being here would work, but it's a fallback just in case things bug out
		if(access_cable.target)
			visible_message(SPAN_NOTICE("[owner] disconnects their [access_cable] from \the [access_cable.target]."), visible_message_flags = LOCAL_MESSAGE)
			access_cable.target.remove_cable(access_cable)
		access_cable.clear_cable_full()
		access_cable.forceMove(src)
		return

	if(get_integrity() < 75)
		to_chat(user, SPAN_WARNING("You struggle to pry the cable out of the damaged port..."))
		if(!do_after(user, 2 SECONDS))
			return

	synth.visible_message(SPAN_NOTICE("[synth] extends their universal access cable from their neck."), SPAN_NOTICE("You retrieve your universal access cable from your neck."))
	synth.put_in_active_hand(access_cable)

/**
 * This proc is called whenever anything is inserted into the internal port.
 */
/obj/item/organ/internal/machine/access_port/proc/insert_item(obj/item/jack)
	SIGNAL_HANDLER
	if(internal_port)
		crash_with("Insert_item with [jack] on access port called with [internal_port] of [owner] already present!")
		return FALSE

	internal_port = jack
	jack.forceMove(src)
	RegisterSignal(internal_port, COMSIG_QDELETING, PROC_REF(clear_port))
	to_chat(owner, SPAN_MACHINE_WARNING("Internal firewall notice: [internal_port] inserted into [src]."))
	return TRUE

/**
 * This proc is called whenever the access cable is, for some reason, qdeleted (like with an explosion).
 */
/obj/item/organ/internal/machine/access_port/proc/clear_cable()
	SIGNAL_HANDLER
	if(!access_cable)
		return

	UnregisterSignal(access_cable, COMSIG_QDELETING)
	access_cable = null
	to_chat(owner, SPAN_WARNING("You lose contact with your access cable!"))

/**
 * This proc is called whenever the internal access port is emptied of whatever was in there previously.
 */
/obj/item/organ/internal/machine/access_port/proc/clear_port()
	if(!internal_port)
		return

	if(istype(internal_port, /obj/item/access_cable))
		var/obj/item/access_cable/ejected_cable = internal_port
		ejected_cable.end_cable_chat()
		ejected_cable.target = null

	UnregisterSignal(internal_port, COMSIG_QDELETING)
	internal_port = null

/obj/item/organ/internal/machine/access_port/insert_cable(obj/item/access_cable/cable, mob/user)
	. = ..()
	if (!insert_item(cable))
		return

	cable.create_cable(owner)

/obj/item/organ/internal/machine/access_port/remove_cable(obj/item/access_cable/cable)
	. = ..()
	if(internal_port == cable)
		clear_port()

/obj/item/organ/internal/machine/access_port/proc/diagnostics_firewall_enabled()
	var/obj/item/organ/internal/machine/posibrain/posibrain = owner?.internal_organs_by_name?[BP_BRAIN]
	return istype(posibrain) && posibrain.firewall

/obj/item/organ/internal/machine/access_port/cable_interact(obj/item/access_cable/cable, mob/user)
	var/obj/item/organ/internal/machine/internal_diagnostics/diagnostics_unit = owner?.internal_organs_by_name?[BP_DIAGNOSTICS_SUITE]
	if(!diagnostics_unit)
		to_chat(user, SPAN_WARNING("There is no diagnostics unit!"))
		return

	if(diagnostics_firewall_enabled() && !user.stat)
		to_chat(user, SPAN_MACHINE_WARNING("Firewall block detected. Aborting."))
		to_chat(owner, SPAN_MACHINE_WARNING("Your firewall has blocked an unrecognized access attempt."))
		return

	if(cable?.get_cable_peer(user) == owner)
		diagnostics_unit.open_diagnostics(user, cable)
	else
		diagnostics_unit.open_diagnostics(user)

/obj/item/access_cable
	name = "external access cable"
	desc = "A cable with universal access pins at its end. This is meant for jacking into synthetics to access their data."
	icon = 'icons/obj/organs/ipc_organs.dmi'
	icon_state = "cable"
	pickup_sound = 'sound/species/synthetic/access_cable_out.ogg'
	w_class = WEIGHT_CLASS_NO_CONTAINER

	/// Where this cable is extending from.
	var/obj/source
	/// If the source is an object in another object (like an organ), then this is where we actually want the cable beam to extend from physically.
	var/atom/movable/beam_anchor
	/// Where this cable is attached to.
	var/obj/target
	/// The actual target of the /datum/beam coming from the cable.
	var/atom/movable/beam_target
	/// The beam connecting us to the source.
	var/datum/beam/cable
	/// The range this cable has. Past this range, it will disconnect.
	var/range = 3
	/// Endpoints of a person-to-person connection.
	var/mob/living/carbon/human/chat_sender
	var/mob/living/carbon/human/chat_receiver
	var/obj/item/organ/chat_socket
	/// Changes on disconnect to invalidate open message prompts and diagnostics.
	var/chat_connection = 0

/obj/item/access_cable/Initialize(mapload, atom/movable/cable_source, atom/movable/cable_beam_anchor)
	. = ..()
	if(!cable_source)
		log_debug("Access cable spawned without a source: [x] [y] [z]")
		qdel_self()
		return

	source = cable_source
	if(cable_beam_anchor)
		beam_anchor = cable_beam_anchor
	RegisterSignal(src, COMSIG_MOVABLE_MOVED, PROC_REF(check_retract_range), TRUE)

/obj/item/access_cable/Destroy()
	end_cable_chat()
	source = null
	target = null
	beam_anchor = null
	beam_target = null
	if(cable)
		cable.End()
		QDEL_NULL(cable)
	return ..()

/obj/item/access_cable/mechanics_hints()
	. = ..()
	. += "Use this on an IPC to connect through its universal access port."
	. += "For a non-IPC patient, target one of their prosthetic limbs or the body area containing a cybernetic service jack before using the cable on them."
	. += "A human needs a working EMSI jack or an assisted brain to use cable messaging or run cable diagnostics."
	. += "It can also connect directly to a detached prosthetic's service interface for component diagnostics."

/**
 * When the cable is actually taken out of an object and thus is shown in world.
 * The parameters here might be different from the source/target variables on the cable itself.
 * For example, the source of a synthetic access cable is the power port, although that's physically inside a human mob and so we can't draw a beam to it.
 * We have to draw a beam from the human in that case.
 */
/obj/item/access_cable/proc/create_cable(var/atom/new_target)
	clear_cable_visuals()
	beam_target = new_target
	RegisterSignal(beam_anchor ? beam_anchor : source, COMSIG_MOVABLE_MOVED, PROC_REF(check_retract_range), TRUE)
	RegisterSignal(beam_target, COMSIG_MOVABLE_MOVED, PROC_REF(check_retract_range), TRUE)
	var/atom/movable/origin = beam_anchor ? beam_anchor : source
	var/beam_datum_type = origin != beam_target && ismob(origin) && ismob(beam_target) ? /datum/beam/access_cable : /datum/beam
	cable = new beam_datum_type(origin, beam_target, beam_icon_state = "cable", time = -1, maxdistance = range + 1)
	cable.Start()

/obj/item/access_cable/dropped(mob/user)
	. = ..()
	clear_cable_visuals()
	create_cable(src)

/obj/item/access_cable/pickup(mob/user)
	. = ..()
	clear_cable_visuals()

/**
 * Signal handler.
 * If the cable moves beyond its range, automatically retract it.
 */
/obj/item/access_cable/proc/check_retract_range()
	SIGNAL_HANDLER
	if(chat_receiver && loc != target)
		end_cable_chat()
	if(source == loc)
		return

	if(get_dist(source, src) > range)
		retract()

/**
 * Automatically drop the cable and then retract it to the parent.
 */
/obj/item/access_cable/proc/retract(automatic = TRUE)
	if(automatic)
		visible_message(SPAN_NOTICE("\The [src] automatically retracts into \the [source]!"), visible_message_flags = LOCAL_MESSAGE)
	var/mob/holder = loc
	if(ismob(holder))
		holder.drop_from_inventory(src)
	forceMove(source)
	clear_cable_full()

/**
 * Retracts the cable back into the parent object.
 */
/obj/item/access_cable/proc/clear_cable_full()
	end_cable_chat()
	UnregisterSignal(beam_anchor ? beam_anchor : source, COMSIG_MOVABLE_MOVED)
	if(target)
		target.remove_cable(src)
	target = null
	clear_cable_visuals()

/**
 * Only clears the cable visuals (so, just the beam).
 */
/obj/item/access_cable/proc/clear_cable_visuals()
	if(beam_target)
		UnregisterSignal(beam_target, COMSIG_MOVABLE_MOVED)

	beam_target = null
	if(cable)
		cable.End()
		QDEL_NULL(cable)

/obj/item/access_cable/proc/target_interact(mob/user)
	if(!target || !user)
		return

	target.cable_interact(src, user)

/obj/item/access_cable/proc/has_worn_source(mob/living/carbon/human/user)
	var/obj/item/organ/internal/port = source
	if(QDELETED(user) || !istype(port) || QDELETED(port) || port.owner != user || port.loc != user || user.internal_organs_by_name[port.organ_tag] != port || port.is_broken())
		return FALSE

	var/obj/item/organ/internal/machine/access_port/ipc_port = port
	if(istype(ipc_port))
		return ipc_port.access_cable == src

	var/obj/item/organ/internal/augment/service_jack/jack = port
	return istype(jack) && jack.access_cable == src

/obj/item/access_cable/proc/start_cable_chat(mob/living/carbon/human/user, mob/living/carbon/human/patient)
	if(!has_worn_source(user) || user == patient || loc != target)
		return

	chat_sender = user
	chat_receiver = patient
	chat_socket = target
	if(!get_cable_peer(user))
		chat_sender = null
		chat_receiver = null
		chat_socket = null
		return

	RegisterSignals(chat_socket, list(COMSIG_MOVABLE_MOVED, COMSIG_QDELETING), PROC_REF(end_cable_chat))
	var/can_message = allows_peer_messages()
	for(var/mob/living/carbon/human/participant in list(chat_sender, chat_receiver))
		if(!participant.person_cable_links)
			participant.person_cable_links = list()
		participant.person_cable_links |= src
		participant.refresh_cable_verbs()

		var/abilities_hint = "You need a working EMSI jack or an assisted brain to use cable messaging or diagnostics."
		if(can_message)
			abilities_hint = "Use Check Cable Diagnostics or Send Cable Message under Abilities."
		else if(participant.has_neural_cable_interface())
			abilities_hint = "Use Check Cable Diagnostics under Abilities. The other person needs a working EMSI jack or an assisted brain to exchange messages."
		to_chat(participant, SPAN_MACHINE_VISION("Cable link established with [participant == user ? patient : user]. [abilities_hint]"))

/obj/item/access_cable/proc/end_cable_chat()
	SIGNAL_HANDLER
	if(!chat_receiver)
		return

	for(var/mob/living/carbon/human/participant in list(chat_sender, chat_receiver))
		participant.person_cable_links -= src
		if(!length(participant.person_cable_links))
			participant.person_cable_links = null
		participant.refresh_cable_verbs()

	UnregisterSignal(chat_socket, list(COMSIG_MOVABLE_MOVED, COMSIG_QDELETING))
	chat_sender = null
	chat_receiver = null
	chat_socket = null
	chat_connection++

/obj/item/access_cable/proc/get_cable_peer(mob/living/carbon/human/user)
	if(!chat_sender || !chat_receiver || QDELETED(chat_sender) || QDELETED(chat_receiver) || QDELETED(chat_socket) || target != chat_socket || loc != chat_socket)
		return

	if(!has_worn_source(chat_sender))
		return

	var/obj/item/organ/socket = chat_socket
	if(socket.owner != chat_receiver || socket.loc != chat_receiver)
		return
	if(istype(socket, /obj/item/organ/external))
		var/obj/item/organ/external/prosthetic = socket
		if(chat_receiver.get_organ(prosthetic.limb_name) != prosthetic || !BP_IS_ROBOTIC(prosthetic) || prosthetic.is_stump())
			return
	else if(!(socket in chat_receiver.internal_organs) || socket.is_broken())
		return

	var/turf/sender_turf = get_turf(chat_sender)
	var/turf/receiver_turf = get_turf(chat_receiver)
	if(!sender_turf || !receiver_turf || sender_turf.z != receiver_turf.z || get_dist(sender_turf, receiver_turf) > range)
		return

	if(user == chat_sender)
		return chat_receiver
	if(user == chat_receiver)
		return chat_sender

/** Exchanging messages requires a neural interface at both ends of the link. */
/obj/item/access_cable/proc/allows_peer_messages()
	return chat_sender?.has_neural_cable_interface() && chat_receiver?.has_neural_cable_interface()

/obj/item/access_cable/proc/peer_message_block_reason(mob/living/carbon/human/recipient)
	if(!QDELETED(recipient) && recipient.stat != DEAD)
		if(!allows_peer_messages())
			return "Each human needs a working EMSI jack or an assisted brain to exchange cable messages."
		if(isipc(recipient))
			var/obj/item/organ/internal/machine/posibrain/posibrain = recipient.internal_organs_by_name[BP_BRAIN]
			if(!istype(posibrain) || !posibrain.p2p_communication_allowed)
				return "[recipient.real_name]'s Virtual Communication ports are not open."
		if(recipient.client)
			return
	return "No one is responding on that cable link."

/obj/item/access_cable/proc/send_peer_message(mob/living/carbon/human/user)
	if(QDELETED(user) || user.incapacitated())
		return FALSE

	var/mob/living/carbon/human/recipient = get_cable_peer(user)
	var/block_reason = peer_message_block_reason(recipient)
	if(block_reason)
		to_chat(user, SPAN_MACHINE_WARNING(block_reason))
		return FALSE

	var/connection_id = chat_connection
	var/message = tgui_input_text(user, "Enter a peer-to-peer message to send to [recipient.real_name].", "Virtual Communication", max_length = MAX_MESSAGE_LEN)
	message = replace_characters(message, list("\n" = "#", "\t" = "#"))
	if(!message || QDELETED(user) || user.incapacitated())
		return FALSE

	if(QDELETED(src) || chat_connection != connection_id || get_cable_peer(user) != recipient)
		to_chat(user, SPAN_WARNING("Your cable link is no longer available."))
		return FALSE

	block_reason = peer_message_block_reason(recipient)
	if(block_reason)
		to_chat(user, SPAN_MACHINE_WARNING(block_reason))
		return FALSE

	log_say("[key_name(user)] sent a cable message to [key_name(recipient)]: [message]")
	var/p2p_message = "[SPAN_ITALIC("Virtual Communication, ")][SPAN_BOLD("[user.real_name] transmits: ")][SPAN_MACHINE_WARNING(message)]"
	to_chat(recipient, p2p_message)
	to_chat(user, p2p_message)
	return TRUE

/** The cable stored inside an EMSI jack does not occupy its incoming socket. */
/proc/get_plugged_access_cable(obj/socket)
	for(var/obj/item/access_cable/plug in socket)
		if(plug.target == socket)
			return plug

/obj/item/access_cable/proc/find_service_jack(mob/living/carbon/human/human, target_zone)
	for(var/obj/item/organ/internal/augment/service_jack/jack in human.internal_organs)
		if(jack.parent_organ == target_zone)
			return jack

/obj/item/access_cable/attack(mob/living/target_mob, mob/living/user, target_zone)
	if(ishuman(target_mob))
		var/mob/living/carbon/human/human = target_mob
		if(!isipc(human))
			var/obj/item/organ/external/prosthetic = human.get_organ(target_zone)
			if(!prosthetic || !BP_IS_ROBOTIC(prosthetic) || prosthetic.is_stump())
				prosthetic = null
			var/obj/item/organ/internal/augment/service_jack/service_jack = find_service_jack(human, target_zone)
			var/obj/item/organ/connection_socket = prosthetic ? prosthetic : service_jack
			if(!connection_socket)
				to_chat(user, SPAN_WARNING("[human] has no compatible prosthetic socket or cybernetic service jack in that area."))
				return
			if(connection_socket == service_jack && service_jack.is_broken())
				to_chat(user, SPAN_WARNING("[service_jack] is too damaged to accept a connection."))
				return
			if(connection_socket == source)
				to_chat(user, SPAN_WARNING("You can't plug a cable into its own jack."))
				return
			if(get_plugged_access_cable(connection_socket))
				to_chat(user, SPAN_WARNING("[connection_socket] already has an access cable connected."))
				return

			if(user != human)
				if(human.client && !human.incapacitated(INCAPACITATION_FORCELYING|INCAPACITATION_RESTRAINED|INCAPACITATION_BUCKLED_FULLY|INCAPACITATION_BUCKLED_PARTIALLY))
					var/request = tgui_alert(human, "[user] would like to connect to your [connection_socket]. Allow them?", "Cybernetic Access", list("Yes", "No"))
					if(request != "Yes")
						human.visible_message(SPAN_NOTICE("[human] pushes away [user]'s [src]."))
						return

				user.visible_message(SPAN_WARNING("[user] tries to connect \the [src] to [human]'s [connection_socket]..."))
				if(!do_mob(user, human, 2 SECONDS))
					return

				// Re-check the selected socket after the consent and connection delay.
				var/obj/item/organ/external/fresh_prosthetic = human.get_organ(target_zone)
				if(!fresh_prosthetic || !BP_IS_ROBOTIC(fresh_prosthetic) || fresh_prosthetic.is_stump())
					fresh_prosthetic = null
				var/obj/item/organ/internal/augment/service_jack/fresh_service_jack = find_service_jack(human, target_zone)
				var/obj/item/organ/fresh_socket = fresh_prosthetic ? fresh_prosthetic : fresh_service_jack
				if(!fresh_socket || fresh_socket != connection_socket || (fresh_socket == fresh_service_jack && fresh_service_jack.is_broken()))
					to_chat(user, SPAN_WARNING("[human] no longer has the same usable cybernetic connection in that area."))
					return
				if(loc != user || target)
					return
				if(get_plugged_access_cable(fresh_socket))
					to_chat(user, SPAN_WARNING("[fresh_socket] now has another access cable connected."))
					return
				connection_socket = fresh_socket
				user.visible_message(SPAN_WARNING("[user] connects \the [src] to [human]'s [connection_socket]."))
			else
				user.visible_message(SPAN_WARNING("[user] connects \the [src] to their [connection_socket]."), SPAN_WARNING("You connect \the [src] to your [connection_socket]."))

			connection_socket.insert_cable(src, user)
			create_cable(human)
			start_cable_chat(user, human)
			return

		var/obj/item/organ/internal/machine/access_port/access_port = human.internal_organs_by_name[BP_ACCESS_PORT]
		if(!access_port)
			to_chat(user, SPAN_WARNING("[human] does not have an access port!"))
			return

		if(access_port.access_cable == src)
			to_chat(user, SPAN_WARNING("You can't put your own cable into your own access port, as funny as it would be."))
			return

		if(access_port.is_broken())
			to_chat(user, SPAN_WARNING("[human]'s access port is completely broken! There's no way you can jack into it!"))
			return

		if(access_port.internal_port)
			to_chat(user, SPAN_WARNING("The access port is already occupied by [access_port.internal_port]!"))
			return

		if(user != human)
			if(human.client && !human.incapacitated(INCAPACITATION_FORCELYING|INCAPACITATION_RESTRAINED|INCAPACITATION_BUCKLED_FULLY|INCAPACITATION_BUCKLED_PARTIALLY))
				var/request = tgui_alert(human, "[user] would like to access your access port. Allow them?", "Access Port", list("Yes", "No"))
				if(request != "Yes")
					human.visible_message(SPAN_NOTICE("[human] pushes away [user]'s [src]."))
					return

			user.visible_message(SPAN_WARNING("[user] tries to jack \the [src] into [human]'s access port..."))
			if(!do_mob(user, human, 2 SECONDS))
				return
			// Re-check after the delay: port state may have changed during consent/wait window
			var/obj/item/organ/internal/machine/access_port/fresh_port = human.internal_organs_by_name[BP_ACCESS_PORT]
			if(!fresh_port || fresh_port != access_port || fresh_port.is_broken())
				to_chat(user, SPAN_WARNING("[human] no longer has the same usable access port."))
				return
			if(loc != user || target)
				return
			if(fresh_port.internal_port)
				to_chat(user, SPAN_WARNING("The access port is now occupied by [fresh_port.internal_port]!"))
				return
			access_port = fresh_port
			user.visible_message(SPAN_WARNING("[user] jacks \the [src] into [human]'s access port!"))

		else
			user.visible_message(SPAN_WARNING("[user] jacks \the [src] into their access port!"), SPAN_WARNING("You jack \the [src] into your access port!"))

		user.drop_from_inventory(src, get_turf(user))
		access_port.insert_cable(src, user)
		if(access_port.internal_port == src)
			start_cable_chat(user, human)
	else
		. = ..()

/obj/item/access_cable/synthetic
	name = "universal access cable"
	desc = "A cable with universal access pins at its end. This particular access cable comes with most synthetics' access ports for quick access to electronics, firewalls, or other synthetics' diagnostics systems."

/obj/item/access_cable/synthetic/mechanics_hints()
	. = ..()
	. += "To retract this cable into your port, [SPAN_NOTICE("activate it in-hand.")]"
	. += "After connecting to another person, both people can use [SPAN_NOTICE("Check Cable Diagnostics")] or [SPAN_NOTICE("Send Cable Message")] under Abilities."

/obj/item/access_cable/synthetic/attack_self(mob/user, modifiers)
	if(isipc(user))
		var/mob/living/carbon/human/synth = user
		var/obj/item/organ/internal/machine/access_port/access_port = synth.internal_organs_by_name[BP_ACCESS_PORT]
		if(!access_port)
			to_chat(synth, SPAN_WARNING("Where's your access port?!"))
			return ..()

		if(access_port.is_broken())
			to_chat(synth, SPAN_WARNING("Your access port is completely broken! It won't go in!"))
			return ..()

		if(access_port.get_integrity() <= IPC_INTEGRITY_THRESHOLD_MEDIUM)
			synth.visible_message(SPAN_WARNING("[synth] tries to jam [synth.get_pronoun("his")] access cable back into their access port..."), SPAN_WARNING("You try to jam your access cable back into your access port..."))
			if(!do_after(synth, 3 SECONDS))
				return ..()

		synth.visible_message(SPAN_NOTICE("[synth] retracts [synth.get_pronoun("his")] access cable back into their access port."), SPAN_NOTICE("You retract your access cable back into your access port."))
		synth.drop_from_inventory(src, get_turf(src))
		forceMove(access_port)
		clear_cable_full()
		playsound(user, 'sound/species/synthetic/access_cable_in.ogg', 50)

/obj/item/access_cable/emsi
	name = "EMSI access cable"
	desc = "A retractable cable for connecting an EMSI service jack to a compatible access port or prosthetic socket."

/obj/item/access_cable/emsi/mechanics_hints()
	. = ..()
	. += "Activate the cable in your hand or use your EMSI jack's action button to retract it."
	. += "After connecting to another person, both people can use [SPAN_NOTICE("Check Cable Diagnostics")] or [SPAN_NOTICE("Send Cable Message")] under Abilities."

/obj/item/access_cable/emsi/attack_self(mob/user, modifiers)
	var/obj/item/organ/internal/augment/service_jack/jack = source
	if(istype(jack) && jack.owner == user)
		jack.attack_self(user)

/mob/living/carbon/human/proc/access_cable()
	set name = "Access Cable"
	set category = "Object"

	if(!isipc(src))
		return

	var/obj/item/organ/internal/machine/access_port/access_port = internal_organs_by_name[BP_ACCESS_PORT]
	if(!access_port)
		to_chat(src, SPAN_WARNING("Where's your access port?!"))
		return

	if(access_port.is_broken())
		to_chat(src, SPAN_WARNING("Your access port's only feedback is crackling static and jumbled code!"))
		return

	var/obj/item/access_cable/access_cable = access_port.access_cable
	if(!access_cable)
		to_chat(src, SPAN_WARNING("Your access cable is missing!"))
		return

	if(!access_cable.target)
		to_chat(src, SPAN_WARNING("You need to connect your cable to something first!"))
		return

	if(istype(access_cable.target, /obj/item/organ/internal/machine/access_port) || access_cable.get_cable_peer(src))
		to_chat(src, SPAN_NOTICE("Use Check Cable Diagnostics under Abilities to scan the person connected to your cable."))
		return

	access_cable.target_interact(src)

/mob/living/carbon/human
	/// Incoming and outgoing person-to-person cable connections.
	var/list/person_cable_links

/mob/living/carbon/human/proc/has_neural_cable_interface()
	if(isipc(src))
		return TRUE

	for(var/obj/item/organ/internal/augment/service_jack/jack in internal_organs)
		if(!QDELETED(jack) && jack.owner == src && jack.loc == src && jack.is_usable() && !jack.is_broken())
			return TRUE

	var/obj/item/organ/internal/brain = internal_organs_by_name[BP_BRAIN]
	return !QDELETED(brain) && brain.owner == src && brain.loc == src && brain.robotic == ROBOTIC_ASSISTED && brain.is_usable() && !brain.is_broken()

/mob/living/carbon/human/proc/refresh_cable_verbs()
	var/diagnostics_verb = /mob/living/carbon/human/proc/check_cable_diagnostics
	var/message_verb = /mob/living/carbon/human/proc/send_cable_message
	var/list/cable_verbs = list(diagnostics_verb, message_verb)
	var/list/available_verbs = list()

	if(has_neural_cable_interface())
		for(var/obj/item/access_cable/connection as anything in person_cable_links)
			if(!connection.get_cable_peer(src))
				continue
			available_verbs |= diagnostics_verb
			if(connection.allows_peer_messages())
				available_verbs |= message_verb
				break

	var/list/new_verbs = available_verbs - verbs
	var/list/unavailable_verbs = (cable_verbs & verbs) - available_verbs
	if(length(new_verbs))
		add_verb(src, new_verbs)
	if(length(unavailable_verbs))
		remove_verb(src, unavailable_verbs)

/mob/living/carbon/human/proc/select_person_cable(title, messaging_only = FALSE)
	if(incapacitated())
		return

	var/list/connections = list()
	var/list/connection_ids = list()
	for(var/obj/item/access_cable/connection as anything in person_cable_links)
		var/mob/living/carbon/human/peer = connection.get_cable_peer(src)
		if(peer && (!messaging_only || connection.allows_peer_messages()))
			connections["[length(connections) + 1]. [peer] ([connection.target])"] = connection
			connection_ids[connection] = connection.chat_connection

	if(!length(connections))
		to_chat(src, SPAN_WARNING((messaging_only ? "You have no active cable link that supports messaging." : "You have no active cable link.")))
		return

	var/choice = connections[1]
	if(length(connections) > 1)
		choice = tgui_input_list(src, "Choose a cable link.", title, connections)
		if(!choice)
			return

	var/obj/item/access_cable/connection = connections[choice]
	if(QDELETED(src) || incapacitated())
		return
	if(QDELETED(connection) || connection.chat_connection != connection_ids[connection] || !connection.get_cable_peer(src))
		to_chat(src, SPAN_WARNING("Your cable link is no longer available."))
		return
	return connection

/mob/living/carbon/human/proc/check_cable_diagnostics()
	set name = "Check Cable Diagnostics"
	set category = "Abilities"

	if(!has_neural_cable_interface())
		to_chat(src, SPAN_WARNING("You need a working EMSI jack or an assisted brain to run cable diagnostics."))
		refresh_cable_verbs()
		return

	var/obj/item/access_cable/connection = select_person_cable("Cable Diagnostics")
	if(!connection)
		return

	var/mob/living/carbon/human/patient = connection.get_cable_peer(src)
	if(isipc(patient))
		var/obj/item/organ/internal/machine/access_port/port = patient.internal_organs_by_name[BP_ACCESS_PORT]
		if(port)
			port.cable_interact(connection, src)
		return

	var/datum/tgui_module/ipc_diagnostic/cable/diagnostic = new(src, patient, connection)
	diagnostic.ui_interact(src)

/mob/living/carbon/human/proc/send_cable_message()
	set name = "Send Cable Message"
	set category = "Abilities"

	var/obj/item/access_cable/connection = select_person_cable("Virtual Communication", messaging_only = TRUE)
	connection?.send_peer_message(src)
