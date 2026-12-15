/// Portable composite barricades can only be folded when fully repaired.
/obj/item/stack/folding_barricade
	name = "folding barricade"
	desc = "A compact composite barricade that unfolds into a freestanding protective panel."
	singular_name = "folding barricade"
	max_amount = 3
	stacktype = /obj/item/stack/folding_barricade
	icon = 'icons/obj/barricade_stacks.dmi'
	icon_state = "folding-1"
	item_state = "folding"
	w_class = WEIGHT_CLASS_HUGE
	slot_flags = SLOT_BACK | SLOT_S_STORE
	contained_sprite = TRUE
	matter = list(MATERIAL_PLASTEEL = SHEET_MATERIAL_AMOUNT * 4)

/obj/item/stack/folding_barricade/full
	amount = 3

/obj/item/stack/folding_barricade/update_icon()
	. = ..()
	icon_state = "folding-[clamp(amount, 1, max_amount)]"

/obj/item/stack/folding_barricade/assembly_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Use this in your active hand to deploy it on the edge of the tile you are facing."

/obj/item/stack/folding_barricade/attack_self(mob/user)
	add_fingerprint(user)
	return deploy_barricade(user, /obj/structure/barricade/deployable, 1, 1 SECOND, 'sound/items/wrench.ogg')

/obj/structure/barricade/deployable
	parent_type = /obj/structure/barricade/panel
	name = "portable composite barricade"
	desc = "A freestanding composite barricade with pushplates that allow it to fold into a portable package."
	icon = 'icons/obj/structure/barricade/folding.dmi'
	icon_state = "folding_0"
	barricade_type = "folding"
	maxhealth = 350
	armor = list(
		MELEE = 35,
		BULLET = ARMOR_BALLISTIC_PISTOL,
		LASER = ARMOR_LASER_KEVLAR,
		ENERGY = 30,
		BOMB = 25,
		BIO = ARMOR_BIO_SHIELDED,
		FIRE = 100
	)
	coverage = 85
	material = MATERIAL_PLASTEEL
	stack_type = /obj/item/stack/material/plasteel
	stack_amount = 4
	hitsound = 'sound/effects/metalhit.ogg'
	can_wire = FALSE
	climbable = FALSE
	has_anchor_bolts = FALSE

/obj/structure/barricade/deployable/disassembly_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Drag the barricade onto yourself or use a crowbar to fold it up once it is fully repaired."

/obj/structure/barricade/deployable/proc/can_fold(mob/user)
	if(health < maxhealth)
		balloon_alert(user, "needs repairs")
		return FALSE
	return TRUE

/obj/structure/barricade/deployable/mouse_drop_dragged(atom/over, mob/user, src_location, over_location, params)
	if(over != user)
		return ..()
	if(!ishuman(user) || use_check(user) || !Adjacent(user) || busy)
		return FALSE
	if(!can_fold(user))
		return TRUE
	busy = TRUE
	balloon_alert_to_viewers("folding...")
	var/success = do_after(user, 3 SECONDS, src, DO_REPAIR_CONSTRUCT)
	busy = FALSE
	if(success && !QDELETED(src) && Adjacent(user))
		collapse(user)
	return TRUE

/obj/structure/barricade/deployable/crowbar_act(mob/living/user, obj/item/tool)
	if(busy || !can_fold(user))
		return TRUE
	busy = TRUE
	balloon_alert_to_viewers("folding...")
	var/success = tool.use_tool(src, user, 1.5 SECONDS, volume = 40)
	busy = FALSE
	if(success && !QDELETED(src))
		collapse(user)
	return TRUE

/obj/structure/barricade/deployable/proc/collapse(mob/user)
	if(QDELETED(src) || !can_fold(user))
		return FALSE
	var/obj/item/stack/folding_barricade/packed = new(get_turf(src))
	transfer_fingerprints_to(packed)
	packed.add_fingerprint(user)
	var/obj/item/stack/folding_barricade/held = user.get_active_hand()
	if(!istype(held) || !packed.transfer_to(held))
		held = user.get_inactive_hand()
		if(!istype(held) || !packed.transfer_to(held))
			user.put_in_hands(packed)
	playsound(src, 'sound/items/wrench.ogg', 40, TRUE)
	density = FALSE
	qdel(src)
	return TRUE
