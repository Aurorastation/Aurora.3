/**
 *	Dinnerware vendor
 *	Plastic utensil vendor
 *	Metal utensil vendor
 *	Glasses vendor
 */

/obj/structure/machinery/vending/dinnerware
	name = "\improper Dinnerware vendor"
	desc = "A kitchen and restaurant equipment vendor."
	persistent_stock = TRUE
	product_ads = "Mm, food stuffs!;Food and food accessories.;Get your plates!;You like forks?;I like forks.;Woo, utensils.;You don't really need these..."
	icon_state = "dinnerware"
	icon_vend = "dinnerware-vend"
	light_mask = "dinnerware-lightmask"
	vend_id = "cutlery"
	products = list(
		/obj/item/material/kitchen/utensil/fork = 10,
		/obj/item/material/kitchen/utensil/knife = 10,
		/obj/item/material/kitchen/utensil/spoon = 10,
		/obj/item/material/kitchen/utensil/fork/chopsticks = 10,
		/obj/item/material/knife = 6,
		/obj/item/material/hatchet/butch = 6,
		/obj/item/reagent_containers/food/drinks/drinkingglass = 20,
		/obj/item/reagent_containers/food/drinks/drinkingglass/newglass/carafe = 10,
		/obj/item/reagent_containers/glass/beaker/pitcher = 10,
		/obj/item/reagent_containers/food/drinks/drinkingglass/newglass/coffeecup = 10,
		/obj/item/reagent_containers/food/drinks/takeaway_cup_idris = 10,
		/obj/item/clothing/accessory/apron/chef = 6,
		/obj/item/clothing/suit/chef_jacket = 6,
		/obj/item/material/kitchen/rollingpin = 6,
		/obj/item/reagent_containers/cooking_container/oven = 6,
		/obj/item/reagent_containers/cooking_container/fryer = 6,
		/obj/item/reagent_containers/cooking_container/skillet = 6,
		/obj/item/reagent_containers/cooking_container/saucepan = 6,
		/obj/item/reagent_containers/cooking_container/pot = 6,
		/obj/item/reagent_containers/cooking_container/board = 6,
		/obj/item/reagent_containers/cooking_container/board/bowl = 6,
		/obj/item/reagent_containers/ladle = 6,
		/obj/item/storage/toolbox/lunchbox/nt = 6,
		/obj/item/storage/toolbox/lunchbox/idris = 6,
		/obj/item/reagent_containers/bowl/takeout_box = 12,
		/obj/item/reagent_containers/glass/rag = 6,
		/obj/item/evidencebag/plasticbag = 12,
		/obj/item/tray = 8,
		/obj/item/tray/tea = 8,
		/obj/item/tray/plate = 12,
		/obj/item/reagent_containers/bowl = 12,
		/obj/item/reagent_containers/bowl/plate = 12,
		/obj/item/reagent_containers/bowl/gravy_boat = 12,
		/obj/item/reagent_containers/glass/bottle/syrup = 8,
	)
	contraband = list(
		/obj/item/storage/toolbox/lunchbox/syndicate = 2
	)
	premium = list(
		/obj/item/storage/toolbox/lunchbox/scc/filled = 2,
	)
	restock_items = TRUE
	random_itemcount = 0
	light_color = COLOR_STEEL

/obj/structure/machinery/vending/dinnerware/plastic
	name = "\improper plastic utensil vendor"
	desc = "A utensil vendor for the galley and the mess."
	products = list(
		/obj/item/material/kitchen/utensil/fork/plastic = 10,
		/obj/item/material/kitchen/utensil/spoon/plastic = 10,
		/obj/item/material/kitchen/utensil/knife/plastic = 10,
		/obj/item/material/kitchen/utensil/fork/chopsticks/bamboo = 10,
		/obj/item/reagent_containers/food/drinks/drinkingglass = 20,
		/obj/item/reagent_containers/food/drinks/drinkingglass/newglass/carafe = 10,
		/obj/item/reagent_containers/glass/beaker/pitcher = 10,
		/obj/item/reagent_containers/food/drinks/drinkingglass/newglass/coffeecup = 10,
		/obj/item/reagent_containers/food/drinks/takeaway_cup_idris = 20,
	)

/obj/structure/machinery/vending/dinnerware/metal
	name = "\improper metal utensil vendor"
	desc = "An upscale utensil vendor for the galley and the mess."
	products = list(
		/obj/item/material/kitchen/utensil/fork = 10,
		/obj/item/material/kitchen/utensil/spoon = 10,
		/obj/item/material/kitchen/utensil/knife = 10,
		/obj/item/material/kitchen/utensil/fork/chopsticks = 10,
		/obj/item/reagent_containers/food/drinks/drinkingglass = 20,
		/obj/item/reagent_containers/food/drinks/drinkingglass/newglass/carafe = 10,
		/obj/item/reagent_containers/glass/beaker/pitcher = 10,
		/obj/item/reagent_containers/food/drinks/drinkingglass/newglass/coffeecup = 10,
		/obj/item/reagent_containers/food/drinks/takeaway_cup_idris = 20,
	)

/obj/structure/machinery/vending/dinnerware/bar
	name = "\improper glasses vendor"
	desc = "A bar vendor for dispensing various glasses and cups."
	products = list(
		/obj/item/reagent_containers/glass/beaker/pitcher = 10,
		/obj/item/reagent_containers/food/drinks/drinkingglass = 40,
		/obj/item/reagent_containers/food/drinks/drinkingglass/newglass/carafe = 20,
		/obj/item/reagent_containers/food/drinks/drinkingglass/newglass/coffeecup = 20,
		/obj/item/reagent_containers/food/drinks/takeaway_cup_idris = 20,
		/obj/item/reagent_containers/food/drinks/drinkingglass/newglass/pint = 20,
		/obj/item/reagent_containers/food/drinks/drinkingglass/newglass/square = 20,
		/obj/item/reagent_containers/food/drinks/drinkingglass/newglass/mug = 20,
		/obj/item/reagent_containers/food/drinks/drinkingglass/newglass/shake = 20,
		/obj/item/reagent_containers/food/drinks/drinkingglass/newglass/goblet = 20,
		/obj/item/reagent_containers/food/drinks/drinkingglass/newglass/wine = 20,
		/obj/item/reagent_containers/food/drinks/drinkingglass/newglass/flute = 20,
		/obj/item/reagent_containers/food/drinks/drinkingglass/newglass/cognac = 20,
		/obj/item/reagent_containers/food/drinks/drinkingglass/newglass/rocks = 20,
		/obj/item/reagent_containers/food/drinks/drinkingglass/newglass/cocktail = 20,
		/obj/item/reagent_containers/food/drinks/drinkingglass/newglass/shot = 20,
		/obj/item/reagent_containers/food/drinks/drinkingglass/newglass/coffeecup/teacup = 20,
		/obj/item/reagent_containers/food/drinks/flask/barflask = 6,
		/obj/item/reagent_containers/food/drinks/flask/vacuumflask = 6,
		/obj/item/material/kitchen/utensil/fork = 10,
		/obj/item/material/kitchen/utensil/knife = 10,
		/obj/item/material/kitchen/utensil/spoon = 10,
		/obj/item/tray = 12,
		/obj/item/tray/tea = 12,
	)

/obj/item/vending_refill/cutlery
	name = "cutlery resupply canister"
	vend_id = "cutlery"
	charges = 50
