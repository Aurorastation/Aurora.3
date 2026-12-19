// Voidsmen, regular crew

/datum/ghostspawner/human/dominian_privateer_crewman
	short_name = "imperial_privateer_crew"
	name = "Imperial Privateer Crewman"
	desc = "You are a ma'zal (a Dominian citizen not from Moroz) that has enlisted in the Goddess' Flotilla. Be you a deserter, pirate, or just a regular civilian that's looking for some action. You and your ship have been charged by the Lord Admiral to wreak as much havoc onto the shipping lanes of the Empire's enemies as possible. Do your duty, follow the Flotilla Code and your Captain's orders to the letter, and pray to the Goddess for a succesful hunt! (OOC Note: Players should be familiar with Dominian lore and play a character with a background appropriate to a Dominian Ma'zal.)"
	tags = list("External")

	spawnpoints = list("imperial_fleet_voidsman")
	max_count = 4

	outfit = /obj/outfit/admin/imperial_privateer
	possible_species = list(SPECIES_HUMAN)
	allow_appearance_change = APPEARANCE_PLASTICSURGERY

	assigned_role = "Independent Spacer"
	special_role = "Independent Spacer"
	respawn_flag = null

	culture_restriction = list(/singleton/origin_item/culture/dominia)

/obj/outfit/admin/imperial_fleet_voidsman
	name = "Imperial Fleet Voidsman"

	uniform = /obj/item/clothing/under/tactical
	accessory = /obj/item/clothing/accessory/dominia
	head = /obj/item/clothing/head/dominia/fleet
	shoes = /obj/item/clothing/shoes/jackboots
	back = /obj/item/storage/backpack/satchel

	id = /obj/item/card/id/imperial_fleet

	l_ear = /obj/item/radio/headset/ship

	backpack_contents = list(/obj/item/storage/box/survival = 1, /obj/item/clothing/accessory/badge/passport/dominia = 1)

/obj/outfit/admin/imperial_fleet_voidsman/get_id_access()
	return list(ACCESS_IMPERIAL_FLEET_VOIDSMAN_SHIP, ACCESS_EXTERNAL_AIRLOCKS)

/datum/ghostspawner/human/imperial_privateer_priest
	short_name = "imperial_privateer_priest"
	name = "Imperial Privateer Priest"
	desc = "You are a Ma’zal (a Dominian citizen not from Moroz) that was educated and trained by the Moroz Holy Tribunal to serve as a priest or priestess of the Imperial Military, a great honour. Although your official status as a priest and a officer is somewhat dubious, now. Your position aboard the ship is not. You are expected by the Lord Admiral to be your posting's spirtual leader and the ship's second-in-command. You were also trained in medical operations, should the need arise. (OOC Note: Players should be familiar with Dominian lore and play a character with a background appropriate to a Dominian Ma'zal.)"
	mob_name_prefix = null

	spawnpoints = list("imperial_privateer_priest")
	max_count = 1

	outfit = /obj/outfit/admin/imperial_privateer/priest

	assigned_role = "Spritual Councilor"
	special_role = "Spirtual Councilor"

/obj/outfit/admin/imperial_privateer/priest
	name = "Imperial Privateer Priest"
	head = /obj/item/clothing/head/dominia/fleet/officer
	uniform = /obj/item/clothing/under/dominia/fleet/officer
	shoes = /obj/item/clothing/shoes/laceup
	gloves = /obj/item/clothing/gloves/black_leather/fleet
	suit = /obj/item/clothing/suit/storage/dominia/fleet
	back = /obj/item/storage/backpack/satchel/leather

// Captain

/datum/ghostspawner/human/imperial_fleet_voidsman/officer
	short_name = "imperial_fleet_officer"
	name = "Imperial Fleet Officer"
	desc = "You are a Ma’zal (a Dominian citizen not from Moroz) Ensign of the Imperial Fleet assigned to captain a corvette. You are not a noble, but you are better than your fellow Ma’zals. Prove to your sponsor that you are worthy of command and keep your crew, and hull, intact. Goddess protect and keep you. (OOC Note: Players should be familiar with Dominian lore and play a character with a background appropriate to a Dominian Ma'zal.)"
	mob_name_prefix = "ENS. "

	spawnpoints = list("imperial_fleet_officer")
	max_count = 1

	outfit = /obj/outfit/admin/imperial_fleet_voidsman/officer

	assigned_role = "Imperial Fleet Officer"
	special_role = "Imperial Fleet Officer"


/obj/outfit/admin/imperial_fleet_voidsman/officer
	name = "Imperial Fleet Officer"
	head = /obj/item/clothing/head/dominia/fleet/officer
	uniform = /obj/item/clothing/under/dominia/fleet/officer
	shoes = /obj/item/clothing/shoes/laceup
	gloves = /obj/item/clothing/gloves/black_leather/fleet
	suit = /obj/item/clothing/suit/storage/dominia/fleet
	back = /obj/item/storage/backpack/satchel/leather

//items

/obj/item/card/id/imperial_fleet
	name = "imperial fleet id"
	access = list(ACCESS_IMPERIAL_FLEET_VOIDSMAN_SHIP, ACCESS_EXTERNAL_AIRLOCKS)

/obj/item/clothing/gloves/black_leather/fleet
	name = "white leather gloves"
	color = "#DDDDDD"
