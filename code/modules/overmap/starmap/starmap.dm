/**
 * Galactic starmap data, shown in the navigation console's Starmap tab.
 *
 * The actual data (POIs, regions, grid settings) lives in `starmap.jsonc` next to this file,
 * so it can be edited or swapped out without touching code.
 * Coordinates are 2D, in light-years, with Tau Ceti at the origin, +x = east and +y = galactic north.
 */

/// Path of the starmap data file, relative to the game's root directory.
#define STARMAP_DATA_FILE "code/modules/overmap/starmap/starmap.jsonc"
/// Directory where rendered starmap images are written.
#define STARMAP_RENDER_DIR "data/starmap_renders/"
/// Icon state the lobby starmap is inserted as, into the lobby screen icon.
#define LOBBY_STARMAP_STATE "galactic_starmap"

GLOBAL_DATUM(starmap, /datum/starmap)

/// Returns the starmap singleton, loading it on first use.
/proc/get_starmap()
	if(!GLOB.starmap)
		GLOB.starmap = new /datum/starmap(STARMAP_DATA_FILE)
	return GLOB.starmap

/**
 * Returns the galactic position of something, as list(x, y) in LY.
 *
 * TODO: it is not yet decided where the galactic position should actually live (the ship? SSatlas?),
 * so for now the objects that show the starmap carry their own test position vars.
 * Once decided, only this proc needs to change.
 */
/proc/get_starmap_position(atom/source)
	if(istype(source, /obj/structure/machinery/computer/ship/navigation))
		var/obj/structure/machinery/computer/ship/navigation/nav = source
		return list(nav.starmap_x, nav.starmap_y)
	if(istype(source, /obj/structure/machinery/stargazer))
		var/obj/structure/machinery/stargazer/stargazer = source
		return list(stargazer.starmap_x, stargazer.starmap_y)
	var/datum/starmap/starmap = get_starmap()
	return starmap.test_position.Copy()

/datum/starmap
	/// Path the data was loaded from.
	var/source_path
	/// The decoded data file, sent as-is to the UI.
	var/list/data
	/// `data` encoded back to JSON (without comments), for passing to bapi.
	var/data_json
	/// Error message if loading failed, null otherwise.
	var/load_error
	/// Rendered starmap icons, keyed by their render params JSON.
	var/list/rendered_icons = list()
	/// Position used where there is no object to take it from, like the lobby. Temporary, see get_starmap_position().
	var/list/test_position = list(-1.5, -6)

/datum/starmap/New(path)
	..()
	source_path = path
	load()

/datum/starmap/proc/load()
	data = null
	load_error = null

	if(!fexists(source_path))
		load_error = "Starmap data file '[source_path]' does not exist."
		log_world("ERROR: [load_error]")
		return FALSE

	var/raw = strip_json_comments(file2text(source_path))
	if(!rustg_json_is_valid(raw))
		load_error = "Starmap data file '[source_path]' is not valid JSON(C). Note that trailing commas are not allowed."
		log_world("ERROR: [load_error]")
		return FALSE

	data = json_decode(raw)
	data_json = json_encode(data)
	rendered_icons.Cut()
	return TRUE

/**
 * Renders the starmap to a pixel-art icon, using bapi. Results are cached, so this is cheap to call repeatedly.
 * See `rust/bapi/src/starmap/mod.rs` for the possible params (center, radius_ly, radius_px, width, height, ...).
 * Returns the icon, or null if rendering failed.
 */
/datum/starmap/proc/render_icon(list/params)
	if(!data_json)
		return null
	var/params_json = json_encode(params)
	if(params_json in rendered_icons)
		return rendered_icons[params_json]

	var/out_path = "[STARMAP_RENDER_DIR][md5(data_json + params_json)].png"
	var/icon/result = null
	if(bapi_render_starmap(data_json, params_json, out_path))
		result = icon(file(out_path))
	else
		log_world("ERROR: Failed to render starmap with params: [params_json]")
	// Failures are cached too, so a broken render isn't retried every time.
	rendered_icons[params_json] = result
	return result

/// Returns the names of the regions containing the position (list(x, y) in LY).
/// Uses the raw region points, not the smoothed outlines, so it is approximate near borders.
/datum/starmap/proc/get_region_names_at(list/position)
	. = list()
	var/x = position[1]
	var/y = position[2]
	for(var/list/region in get_regions())
		var/list/points = region["points"]
		var/inside = FALSE
		var/j = length(points)
		for(var/i in 1 to length(points))
			var/list/point_i = points[i]
			var/list/point_j = points[j]
			if((point_i[2] > y) != (point_j[2] > y) && x < (point_j[1] - point_i[1]) * (y - point_i[2]) / (point_j[2] - point_i[2]) + point_i[1])
				inside = !inside
			j = i
		if(inside)
			. += region["name"]

