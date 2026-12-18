/obj/structure/machinery/vending/fitness
	name = "fitness equipment dispenser"
	desc = "A dispenser for dumbbells and barbells. Return weights after use."
	icon_state = /obj/structure/machinery/vending/actor::icon_state
	icon_vend = /obj/structure/machinery/vending/actor::icon_vend
	light_mask = /obj/structure/machinery/vending/actor::light_mask
	light_color = /obj/structure/machinery/vending/actor::light_color
	vend_id = "fitness"
	vend_to_hands = FALSE
	restock_items = TRUE
	random_itemcount = FALSE
	products = list(
		/obj/item/gym_dumbbell = 2,
		/obj/item/gym_dumbbell/twenty = 2,
		/obj/item/gym_dumbbell/barbell = 2,
		/obj/item/gym_dumbbell/barbell/sixty = 2,
		/obj/item/gym_dumbbell/barbell/eighty = 2,
		/obj/item/gym_dumbbell/barbell/hundred = 2,
		/obj/item/gym_dumbbell/barbell/hundredforty = 2,
		/obj/item/gym_dumbbell/barbell/hundredeighty = 2,
		/obj/item/gym_dumbbell/barbell/twohundred = 2,
		/obj/item/gym_dumbbell/barbell/twohundredtwenty = 2,
		/obj/item/gym_dumbbell/barbell/twohundredforty = 2,
		/obj/item/gym_dumbbell/barbell/twohundredsixty = 2,
		/obj/item/gym_dumbbell/barbell/threehundred = 2,
	)

/obj/item/vending_refill/fitness
	name = "fitness equipment resupply canister"
	vend_id = "fitness"
	charges = 26
