/mob/living/simple_animal/hostile/morph/instantiate_hud(datum/hud/HUD)
	HUD.morph_hud()

/datum/hud/proc/morph_hud()
	mymob.zone_sel = new /atom/movable/screen/zone_sel()
	mymob.zone_sel.icon = 'icons/hud/mob/morph.dmi'
	mymob.zone_sel.ClearOverlays()
	mymob.zone_sel.AddOverlays(image('icons/hud/mob/zone_sel.dmi', "[mymob.zone_sel.selecting]"))

	mymob.client.screen = list(mymob.zone_sel)
