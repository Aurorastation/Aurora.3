/obj/item/reagent_containers/food/snacks/monkeykabob
	name = "meat-kabob"
	icon = 'icons/obj/item/reagent_containers/food/mix.dmi'
	icon_state = "kabob"
	desc = "Delicious meat, on a stick."
	trash = /obj/item/stack/rods
	filling_color = "#A85340"
	center_of_mass = list("x"=17, "y"=15)
	bitesize = 2

	reagents_to_add = list(/singleton/reagent/nutriment/protein = 8)

/obj/item/reagent_containers/food/snacks/tofukabob
	name = "tofu-kabob"
	icon = 'icons/obj/item/reagent_containers/food/mix.dmi'
	icon_state = "kabob"
	desc = "Vegan meat, on a stick."
	trash = /obj/item/stack/rods
	filling_color = "#FFFEE0"
	center_of_mass = list("x"=17, "y"=15)
	bitesize = 2

	reagents_to_add = list(/singleton/reagent/nutriment/protein/tofu = 8)

// Salads

/obj/item/reagent_containers/food/snacks/salad/aesirsalad
	name = "aesir salad"
	desc = "Probably too incredible for mortal men to fully enjoy."
	icon = 'icons/obj/item/reagent_containers/food/mix.dmi'
	icon_state = "aesirsalad"
	trash = /obj/item/trash/snack_bowl
	filling_color = "#468C00"

	reagents_to_add = list(/singleton/reagent/nutriment = 8, /singleton/reagent/drink/doctorsdelight = 8, /singleton/reagent/tricordrazine = 8)
	reagent_data = list(/singleton/reagent/nutriment = list("apples" = 3,"salad" = 5))
	bitesize = 3

/obj/item/reagent_containers/food/snacks/salad/applesalad
	name = "apple salad"
	desc = "A proper salad, basic and simple, with little bits of carrot, tomato and apple intermingled. Vegan!"
	icon = 'icons/obj/item/reagent_containers/food/mix.dmi'
	icon_state = "herbsalad"
	trash = /obj/item/trash/snack_bowl
	filling_color = "#76B87F"
	center_of_mass = list("x"=17, "y"=11)
	reagents_to_add = list(/singleton/reagent/nutriment = 8)
	reagent_data = list(/singleton/reagent/nutriment = list("salad" = 2, "tomato" = 2, "carrot" = 2, "apple" = 2))
	bitesize = 3

/obj/item/reagent_containers/food/snacks/salad/validsalad
	name = "valid salad"
	desc = "It's just a salad of questionable 'herbs' with meatballs and fried potato slices. Nothing suspicious about it."
	icon = 'icons/obj/item/reagent_containers/food/mix.dmi'
	icon_state = "validsalad"
	trash = /obj/item/trash/snack_bowl
	filling_color = "#76B87F"
	center_of_mass = list("x"=17, "y"=11)
	reagents_to_add = list(/singleton/reagent/nutriment = 6, /singleton/reagent/nutriment/protein = 2)
	reagent_data = list(/singleton/reagent/nutriment = list("potato" = 4, "herbs" = 4))
	bitesize = 3

/obj/item/reagent_containers/food/snacks/readerolls
	name = "readian lobster rolls"
	desc = "A mockery of a dish served in the old officer's messes of Anemonostrovilos. These rolls are made with whatever shellfish \
	is available, often pasted, with the inclusion of crunchy vegetables for texture. An exclusive, citrussy, Lunan vinaigrette is \
	meant to be drizzled on top... but we can substitute that too."
	icon = 'icons/obj/item/reagent_containers/food/mix.dmi'
	icon_state = "readerolls"
	trash = /obj/item/trash/board
	filling_color = "#9fd6a7"
	reagents_to_add = list(/singleton/reagent/nutriment = 8)
	reagent_data = list(/singleton/reagent/nutriment = list("a strong shellfish paste" = 4, "corn" = 3, "citrussy vinaigrette" = 1))
	bitesize = 2

