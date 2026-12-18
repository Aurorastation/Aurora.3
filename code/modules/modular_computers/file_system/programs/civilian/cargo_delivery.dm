/datum/computer_file/program/civilian/cargodelivery
	filename = "cargodelivery"
	filedesc = "Cargo Delivery"
	extended_desc = "Application to Control Delivery and Payment of Cargo orders."
	program_icon_state = "supply"
	program_key_icon_state = "yellow_key"
	size = 6
	requires_ntnet = TRUE
	available_on_ntnet = TRUE
	required_access_download = /datum/access/horizon/cargo::id
	usage_flags = PROGRAM_ALL
	tgui_id = "CargoDelivery"

	var/page = "overview_main" //overview_main - Main Menu, order_overview - Overview page for a specific order, order_payment - Payment page for a specific order
	var/status_message //A status message that can be displayed
	var/list/order_details = list() //Order Details for the order
	var/datum/cargo_order/co
	var/mod_mode = TRUE //If it can be used to pay for orders
	var/destinationact = "Personal"

/datum/computer_file/program/civilian/cargodelivery/ui_data(mob/user)
	var/list/data = initial_data()

	if(computer)
		data["have_id_slot"] = !!computer.card_slot
		data["have_printer"] = !!computer.nano_printer
		data["authenticated"] = can_run(user)
		if(!computer.card_slot || !computer.network_card)
			mod_mode = FALSE //We can't pay for orders when there is no card reader or no network card

	if(computer && computer.card_slot)
		var/obj/item/card/id/id_card = computer.card_slot.stored_card
		data["has_id"] = !!id_card
		data["id_account_number"] = id_card ? id_card.associated_account_number : null
		data["id_owner"] = id_card && id_card.registered_name ? id_card.registered_name : "-----"
		data["id_name"] = id_card ? id_card.name : "-----"

	//Pass the shipped orders
	var/list/order_list = SScargo.get_orders_by_status("shipped", TRUE) + SScargo.get_orders_by_status("approved", TRUE) + SScargo.get_orders_by_status("Unpaid", TRUE, list("shipped", "approved", "rejected", "basket", "submitted"))

	data["order_list"] = order_list

	//Pass along the order details
	data["order_details"] = order_details

	//Pass the current page
	data["page"] = page

	//Pass the status message along
	data["status_message"] = status_message

	data["paying_account"] = destinationact

	return data

