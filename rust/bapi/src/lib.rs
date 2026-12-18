// internal modules
mod mapmanip;
mod misc;
mod starmap;

use byondapi::prelude::*;
use eyre::{Context, ContextCompat};
use itertools::Itertools;

/// Call stack trace dm method with message.
pub(crate) fn dm_call_stack_trace(msg: String) {
    let msg = byondapi::value::ByondValue::try_from(msg).unwrap();
    // this is really ugly, cause we want to get id/ref to a proc name string
    // that is already allocated, and don't want to allocate a new string entirely
    byondapi::global_call::call_global_id(
        {
            static STRING_ID: std::sync::OnceLock<u32> = std::sync::OnceLock::new();
            *STRING_ID.get_or_init(|| byondapi::byond_string::str_id_of("_stack_trace").unwrap())
        },
        &[msg],
    )
    .unwrap();
}

/// Panic handler, called on unhandled errors.
/// Writes panic info to a text file, and calls dm stack trace proc as well.
fn setup_panic_handler() {
    std::panic::set_hook(Box::new(|info| {
        let msg = format!("RUST BAPI PANIC \n {:#?}", info);
        let _ = std::fs::write("./bapi_panic.txt", msg.clone());
        crate::dm_call_stack_trace(msg);
    }))
}

/// Renders the galactic starmap to a PNG file.
/// Args: starmap data json, render params json, output png path. See `starmap::RenderParams`.
/// Returns 1 on success, null on error.
#[no_mangle]
pub unsafe extern "C" fn render_starmap_ffi(
    argc: byondapi::sys::u4c,
    argv: *mut byondapi::value::ByondValue,
) -> byondapi::value::ByondValue {
    setup_panic_handler();
    let args = unsafe { ::byondapi::parse_args(argc, argv) };
    let arg = |i: usize| args.get(i).map(ByondValue::clone).unwrap_or_default();
    match render_starmap(arg(0), arg(1), arg(2)) {
        Ok(val) => val,
        Err(info) => {
            crate::dm_call_stack_trace(format!(
                "RUST BAPI ERROR render_starmap_ffi() \n {info:#?}"
            ));
            ByondValue::null()
        }
    }
}

/// Not to be called from the game server; used by `tools/bapi/starmap.ps1`.
/// Renders all starmap variants from `tools/bapi/starmap_variants.jsonc` into `out_dir`.
/// Returns the number of rendered files, or -1 on error (printed to stderr).
///
/// # Safety
/// Both args must be valid null-terminated C strings.
#[no_mangle]
pub unsafe extern "system" fn starmap_variants_ffi(
    repo_root: *const libc::c_char,
    out_dir: *const libc::c_char,
) -> i32 {
    let repo_root = unsafe { std::ffi::CStr::from_ptr(repo_root) }.to_string_lossy();
    let out_dir = unsafe { std::ffi::CStr::from_ptr(out_dir) }.to_string_lossy();
    match starmap::variants::render_variants(
        std::path::Path::new(repo_root.as_ref()),
        std::path::Path::new(out_dir.as_ref()),
    ) {
        Ok(rendered) => {
            for path in &rendered {
                println!("rendered: {}", path.display());
            }
            rendered.len() as i32
        }
        Err(info) => {
            eprintln!("starmap variants render failed:\n{info:?}");
            -1
        }
    }
}

fn render_starmap(
    data: ByondValue,
    params: ByondValue,
    out_path: ByondValue,
) -> eyre::Result<ByondValue> {
    let data = data.get_string().wrap_err("data arg is not a string")?;
    let params = params.get_string().wrap_err("params arg is not a string")?;
    let out_path = out_path
        .get_string()
        .wrap_err("out_path arg is not a string")?;
    starmap::render_to_file(&data, &params, &out_path)?;
    Ok(ByondValue::new_num(1.0))
}

///
#[no_mangle]
pub unsafe extern "C" fn read_dmm_file_ffi(
    argc: byondapi::sys::u4c,
    argv: *mut byondapi::value::ByondValue,
) -> byondapi::value::ByondValue {
    setup_panic_handler();
    let args = unsafe { ::byondapi::parse_args(argc, argv) };
    match read_dmm_file(args.get(0).map(ByondValue::clone).unwrap_or_default()) {
        Ok(val) => val,
        Err(info) => {
            crate::dm_call_stack_trace(format!("RUST BAPI ERROR read_dmm_file_ffi() \n {info:#?}"));
            ByondValue::null()
        }
    }
}

