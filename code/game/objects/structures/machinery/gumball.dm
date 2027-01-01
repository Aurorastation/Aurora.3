/obj/structure/machinery/gumballmachine
	name = "gumball machine"
	desc = "A lithe device with a glass globe on top, which can be operated to dispense various candies."
	icon = 'icons/obj/vending.dmi'
	icon_state = "gumball_100"
	anchored = 1
	density = 1
	idle_power_usage = 10
	var/typeofcandy = "gumballs"
	var/initialicon = "gumball"
	var/amountleft = 20
	var/vendingtype = /obj/item/clothing/mask/chewable/candy/gum
	var/gumprice = 0.25
	var/on = 1
	var/broken = 0

/obj/structure/machinery/gumballmachine/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "\The [src] costs [gumprice] credits to use."


/obj/structure/machinery/gumballmachine/Initialize()
	. = ..()


/obj/structure/machinery/gumballmachine/process()
	if(broken)
		return
	else

		update_power()

		update_icon()

/obj/structure/machinery/gumballmachine/update_icon()
	switch(amountleft)
		if(20)
			icon_state = "[initialicon]_100"
			desc = "A colorful [typeofcandy] machine. It is full!"
		if(15)
			icon_state = "[initialicon]_75"
			desc = "A colorful [typeofcandy] machine. Some candy is missing."
		if(10)
			icon_state = "[initialicon]_50"
			desc = "A colorful [typeofcandy] machine. It's half full!"
		if(5)
			icon_state = "[initialicon]_25"
			desc = "A colorful [typeofcandy] machine. There are a few candies left."
		if(0)
			icon_state = "[initialicon]_empty"
			desc = "A colorful [typeofcandy] machine. It's empty!"

/obj/structure/machinery/gumballmachine/proc/update_power()
	if(stat & (BROKEN|NOPOWER|EMPED))
		on = 0
	else
		on = 1


/obj/structure/machinery/gumballmachine/attackby(obj/item/attacking_item, mob/user)
	if (istype(attacking_item, /obj/item/currency))
		var/obj/item/currency/C = attacking_item
		if(!accepts_currency(C))
			to_chat(user, SPAN_WARNING("This machine does not accept [C.name]."))
			return TRUE
		if(!on)
			to_chat(user, SPAN_WARNING("\The [src] has no power!"))
			return TRUE
		if(amountleft <= 0)
			to_chat(user, SPAN_WARNING("There's no more [typeofcandy] left!"))
			return TRUE
		var/credit_value = C.get_credit_value()
		if(credit_value < gumprice)
			to_chat(user, SPAN_WARNING("You don't think this is enough to buy what you want from this."))
			return TRUE
		else
			visible_message(SPAN_INFO("\The [visual_actor(user)] inserts a bill into \the [src]."), visible_message_flags = LOCAL_MESSAGE)
			var/changeleftover = credit_value - gumprice
			user.drop_from_inventory(C,get_turf(src))
			buygumball()

			if(changeleftover)
				C.spawn_change(changeleftover, src.loc, user)
			qdel(C)
	if(istype(attacking_item, /obj/item) && user.a_intent == I_HURT && !istype(attacking_item, /obj/item/currency))
		if(broken)
			return
		if(prob(25))
			smashgumball()
		else
			visible_message(SPAN_WARNING("\The [visual_actor(user)] bash's \the [src] with \the [attacking_item]."), visible_message_flags = LOCAL_MESSAGE)
		return TRUE



/obj/structure/machinery/gumballmachine/proc/buygumball()
	playsound(src.loc, 'sound/items/drumroll.ogg', 50, 0, -4)
	new vendingtype(src.loc, 1)
	amountleft -= 1

/obj/structure/machinery/gumballmachine/proc/smashgumball()
	icon_state = "[initialicon]_broken"
	playsound(get_turf(src), SFX_BREAK_GLASS, 75, 1)
	if(amountleft)
		var/amountleftinside = amountleft
		for(var/i = 1; i<=amountleftinside; i++)
			new vendingtype(src.loc)
		src.visible_message("\The [src] shatters and [typeofcandy] fall out on the floor.", blind_message = "You hear glass shatter!", visible_message_flags = LOCAL_MESSAGE)
	stat |= BROKEN
	anchored = FALSE
	broken = TRUE
	amountleft = FALSE

/obj/structure/machinery/gumballmachine/sucker
	name = "sucker machine"

	icon_state = "sucker_100"
	typeofcandy = "sucker"
	initialicon = "sucker"
	amountleft = 25
	vendingtype = /obj/item/clothing/mask/chewable/candy/lolli
	gumprice = 0.50