/datum/computer_file/program/civilian/cargodelivery/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	var/obj/item/card/id/I = usr.GetIdCard()

	if(action == "deliver")

		if(computer && computer.card_slot && computer.network_card)
			var/obj/item/card/id/id_card
			if(computer.card_slot?.stored_card)
				id_card = computer.card_slot.stored_card
			if(!id_card?.registered_name)
				status_message = "Card Error: Invalid ID Card in Card Reader"
				return TRUE
			order_details = co.get_list()

			//Check if its already delivered
			if(order_details["status"] == "delivered")
				status_message = "Unable to Deliver - Order has already been delivered."

			//If a payment is not needed and we are at the status shipped, then confirm the delivery
			else if(order_details["status"] == "shipped")
				playsound(computer, 'sound/machines/chime.ogg', 50, TRUE)
				status_message = co.set_delivered(GetNameAndAssignmentFromId(id_card), usr.character_id)
				order_details = co.get_list()
			else
				status_message = "The order is not yet shipped."
		else
			status_message = "Unable to process - Network Card or Card Reader Missing"
		return TRUE

	if(action == "pay")
		if(computer && computer.card_slot && computer.network_card)
			var/using_id = FALSE
			var/obj/item/card/id/id_card
			if(computer.card_slot?.stored_card)
				using_id = TRUE
				id_card = computer.card_slot.stored_card
			if(!id_card?.registered_name)
				using_id = FALSE
				status_message = "Card Error: Invalid ID Card in Card Reader"

			order_details = co.get_list()

			//Check if its already paid for
			if(!order_details["needs_payment"])
				status_message = "Unable to pay - Order has already been paid for."
				return TRUE

			var/obj/item/spacecash/ewallet/charge_card
			var/mob/living/L
			if(!using_id)
				if(isliving(usr))
					L = usr
					charge_card = L.get_active_hand()
				if(!istype(charge_card))
					return TRUE

			if(order_details["needs_payment"])
				var/transaction_amount = order_details["price_customer"]
				var/transaction_purpose = "Cargo Order #[order_details["order_id"]]"
				var/transaction_terminal = "Modular Computer {[computer.network_card.identification_addr]}"

				if(using_id)
					var/status
					if(destinationact == "Personal")
						status = SSeconomy.transfer_money(id_card.associated_account_number, SScargo.supply_account.account_number,transaction_purpose,transaction_terminal,transaction_amount,null,usr)
					else
						transaction_purpose = "Cargo Order #[order_details["order_id"]] by [id_card.registered_name]"
						status = SSeconomy.transfer_money(SSeconomy.get_department_account(destinationact)?.account_number, SScargo.supply_account.account_number,transaction_purpose,transaction_terminal,transaction_amount,null,usr)
					if(status)
						status_message = status
						return TRUE
				else
					if(charge_card.worth < transaction_amount)
						status_message = "Insufficient Funds in Charge Card"
						return TRUE
					if(!SSeconomy.charge_to_account(SScargo.supply_account.account_number, charge_card.owner_name, transaction_purpose, transaction_terminal, transaction_amount))
						status_message = "Account Error: Failed to Deposit Credits into Cargo Account"
						return TRUE
					charge_card.worth -= transaction_amount
					if(istype(charge_card, /obj/item/spacecash/ewallet/persistent_charge_card))
						log_and_message_admins("[charge_card] used for a transaction at [src] with amount [transaction_amount]. Remaining balance: [charge_card.worth]", L, get_turf(src))

				playsound(computer, 'sound/machines/chime.ogg', 50, TRUE)
				status_message = co.set_paid(GetNameAndAssignmentFromId(id_card), usr.character_id, destinationact)
				order_details = co.get_list()
			return TRUE
		else
			status_message = "Unable to process - Network Card or Card Reader Missing"
			return FALSE

	if(action == "clear_order")
		co = null
		order_details = list()
		status_message = "Selected order cleared."
		page = "overview_main"
		return TRUE

	if(action == "page")
		status_message = null //Null the previous status, so its not confusing
		switch(params["page"])
			if("overview_main")
				page = "overview_main" //Main overview page that shows all the orders with the status shipped
			if("order_overview")
				page = "order_overview" //Details page for a specific order - Lists the contents of the orde with the suppliers, prices and required access levels
				//Fetch the order details and store it for the order. No need to fetch it again every 2 seconds
				co = SScargo.get_order_by_id(text2num(params["order_overview"]))
				order_details = co?.get_list()
			if("order_payment")
				page = "order_payment"
				co = SScargo.get_order_by_id(text2num(params["order_payment"]))
				order_details = co?.get_list()
			else
				page = "overview_main" //fall back to overview_main if a unknown page has been supplied
		return TRUE

	if(action == "accountselect")
		// Only cargo can switch between the paying accounts
		if(!access_check(I))
			return FALSE
		var/list/choices = assoc_to_keys(SSeconomy.department_accounts)
		choices += "Personal"
		var/dest = tgui_input_list(usr, "What account would you like to select?", "Destination Account", choices)
		if(!dest)
			return FALSE
		destinationact = dest
		return TRUE

	//Print functions
	if(action == "order_print")
		if(!access_check(I))
			return FALSE
		//Get the order
		var/datum/cargo_order/co = SScargo.get_order_by_id(text2num(params["order_print"]))
		if(co && computer.nano_printer)
			if(!computer.nano_printer.print_text(co.get_report_invoice(),"Order Invoice #[co.order_id]"))
				to_chat(usr, SPAN_WARNING("Hardware error: Printer was unable to print the file. It may be out of paper."))
				return
			else
				computer.visible_message(SPAN_NOTICE("\The [computer] prints out paper."), visible_message_flags = LOCAL_MESSAGE)
		return TRUE

// Cargo access check
/datum/computer_file/program/civilian/cargodelivery/proc/access_check(var/obj/item/card/id/I)
	if(!istype(I) || !I.registered_name || !(/datum/access/horizon/cargo::id in I.access) || issilicon(usr))
		to_chat(usr, SPAN_WARNING("Authentication error: Unable to locate ID with appropriate access to allow this operation."))
		return FALSE
	return TRUE
