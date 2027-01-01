/singleton/cargo_supplier
	/// The short name (ID name) of the supplier. Used to denote the "supplier" of individual cargo items. These MUST match exactly.
	var/short_name = "generic_supplier"

	/// The display name of the supplier, shown in cargo orders as the "Shipped By" entity.
	var/name = "Generic Supplies Ltd."

	/// The description of the supplier. Shows up when mousing over a supplier entry in the Cargo Order console.
	var/description = "You're not supposed to see this. File a bug report."

	/// The catchphrase of the supplier.
	var/tag_line = "You're not supposed to see this."

	/// Time, in ticks, it takes for a shuttle carrying orders from this supplier to arrive.
	var/shuttle_time = 100

	/// The additional price an order incurs for ordering a shuttle from this supplier.
	var/shuttle_price = 0

	/// Whether or not this supplier is available or not.
	var/available = TRUE

	/// The price multiplier for all items this supplier sells.
	var/price_modifier = 1


	var/list/items = list()

/// Returns a string-formatted list of the cargo supplier's properties, to be used in TGUI.
/singleton/cargo_supplier/proc/get_list()
	var/list/data = list()
	data["short_name"] = short_name
	data["name"] = name
	data["description"] = description
	data["tag_line"] = tag_line
	data["shuttle_time"] = shuttle_time
	data["shuttle_price"] = shuttle_price
	data["available"] = available
	data["price_modifier"] = price_modifier
	return data

/// Multiplies the price modifier by any sector-dependent price modifier this supplier has and returns it. Used for sectors in which a certain supplier might be more expensive or cheaper due to regional influences, tariffs, etc.
/singleton/cargo_supplier/proc/get_total_price_coefficient()
	var/final_coef = price_modifier
	if(SSatlas.current_sector)
		if(short_name in SSatlas.current_sector.cargo_price_coef)
			final_coef = SSatlas.current_sector.cargo_price_coef[short_name] * price_modifier

	log_subsystem_cargo("get_total_price_coefficient() called on suppliers '[name]' is multiplying original value [price_modifier] to [final_coef].")
	return final_coef

/singleton/cargo_supplier/generic_supplier

/singleton/cargo_supplier/bishop
	short_name = "bishop"
	name = "Bishop Cybernetics"
	description = "A robotics company that specializes in manufacturing high-end IPC chassis, mechanical organs, and prosthetics. A subsidiary of Zeng-Hu."
	tag_line = "Without compromise."

/singleton/cargo_supplier/getmore
	short_name = "getmore"
	name = "Getmore Products"
	description = "A food and beverage company that provides many snacks and drinks. A subsidiary of Nanotrasen."
	tag_line = "Get more with Getmore!"

/singleton/cargo_supplier/heph
	short_name = "hephaestus"
	name = "Hephaestus Industries"
	description = "An industrial giant, Hephaestus Industries specializes in all things from mining, to robotics, to manufacturing everything under the stars."
	tag_line = "The anvil on which the world is shaped."

/singleton/cargo_supplier/idris
	short_name = "idris"
	name = "Idris Incorporated"
	description = "A financial and service giant that operates the largest banking and finances network in the galaxy."
	tag_line = "Astronomical figures. Unlimited power."

/singleton/cargo_supplier/nanotrasen
	short_name = "nanotrasen"
	name = "NanoTrasen Corporation"
	description = "NanoTrasen is a technology, energy and scientific behemoth. While they built their fortunes off of phoron and biotechnics, they also manufacture and sell plenty of consumer goods under their many subsidiaries."
	tag_line = "The leader in all things phoron!"

/singleton/cargo_supplier/orion
	short_name = "orion"
	name = "Orion Express"
	description = "A massive logistics and shipping company that operates as the logistics division of the Stellar Corporate Conglomerate's constitutent companies."
	tag_line = "Faster than light."

/singleton/cargo_supplier/xion
	short_name = "xion"
	name = "Xion Manufacturing Group"
	description = "A Hephaestus-owned robotics company primarily focused on building synthetics and prosthetics intended for durable, hard-labor tasks that focus on function above all else - looks be damned."
	tag_line = "Advancing the fields of robotics, one step at a time."

/singleton/cargo_supplier/zavodskoi
	short_name = "zavodskoi"
	name = "Zavodskoi Interstellar"
	description = "A massive weapons and aerospace manufacturing and development conglomerate that distributes everything from light to heavy arms, space vessel weapons, ship-building, aircraft, ground vehicles, combat spacesuits, and military software."
	tag_line = "Even one matters on the battlefield."

/singleton/cargo_supplier/zeng_hu
	short_name = "zeng_hu"
	name = "Zeng-Hu Pharmaceuticals"
	description = "A trans-stellar medical, research, and pharmaceutical conglomerate who has a hand in almost every form of medicine and science throughout the Orion Spur."
	tag_line = "Building a brighter future."

/singleton/cargo_supplier/zephyr
	short_name = "zephyr"
	name = "Zephyr Shipping Company"
	description = "A subsidiary of Orion Express, Zephyr specializes in exports from the various nations of the Sparring Sea, from Adhomai to Persepolis to Moroz."
	tag_line = "From the Sea to you!"

/singleton/cargo_supplier/meng
	short_name = "meng"
	name = "Meng Logistics Incorporated"
	description = "A subsidiary of Orion Express, the company is essentially a loophole to get around on Solarian Alliance export restrictions to the Conglomerate. It specialises in Solarian Alliance goods."
	tag_line = "Right to your doorstep."
