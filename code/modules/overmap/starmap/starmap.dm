/**
 * Galactic starmap data, shown in the navigation console's Starmap tab.
 *
 * The actual data (POIs, regions, grid settings) lives in `starmap.jsonc` next to this file,
 * so it can be edited or swapped out without touching code.
 * Coordinates are 2D, in light-years, with Tau Ceti at the origin, +x = east and +y = galactic north.
 */

/// Path of the starmap data file, relative to the game's root directory.
#define STARMAP_DATA_FILE "code/modules/overmap/starmap/starmap.jsonc"

GLOBAL_DATUM(starmap, /datum/starmap)

/// Returns the starmap singleton, loading it on first use.
/proc/get_starmap()
	if(!GLOB.starmap)
		GLOB.starmap = new /datum/starmap(STARMAP_DATA_FILE)
	return GLOB.starmap

/datum/starmap
	/// Path the data was loaded from.
	var/source_path
	/// The decoded data file, sent as-is to the UI.
	var/list/data
	/// Error message if loading failed, null otherwise.
	var/load_error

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
	return TRUE

/// Returns the list of POIs, or an empty list if not loaded.
/datum/starmap/proc/get_pois()
	return data?["pois"] || list()

/// Returns the list of regions, or an empty list if not loaded.
/datum/starmap/proc/get_regions()
	return data?["regions"] || list()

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
 * Optional background image for the starmap UI.
 * To add one, put the image in the repo, register it here, and reference its name
 * in `background.asset` in the data file.
 */
/datum/asset/simple/starmap
	assets = list(
		// "starmap_bg.png" = 'icons/starmap/starmap_bg.png',
	)

#undef STARMAP_DATA_FILE