/obj/item/reagent_containers/food/snacks/salad/tabboulehsalad
	name = "tabbouleh salad"
	desc = "Freshly ground bulgur wheat, tomato, lemon juice, oil, cucumber, and onion. Nutritious, fresh, healthy, and- NO WE'RE NOT HAVING A PIZZA, DANGIT!"
	icon = 'icons/obj/item/reagent_containers/food/mix.dmi'
	icon_state = "tabboulehsalad"
	trash = /obj/item/trash/snack_bowl
	filling_color = "#5a9c62"
	center_of_mass = list("x"=17, "y"=11)
	reagents_to_add = list(/singleton/reagent/nutriment = 8)
	reagent_data = list(/singleton/reagent/nutriment = list("salad" = 2, "tomato" = 2, "bulgur" = 2, "greens" = 2))
	bitesize = 3

/obj/item/reagent_containers/food/snacks/salad/tunasalad
	name = "tuna salad"
	desc = "Tunalicious!"
	icon = 'icons/obj/item/reagent_containers/food/mix.dmi'
	icon_state = "tunasalad"
	trash = /obj/item/trash/snack_bowl
	filling_color = "#e6d89a"
	center_of_mass = list("x"=17, "y"=11)
	reagents_to_add = list(/singleton/reagent/nutriment = 3, /singleton/reagent/nutriment/protein/seafood = 3)
	reagent_data = list(/singleton/reagent/nutriment/protein/seafood = list("tuna"  = 3), /singleton/reagent/nutriment = list("mayo" = 3))
	bitesize = 2

/obj/item/reagent_containers/food/snacks/salad/tunapasta
	name = "tuna pasta salad"
	desc = "Probably the furthest you can possibly get from a salad and still call it a salad without looking like a weirdo."
	icon = 'icons/obj/item/reagent_containers/food/mix.dmi'
	icon_state = "tunasalad"
	trash = /obj/item/trash/snack_bowl
	filling_color = "#e6d89a"
	center_of_mass = list("x"=17, "y"=11)
	reagents_to_add = list(/singleton/reagent/nutriment = 5, /singleton/reagent/nutriment/protein/seafood = 3)
	reagent_data = list(/singleton/reagent/nutriment/protein/seafood = list("tuna"  = 3), /singleton/reagent/nutriment = list("mayo" = 3, "pasta" =4))
	bitesize = 2

/obj/item/reagent_containers/food/snacks/salad/potato_salad
	name = "potato salad"
	desc = "Potatoes that have been saladed."
	icon = 'icons/obj/item/reagent_containers/food/mix.dmi'
	icon_state = "potatosalad"
	trash = /obj/item/trash/snack_bowl
	filling_color = "#e6d89a"
	center_of_mass = list("x"=17, "y"=11)
	reagents_to_add = list(/singleton/reagent/nutriment = 12, /singleton/reagent/nutriment/protein/egg = 4)
	reagent_data = list(/singleton/reagent/nutriment = list("potato"  = 5, "mayonnaise" = 5, "zest" = 3))
	bitesize = 2

/obj/item/reagent_containers/food/snacks/salad/fruit_salad
	name = "fruit salad"
	desc = "Delicious, nutritious, sweet and delicious!"
	icon = 'icons/obj/item/reagent_containers/food/mix.dmi'
	icon_state = "fruitsalad"
	trash = /obj/item/trash/snack_bowl
	filling_color = "#f3a126"
	center_of_mass = list("x"=17, "y"=11)
	reagents_to_add = list(/singleton/reagent/nutriment = 10, /singleton/reagent/drink/grapejuice = 3, /singleton/reagent/drink/orangejuice = 3)
	reagent_data = list(/singleton/reagent/nutriment = list("apple"  = 5, "orange" = 5, "grapes" = 5, "watermelon" = 3))
	bitesize = 3

/obj/item/reagent_containers/food/snacks/salad/caesar_salad
	name = "caesar salad"
	desc = "Lettuce, croutons, lemon juice, olive oil, egg yolks, anchovies, and so much flavoring! Truly a salad to rule an empire."
	icon = 'icons/obj/item/reagent_containers/food/mix.dmi'
	icon_state = "caesarsalad"
	trash = /obj/item/trash/snack_bowl
	filling_color = "#3b8d34"
	center_of_mass = list("x"=17, "y"=11)
	reagents_to_add = list(/singleton/reagent/nutriment = 6, /singleton/reagent/nutriment/protein = 8)
	reagent_data = list(/singleton/reagent/nutriment = list("crunchy greens"  = 5), /singleton/reagent/nutriment/protein = list("anchovies" = 5, "cheese" = 4))
	bitesize = 3