/// Returns the list of POIs, or an empty list if not loaded.
/datum/starmap/proc/get_pois()
	return data?["pois"] || list()

/// Returns the list of regions, or an empty list if not loaded.
/datum/starmap/proc/get_regions()
	return data?["regions"] || list()

/// Returns the paths of all images the data references (background, region emblems), relative to the game's root directory.
/datum/starmap/proc/get_image_paths()
	. = list()
	var/list/background = data?["background"]
	if(background?["image"])
		. += background["image"]
	for(var/list/region in get_regions())
		var/list/emblem = region["emblem"]
		if(emblem?["image"])
			. += emblem["image"]

/// The asset name an image of the starmap data is registered under: just its file name, which tgui looks up too.
/proc/starmap_asset_name(path)
	var/slash = findlasttext(path, "/")
	return slash ? copytext(path, slash + 1) : path

/**
 * Strips `//` line comments and `/* */` block comments from JSONC text, turning it into plain JSON.
 * Comment markers inside strings are left alone.
 */
/proc/strip_json_comments(text)
	if(!text)
		return text
	var/list/out = list()
	var/len = length(text)
	var/seg_start = 1
	var/in_string = FALSE
	var/i = 1
	while(i <= len)
		var/c = text2ascii(text, i)
		if(in_string)
			if(c == 92) // backslash, skip the escaped character
				i += 2
				continue
			if(c == 34) // closing quote
				in_string = FALSE
			i++
			continue
		if(c == 34) // opening quote
			in_string = TRUE
			i++
			continue
		if(c == 47 && i < len) // slash
			var/next = text2ascii(text, i + 1)
			if(next == 47) // line comment, skip until end of line (keeping the newline)
				out += copytext(text, seg_start, i)
				var/eol = findtext(text, "\n", i)
				if(!eol)
					seg_start = len + 1
					break
				i = eol
				seg_start = eol
				continue
			if(next == 42) // block comment, skip until closing */
				out += copytext(text, seg_start, i)
				var/block_end = findtext(text, "*/", i + 2)
				if(!block_end)
					seg_start = len + 1
					break
				i = block_end + 2
				seg_start = i
				continue
		i++
	out += copytext(text, seg_start)
	return jointext(out, "")

/**
 * Adds a render of the starmap around the current position to the rotating lobby screens,
 * by inserting it as a new icon state into the chosen lobby icon. Does nothing if already added.
 */
/datum/map/proc/add_lobby_starmap()
	if(LOBBY_STARMAP_STATE in lobby_screens)
		return
	var/list/position = get_starmap_position()
	var/datum/starmap/starmap = get_starmap()
	var/list/region_names = starmap.get_region_names_at(position)
	var/icon/rendered = starmap.render_icon(list(
		"center" = position,
		"radius_ly" = 20,
		"radius_px" = 210,
		"width" = 480,
		"height" = 480,
		"origin_px" = list(260, 250),
		"pixel_scale" = 2,
		"background" = "#05060d",
		"stars" = 700,
		"labels" = 40,
		"label_areas" = TRUE,
		"region_labels" = TRUE,
		"rings" = TRUE,
		"distance_lines" = 3,
		"title" = "",
		// Keep labels off the logo and the lobby menu.
		"reserved" = list(list(0, 0, 290, 110), list(0, 370, 150, 110)),
		"overlay" = "icons/misc/titlescreens/starmap/starmap_frame.png",
		"texts" = list(
			list("text" = length(region_names) ? jointext(region_names, ", ") : "Unclaimed Space", "x" = 466, "y" = 438, "align" = "right"),
			list("text" = "Position [round(position[1], 0.1)], [round(position[2], 0.1)] LY", "x" = 466, "y" = 454, "align" = "right", "color" = "#ff5a4a"),
		),
	))
	if(!rendered)
		return
	var/icon/merged = icon(lobby_icon)
	merged.Insert(rendered, LOBBY_STARMAP_STATE)
	lobby_icon = merged
	lobby_screens += LOBBY_STARMAP_STATE

/**
 * Images referenced by the starmap data (background, region emblems), for the starmap UI.
 * Registered at runtime from the data file, under their file names, so adding one only needs the data file.
 */
/datum/asset/simple/starmap

/datum/asset/simple/starmap/register()
	var/datum/starmap/starmap = get_starmap()
	for(var/path in starmap.get_image_paths())
		if(!fexists(path))
			log_world("ERROR: Starmap image '[path]' does not exist.")
			continue
		assets[starmap_asset_name(path)] = file(path)
	return ..()

#undef STARMAP_DATA_FILE
#undef STARMAP_RENDER_DIR
#undef LOBBY_STARMAP_STATE
