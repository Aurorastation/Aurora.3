/**
 *	MREs
 *		Low Supply
 *	Ramen
 */

/obj/structure/machinery/vending/mredispenser
	name = "MRE dispenser"
	desc = "A vending machine filled with MRE's."
	persistent_stock = TRUE
	vend_id = "mre"
	icon_state = "mrevend"
	icon_deny = "mrevend-deny"
	icon_vend = "mrevend-vend"
	light_mask = "mrevend-lightmask"
	product_slogans = ";FOREIGN LEGION TESTED!, FOREIGN LEGION RECOMMENDED!, FOREIGN LEGION APPROVED!;YOU ARE NOT ALLOWED A JELLY DOUGHNUT!;YOU DON'T WANT TO DIE HUNGRY, SOLDIER!"
	product_ads = "Everything the body needs!;Now trans-fat free!;Vegan options are available.;Safe for all known species!"
	products = list(
		/obj/item/storage/box/fancy/mre = 2,
		/obj/item/storage/box/fancy/mre/menu2 = 2,
		/obj/item/storage/box/fancy/mre/menu3 = 2,
		/obj/item/storage/box/fancy/mre/menu4 = 2,
		/obj/item/storage/box/fancy/mre/menu5 = 2,
		/obj/item/storage/box/fancy/mre/menu6 = 2,
		/obj/item/storage/box/fancy/mre/menu7 = 2,
		/obj/item/storage/box/fancy/mre/menu8 = 2,
		/obj/item/storage/box/fancy/mre/menu9 = 10,
		/obj/item/storage/box/fancy/mre/menu10 = 10,
		/obj/item/storage/box/fancy/mre/menu12 = 5
	)
	prices = list(
		/obj/item/storage/box/fancy/mre = 12.00,
		/obj/item/storage/box/fancy/mre/menu2 = 12.00,
		/obj/item/storage/box/fancy/mre/menu3 = 12.00,
		/obj/item/storage/box/fancy/mre/menu4 = 12.00,
		/obj/item/storage/box/fancy/mre/menu5 = 12.00,
		/obj/item/storage/box/fancy/mre/menu6 = 12.00,
		/obj/item/storage/box/fancy/mre/menu7 = 12.00,
		/obj/item/storage/box/fancy/mre/menu8 = 12.00,
		/obj/item/storage/box/fancy/mre/menu9 = 12.00,
		/obj/item/storage/box/fancy/mre/menu10 = 12.00,
		/obj/item/storage/box/fancy/mre/menu12 = 12.00
	)
	contraband = list(
		/obj/item/storage/box/fancy/mre/menu11 = 5, // memes.
		/obj/item/reagent_containers/food/snacks/liquidfood = 5
	)
	vend_delay = 15
	idle_power_usage = 211 // Cold MREs...

/obj/structure/machinery/vending/mredispenser/low_supply
	products = list(
		/obj/item/storage/box/fancy/mre = 1,
		/obj/item/storage/box/fancy/mre/menu2 = 1,
		/obj/item/storage/box/fancy/mre/menu4 = 1,
		/obj/item/storage/box/fancy/mre/menu9 = 4,
		/obj/item/storage/box/fancy/mre/menu10 = 5,
		/obj/item/storage/box/fancy/mre/menu12 = 3
	)

/obj/structure/machinery/vending/mredispenser/free
	prices = list()

/obj/structure/machinery/vending/ramen
	name = "\improper ramen vendor"
	desc = "A generic brand vending machine capable of cooking tonkotsu ramen at the push of a button. Truly a pinnacle of human engineering!"
	persistent_stock = TRUE
	icon_state = "ramen"
	icon_vend = "ramen-vend"
	icon_deny = "ramen-deny"
	icon_screen = "ramen-screen"
	light_mask = "ramen-lightmask"
	product_slogans = "Irasshaimase!"
	vend_id = "ramen"
	products = list(
		/obj/item/reagent_containers/food/snacks/ramenbowl = 15,
		/obj/item/reagent_containers/food/snacks/aoyama_ramen = 15
	)
	prices = list(
		/obj/item/reagent_containers/food/snacks/ramenbowl = 7.00,
		/obj/item/reagent_containers/food/snacks/aoyama_ramen = 8.25
	)
	light_color = COLOR_GUNMETAL

