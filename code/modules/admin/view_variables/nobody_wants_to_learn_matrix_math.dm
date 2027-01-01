
/**
 * ## nobody wants to learn matrix math!
 *
 * More than just a completely true statement, this datum is created as a tgui interface
 * allowing you to modify each vector until you know what you're doing.
 * Much like filterrific, 'nobody wants to learn matrix math' is meant for developers like you and I
 * to implement interesting matrix transformations without the hassle if needing to know... algebra? Damn, i'm stupid.
 */
/datum/nobody_wants_to_learn_matrix_math
	var/atom/target
	var/matrix/testing_matrix

/datum/nobody_wants_to_learn_matrix_math/New(atom/target)
	src.target = target
	testing_matrix = matrix(target.transform)

/datum/nobody_wants_to_learn_matrix_math/ui_state(mob/user)
	return GLOB.staff_state

/datum/nobody_wants_to_learn_matrix_math/ui_status(mob/user, datum/ui_state/state)
	if(QDELETED(target) || !check_rights(R_VAREDIT|R_DEV, FALSE, user))
		return UI_CLOSE
	return ..()

/datum/nobody_wants_to_learn_matrix_math/ui_close(mob/user)
	qdel(src)

/datum/nobody_wants_to_learn_matrix_math/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "MatrixMathTester")
		if(!ui.open())
			qdel(ui)
			qdel(src)

/datum/nobody_wants_to_learn_matrix_math/ui_data()
	var/list/data = list()
	data["matrix_a"] = testing_matrix.a
	data["matrix_b"] = testing_matrix.b
	data["matrix_c"] = testing_matrix.c
	data["matrix_d"] = testing_matrix.d
	data["matrix_e"] = testing_matrix.e
	data["matrix_f"] = testing_matrix.f
	data["pixelated"] = target.appearance_flags & PIXEL_SCALE
	return data

/datum/nobody_wants_to_learn_matrix_math/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(. || ui_status(ui.user, state) != UI_INTERACTIVE)
		return

	var/x = params["x"]
	var/y = params["y"]
	if((action in list("scale", "translate", "shear")) && (!isnum(x) || !isnum(y)))
		return FALSE
	switch(action)
		if("change_var")
			var/matrix_var_name = params["var_name"]
			var/matrix_var_value = params["var_value"]
			if(!(matrix_var_name in list("a", "b", "c", "d", "e", "f")) || !isnum(matrix_var_value))
				return FALSE
			if(!testing_matrix.vv_edit_var(matrix_var_name, matrix_var_value))
				return FALSE
			set_transform()
		if("scale")
			testing_matrix.Scale(x, y)
			set_transform()
		if("translate")
			testing_matrix.Translate(x, y)
			set_transform()
		if("shear")
			testing_matrix.Shear(x, y)
			set_transform()
		if("turn")
			var/angle = params["angle"]
			if(!isnum(angle))
				return FALSE
			testing_matrix.Turn(angle)
			set_transform()
		if("toggle_pixel")
			target.appearance_flags ^= PIXEL_SCALE
		else
			return FALSE
	return TRUE

/datum/nobody_wants_to_learn_matrix_math/proc/set_transform()
	animate(target, transform = matrix(testing_matrix), time = 0.5 SECONDS)

/client/proc/open_matrix_tester(atom/in_atom)
	if(istype(in_atom) && !QDELETED(in_atom) && check_rights(R_VAREDIT|R_DEV, FALSE, mob))
		var/datum/nobody_wants_to_learn_matrix_math/matrix_tester = new(in_atom)
		matrix_tester.ui_interact(mob)