///
fn read_dmm_file(path: ByondValue) -> eyre::Result<ByondValue> {
    setup_panic_handler();

    let path: String = path
        .get_string()
        .wrap_err(format!("path arg is not a string: {:?}", path))?;
    let path: std::path::PathBuf = path
        .clone()
        .try_into()
        .wrap_err(format!("path arg is not a valid file path: {}", path))?;

    // just return null if path is bad for whatever reason
    if !path.is_file() || !path.exists() {
        return Ok(ByondValue::null());
    }

    // read file and parse with spacemandmm
    let mut dmm = dmmtools::dmm::Map::from_file(&path).wrap_err(format!(
        "spacemandmm parsing error; dmm file path: {path:?}; see error from spacemandmm below for more information"
    ))?;

    // do mapmanip if defined for this dmm
    let path_mapmanip_config = {
        let mut p = path.clone();
        p.set_extension("jsonc");
        p
    };
    if path_mapmanip_config.exists() {
        // get path for dir of this dmm
        let path_dir = path.parent().wrap_err("no parent")?;
        // parse config
        let config = crate::mapmanip::mapmanip_config_parse(&path_mapmanip_config).wrap_err(
            format!("config parse fail; path: {:?}", path_mapmanip_config),
        )?;
        // do actual map manipulation
        dmm = crate::mapmanip::mapmanip(path_dir, dmm, &config)
            .wrap_err(format!("mapmanip fail; dmm file path: {path:?}"))?;
    }

    // convert the map back to a string
    let dmm = crate::mapmanip::core::map_to_string(&dmm).wrap_err(format!(
        "error in converting map back to string; dmm file path: {path:?}"
    ))?;

    // and return it
    Ok(ByondValue::new_str(dmm)?)
}

/// To be used by the `tools/bapi/mapmanip.ps1` script.
/// Not to be called from the game server, so bad error-handling is fine.
/// This should run map manipulations on every `.dmm` map that has a `.jsonc` config file,
/// and write it to a `.mapmanipout.dmm` file in the same location.
/// Or, if provided, run manipulations on maps in a directory from the `path_raw` argument.
#[no_mangle]
pub unsafe extern "system" fn all_mapmanip_configs_execute_ffi(c_str: *const libc::c_char) {
    let maps_path = if c_str.is_null() {
        // just do all maps
        "../../maps".to_string()
    } else {
        // try to safely parse the argument
        let c_str = unsafe { std::ffi::CStr::from_ptr(c_str) };

        match c_str.to_str() {
            Ok(s) if !s.trim().is_empty() => {
                let input_path = std::path::Path::new(s.trim());
                if input_path.is_absolute() {
                    input_path.to_string_lossy().into_owned()
                } else {
                    let mut resolved = std::path::PathBuf::from("../../");
                    resolved.push(input_path);
                    resolved.to_string_lossy().into_owned()
                }
            }
            _ => "../../maps".to_string(),
        }
    };

    let mapmanip_configs = walkdir::WalkDir::new(maps_path)
        .into_iter()
        .map(|d| d.unwrap().path().to_owned())
        .filter(|p| p.extension().is_some())
        .filter(|p| p.extension().unwrap() == "jsonc")
        .collect_vec();
    assert_ne!(mapmanip_configs.len(), 0);

    for config_path in mapmanip_configs {
        let dmm_path = {
            let mut p = config_path.clone();
            p.set_extension("dmm");
            p
        };

        if !dmm_path.exists() {
            continue;
        }

        let path_dir: &std::path::Path = dmm_path.parent().unwrap();

        let mut dmm = dmmtools::dmm::Map::from_file(&dmm_path).unwrap();

        let config = crate::mapmanip::mapmanip_config_parse(&config_path).unwrap();

        dmm = crate::mapmanip::mapmanip(path_dir, dmm, &config).unwrap();

        let dmm = crate::mapmanip::core::map_to_string(&dmm).unwrap();

        let dmm_out_path = {
            let mut p = dmm_path.clone();
            p.set_extension("mapmanipout.dmm");
            p
        };
        std::fs::write(dmm_out_path, dmm).unwrap();
    }
}