/obj/structure/machinery/vending/quick_e_meals
	name = "\improper quick-e-meals vendor"
	desc = "Shelves of affordable microwave-ready meals by Orion and Getmore just waiting to be deployed into the battle against hunger!"
	persistent_stock = TRUE
	vend_id = "quick-meals"
	icon_state = "quick_e"
	icon_screen = "quick_e-screen"
	icon_vend = "quick_e-vend"
	icon_deny = "quick_e-deny"
	light_mask = "quick_e-lightmask"

	product_slogans = ";Good eats at low prices!;Quick meals in a variety of flavors!"
	idle_power_usage = 211
	light_color = COLOR_BABY_BLUE
	products = list(
		/obj/item/storage/box/fancy/quick_microwave_pizza = 3,
		/obj/item/storage/box/fancy/quick_microwave_pizza/olive = 3,
		/obj/item/storage/box/fancy/quick_microwave_pizza/pepperoni = 3,
		/obj/item/storage/box/fancy/quick_microwave_pizza/district6 = 3,
		/obj/item/reagent_containers/food/snacks/packaged_microwave_mac_and_cheeze = 3,
		/obj/item/reagent_containers/food/snacks/packaged_microwave_fiery_mac_and_cheeze = 3,
		/obj/item/storage/box/fancy/packaged_burger = 3,
		/obj/item/reagent_containers/food/snacks/quick_curry = 3,
		/obj/item/reagent_containers/food/snacks/hv_dinner = 3,
		/obj/item/storage/box/fancy/toptarts_strawberry = 3,
		/obj/item/storage/box/fancy/toptarts_chocolate_peanutbutter = 3,
		/obj/item/storage/box/fancy/toptarts_blueberry = 3,
		/obj/item/storage/box/unique/donkpockets = 3
	)
	premium = list(
		/obj/item/storage/box/fancy/packaged_mossburger = 2
	)
	prices = list(
		/obj/item/storage/box/fancy/quick_microwave_pizza = 9.00,
		/obj/item/storage/box/fancy/quick_microwave_pizza/olive = 10.00,
		/obj/item/storage/box/fancy/quick_microwave_pizza/pepperoni = 10.00,
		/obj/item/storage/box/fancy/quick_microwave_pizza/district6 = 10.00,
		/obj/item/reagent_containers/food/snacks/packaged_microwave_mac_and_cheeze = 3.00,
		/obj/item/reagent_containers/food/snacks/packaged_microwave_fiery_mac_and_cheeze = 3.25,
		/obj/item/storage/box/fancy/packaged_burger = 9.00,
		/obj/item/reagent_containers/food/snacks/quick_curry = 9.00,
		/obj/item/reagent_containers/food/snacks/hv_dinner = 9.00,
		/obj/item/storage/box/fancy/toptarts_strawberry = 5.00,
		/obj/item/storage/box/fancy/toptarts_chocolate_peanutbutter = 5.00,
		/obj/item/storage/box/fancy/toptarts_blueberry = 5.00,
		/obj/item/storage/box/unique/donkpockets = 11.00
	)

/obj/structure/machinery/vending/idris_delights
	name = "\improper idris delights vendor"
	desc = "A selection of delicious cold ice creams and popsicles, brought to you by the Idris corporation. The various colors form the ice creams on offer stand out from the monochromatic Idris color scheme."
	persistent_stock = TRUE
	vend_id = "idris_delights"
	icon_state = "idrisdelight"
	icon_screen = "idrisdelight-screen"
	icon_vend = "idrisdelight-vend"
	icon_deny = "idrisdelight-deny"
	light_mask = "idrisdelight-lightmask"

	product_slogans = "It's always summer somewhere!"
	idle_power_usage = 255
	temperature_setting = -1
	light_range = 2
	light_color = COLOR_BABY_BLUE
	products = list(
		/obj/item/storage/box/fancy/popsicle/choc_o_block_packaged = 3,
		/obj/item/storage/box/fancy/popsicle/odin_pop_packaged = 3,
		/obj/item/storage/box/fancy/popsicle/burrly_duo_packaged = 3,
		/obj/item/storage/box/fancy/popsicle/burrly_white_packaged = 3,
		/obj/item/storage/box/fancy/popsicle/swimstars_packaged = 3,
		/obj/item/storage/box/fancy/popsicle/idrice_strawberry_packaged = 3,
		/obj/item/storage/box/fancy/popsicle/idrice_lemon_packaged = 3,
		/obj/item/storage/box/fancy/popsicle/idrice_cola_packaged = 3,
		/obj/item/storage/box/fancy/popsicle/sunsicle_packaged = 3,
		/obj/item/storage/box/fancy/popsicle/dreamwich_packaged = 3,
		/obj/item/storage/box/fancy/popsicle/torpedo_classic_packaged = 3,
		/obj/item/storage/box/fancy/popsicle/torpedo_dirtberry_packaged = 3,
		/obj/item/storage/box/fancy/popsicle/torpedo_dyn_packaged = 3
	)
	premium = list(
		/obj/item/storage/box/fancy/popsicle/chocolate_taco_packaged = 2
	)
	contraband = list(
		/obj/item/storage/box/fancy/popsicle/traitor_pop_packaged = 5
	)
	prices = list(
		/obj/item/storage/box/fancy/popsicle/choc_o_block_packaged = 1.80,
		/obj/item/storage/box/fancy/popsicle/odin_pop_packaged = 2.50,
		/obj/item/storage/box/fancy/popsicle/burrly_duo_packaged = 4.00,
		/obj/item/storage/box/fancy/popsicle/burrly_white_packaged = 4.00,
		/obj/item/storage/box/fancy/popsicle/swimstars_packaged = 3.50,
		/obj/item/storage/box/fancy/popsicle/idrice_strawberry_packaged = 1.00,
		/obj/item/storage/box/fancy/popsicle/idrice_lemon_packaged = 1.00,
		/obj/item/storage/box/fancy/popsicle/idrice_cola_packaged = 1.00,
		/obj/item/storage/box/fancy/popsicle/sunsicle_packaged = 2.00,
		/obj/item/storage/box/fancy/popsicle/dreamwich_packaged = 2.00,
		/obj/item/storage/box/fancy/popsicle/torpedo_classic_packaged = 4.00,
		/obj/item/storage/box/fancy/popsicle/torpedo_dirtberry_packaged = 4.00,
		/obj/item/storage/box/fancy/popsicle/torpedo_dyn_packaged = 4.00
	)

/obj/structure/machinery/vending/idris_delights/all_currencies
	accepted_currencies = CURRENCY_ALL