/obj/item/reagent_containers/food/snacks/salad/jungle_salad
	name = "jungle salad"
	desc = "An exotic fruit salad, made with real jungle!"
	icon = 'icons/obj/item/reagent_containers/food/mix.dmi'
	icon_state = "junglesalad"
	trash = /obj/item/trash/snack_bowl
	filling_color = "#f3a126"
	center_of_mass = list("x"=17, "y"=11)
	reagents_to_add = list(/singleton/reagent/nutriment = 10, /singleton/reagent/drink/grapejuice = 3, /singleton/reagent/drink/banana = 3)
	reagent_data = list(/singleton/reagent/nutriment = list("apple"  = 5, "banana" = 5, "grapes" = 5, "watermelon" = 3))
	bitesize = 3

/obj/item/reagent_containers/food/snacks/salad/citrus_delight
	name = "citrus delight"
	desc = "A fruit salad made of various citrus fruits. Probably very healthy for you! You know... If you ignore all the natural sugar in it."
	icon = 'icons/obj/item/reagent_containers/food/mix.dmi'
	icon_state = "citrusdelight"
	trash = /obj/item/trash/snack_bowl
	filling_color = "#f3a126"
	center_of_mass = list("x"=17, "y"=11)
	reagents_to_add = list(/singleton/reagent/nutriment = 7, /singleton/reagent/drink/orangejuice = 3, /singleton/reagent/drink/lemonjuice = 3, /singleton/reagent/drink/limejuice = 3)
	reagent_data = list(/singleton/reagent/nutriment = list("tangy sourness"  = 5))
	bitesize = 3

/obj/item/reagent_containers/food/snacks/salad/spring_salad
	name = "spring salad"
	desc = "A simple salad of carrots, lettuce and peas drizzled in oil with a pinch of salt."
	icon = 'icons/obj/item/reagent_containers/food/mix.dmi'
	icon_state = "springsalad"
	trash = /obj/item/trash/snack_bowl
	filling_color = "#5a9c62"
	center_of_mass = list("x"=17, "y"=11)
	reagents_to_add = list(/singleton/reagent/nutriment = 8)
	reagent_data = list(/singleton/reagent/nutriment = list("salad" = 2, "tomato" = 2, "bulgur" = 2, "greens" = 2))
	bitesize = 3

/obj/item/reagent_containers/food/snacks/salad/tossed_salad
	name = "tossed salad"
	desc = "Got some veggies? Got some dressing? Toss them all in here, call it a salad. Bam, done."
	icon = 'icons/obj/item/reagent_containers/food/mix.dmi'
	icon_state = "tossedsalad"
	trash = /obj/item/trash/snack_bowl
	filling_color = "#4a9953"
	center_of_mass = list("x"=17, "y"=11)
	reagents_to_add = list(/singleton/reagent/nutriment = 7, /singleton/reagent/drink/tomatojuice = 2)
	reagent_data = list(/singleton/reagent/nutriment = list("lettuce" = 3, "tomato" = 3, "cucumber" = 2, "vinigrette" = 2))
	bitesize = 2

/obj/item/reagent_containers/food/snacks/salad/caprese_salad
	name = "caprese salad"
	desc = "Slices of tomato and Mozzarella overlayed on one another with basil leaves, olive oil, salt & pepper. Top that off with balsamic sauce, vinigrette, or whatever else you like on your salad. Simple, but lovely!"
	icon = 'icons/obj/item/reagent_containers/food/mix.dmi'
	icon_state = "tossedsalad"
	trash = /obj/item/trash/plate
	filling_color = "#cc867a"
	center_of_mass = list("x"=17, "y"=11)
	reagents_to_add = list(/singleton/reagent/nutriment = 8)
	reagent_data = list(/singleton/reagent/nutriment = list("tomato" = 3, "mozzarella" = 5, "vinigrette" = 2))
	bitesize = 2

/obj/item/reagent_containers/food/snacks/salad/caprese_salad/update_icon()
	var/expected_initial_reagent_volume
	for(var/k in src.reagents_to_add)
		expected_initial_reagent_volume += reagents_to_add[k]
	var/percent_caprese = round((reagents.total_volume / expected_initial_reagent_volume) * 100)
	switch(percent_caprese)
		if(0 to 50)
			icon_state = "caprese_half"
		if(51 to INFINITY)
			icon_state = "caprese"
