//! Rendering the starmap outside of the game, e.g. for the wiki.
//! Variants (sizes, styles, etc.) are defined in `tools/bapi/starmap_variants.jsonc`,
//! and rendered with `tools/bapi/starmap.ps1`.

use super::{render, RenderParams, StarmapData};
use eyre::Context;
use serde::Deserialize;
use std::path::{Path, PathBuf};

/// Strips `//` line comments and `/* */` block comments from JSONC text, turning it into plain JSON.
/// Comment markers inside strings are left alone. Same as `strip_json_comments()` in DM.
pub fn strip_json_comments(text: &str) -> String {
    let mut out = String::with_capacity(text.len());
    let mut chars = text.chars().peekable();
    let mut in_string = false;
    while let Some(c) = chars.next() {
        if in_string {
            out.push(c);
            match c {
                '\\' => {
                    if let Some(escaped) = chars.next() {
                        out.push(escaped);
                    }
                }
                '"' => in_string = false,
                _ => {}
            }
            continue;
        }
        match (c, chars.peek()) {
            ('"', _) => {
                in_string = true;
                out.push(c);
            }
            ('/', Some('/')) => {
                // Skip until the end of the line, keeping the newline.
                while chars.peek().is_some_and(|&next| next != '\n') {
                    chars.next();
                }
            }
            ('/', Some('*')) => {
                chars.next();
                let mut previous = ' ';
                for next in chars.by_ref() {
                    if previous == '*' && next == '/' {
                        break;
                    }
                    previous = next;
                }
            }
            _ => out.push(c),
        }
    }
    out
}

/// A named set of render params.
#[derive(Deserialize, Debug)]
pub struct Variant {
    /// Output file name, without the extension.
    pub name: String,
    pub params: serde_json::Value,
}

/// Path of the starmap data file, relative to the repo root.
pub const DATA_PATH: &str = "code/modules/overmap/starmap/starmap.jsonc";
/// Path of the variants file, relative to the repo root.
pub const VARIANTS_PATH: &str = "tools/bapi/starmap_variants.jsonc";

/// Reads and parses a JSONC file.
pub fn read_jsonc<T: serde::de::DeserializeOwned>(path: &Path) -> eyre::Result<T> {
    let text = std::fs::read_to_string(path).wrap_err(format!("failed to read {path:?}"))?;
    serde_json::from_str(&strip_json_comments(&text)).wrap_err(format!("failed to parse {path:?}"))
}

/// Renders every variant in the variants file to `<out_dir>/<name>.png`.
/// Relative `mask` and `overlay` paths in the variants, and image paths in the data, are resolved against `repo_root`.
/// Returns the paths of the rendered files.
pub fn render_variants(repo_root: &Path, out_dir: &Path) -> eyre::Result<Vec<PathBuf>> {
    let data: StarmapData = read_jsonc(&repo_root.join(DATA_PATH))?;
    let variants: Vec<Variant> = read_jsonc(&repo_root.join(VARIANTS_PATH))?;
    std::fs::create_dir_all(out_dir).wrap_err(format!("failed to create {out_dir:?}"))?;

    let resolve = |path: &mut Option<String>| {
        if let Some(p) = path {
            if Path::new(p.as_str()).is_relative() {
                *p = repo_root.join(&*p).to_string_lossy().into_owned();
            }
        }
    };

    let mut rendered = vec![];
    for variant in variants {
        let mut params: RenderParams = serde_json::from_value(variant.params)
            .wrap_err(format!("invalid params in variant '{}'", variant.name))?;
        resolve(&mut params.mask);
        resolve(&mut params.overlay);
        if params.asset_root.is_none() {
            params.asset_root = Some(repo_root.to_string_lossy().into_owned());
        }
        let pixmap = render(&data, &params)
            .wrap_err(format!("failed to render variant '{}'", variant.name))?;
        let out_path = out_dir.join(format!("{}.png", variant.name));
        pixmap
            .save_png(&out_path)
            .wrap_err(format!("failed to save {out_path:?}"))?;
        rendered.push(out_path);
    }
    Ok(rendered)
}

#[cfg(test)]
mod test {
    use super::*;

    #[test]
    fn strips_comments() {
        let text = r#"{ // comment
            "a": "http://example.com", /* block
            comment */ "b": "quote \" and // inside"
        }"#;
        let json: serde_json::Value = serde_json::from_str(&strip_json_comments(text)).unwrap();
        assert_eq!(json["a"], "http://example.com");
        assert_eq!(json["b"], "quote \" and // inside");
    }

    #[test]
    fn renders_all_variants() {
        let rendered = render_variants(Path::new("../.."), Path::new("target/starmap_variants"))
            .expect("render failed");
        assert!(!rendered.is_empty());
        for path in rendered {
            tiny_skia::Pixmap::load_png(&path).expect("output is not a valid png");
        }
    }
}
