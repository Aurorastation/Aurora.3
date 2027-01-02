//! Renders the galactic starmap (`code/modules/overmap/starmap/starmap.jsonc`) to a pixel-art PNG.
//! Used by the stargazer hologram (small), the lobby title screen (large), and `tools/bapi/starmap.ps1` (wiki).
//! The interactive starmap in the navigation console is rendered by tgui instead.
//!
//! By default everything is drawn without anti-aliasing, so the result fits in with the rest of the sprites.

mod font;
pub mod variants;

use eyre::{Context, ContextCompat};
use serde::Deserialize;
use tiny_skia::{
    FillRule, Mask, MaskType, Paint, PathBuilder, Pixmap, PixmapPaint, Rect, Stroke, StrokeDash,
    Transform,
};

// ------------------------------------------------------------------- data

/// Starmap data, as in the jsonc data file. Fields not needed for rendering are ignored.
#[derive(Deserialize, Debug)]
pub struct StarmapData {
    pub grid: Grid,
    #[serde(default)]
    pub background: Option<ImageRect>,
    #[serde(default)]
    pub regions: Vec<Region>,
    #[serde(default)]
    pub pois: Vec<Poi>,
    #[serde(default)]
    pub lanes: Vec<Lane>,
    #[serde(default)]
    pub vignette: Option<Vignette>,
}

/// Darkness over parts of the map, e.g. its edges and uncharted space.
/// Drawn over the background and grid, under everything else.
#[derive(Deserialize, Debug, Default)]
pub struct Vignette {
    /// Darkens everything far from the origin.
    #[serde(default)]
    pub edge: Option<VignetteEdge>,
    /// Extra dark patches.
    #[serde(default)]
    pub voids: Vec<VignetteVoid>,
}

#[derive(Deserialize, Debug)]
pub struct VignetteEdge {
    /// Distance from the origin where the darkening starts, in LY.
    pub from: f32,
    /// Distance from the origin where the darkening reaches `opacity`, in LY.
    pub to: f32,
    pub opacity: f32,
}

#[derive(Deserialize, Debug)]
pub struct VignetteVoid {
    pub pos: [f32; 2],
    /// Radius that is fully dark (at `opacity`), in LY.
    pub inner: f32,
    /// Radius where the darkness fades out completely, in LY.
    pub outer: f32,
    pub opacity: f32,
}

impl Vignette {
    /// How dark the map is at a world position, from 0 to 1.
    fn darkness_at(&self, pos: [f32; 2]) -> f32 {
        // Smoothly goes from 0 at `a` to 1 at `b`.
        let smoothstep = |a: f32, b: f32, x: f32| {
            let t = ((x - a) / (b - a).max(0.001)).clamp(0.0, 1.0);
            t * t * (3.0 - 2.0 * t)
        };
        let mut light = 1.0;
        if let Some(edge) = &self.edge {
            let d = pos[0].hypot(pos[1]);
            light *= 1.0 - edge.opacity.clamp(0.0, 1.0) * smoothstep(edge.from, edge.to, d);
        }
        for void in &self.voids {
            let d = (pos[0] - void.pos[0]).hypot(pos[1] - void.pos[1]);
            light *= 1.0
                - void.opacity.clamp(0.0, 1.0) * (1.0 - smoothstep(void.inner, void.outer, d));
        }
        1.0 - light
    }
}

#[derive(Deserialize, Debug)]
pub struct Grid {
    pub spacing: f32,
    pub major_every: f32,
    /// Distance rings around the origin, in LY.
    #[serde(default)]
    pub rings: Vec<f32>,
}

#[derive(Deserialize, Debug)]
pub struct Region {
    pub name: String,
    /// Shorter name, used where space is tight. Falls back to `name`.
    #[serde(default)]
    pub short_name: Option<String>,
    pub color: String,
    /// Where to put the region's name. Falls back to the average of the points.
    #[serde(default)]
    pub label_at: Option<[f32; 2]>,
    pub points: Vec<[f32; 2]>,
    /// Whether to fill the region with diagonal stripes, instead of a flat fill.
    #[serde(default, deserialize_with = "dm_bool")]
    pub hatch: bool,
    /// Optional svg emblem, drawn faded out over the region.
    #[serde(default)]
    pub emblem: Option<ImageRect>,
}

/// An image placed on the map, like the background or a region emblem.
#[derive(Deserialize, Debug)]
pub struct ImageRect {
    /// Path of the image, relative to `RenderParams::asset_root`.
    pub image: String,
    /// Top-left corner, in LY.
    pub x: f32,
    pub y: f32,
    /// Size, in LY.
    pub width: f32,
    pub height: f32,
    /// Opacity; defaults to 1 for the background and `EMBLEM_OPACITY` for emblems.
    #[serde(default)]
    pub opacity: Option<f32>,
}

#[derive(Deserialize, Debug)]
pub struct Poi {
    pub id: String,
    pub name: String,
    #[serde(rename = "type")]
    pub kind: String,
    pub pos: [f32; 2],
    /// Whether this is a national capital, drawn as a star.
    #[serde(default, deserialize_with = "dm_bool")]
    pub capital: bool,
}

/// A travel route between POIs.
#[derive(Deserialize, Debug)]
pub struct Lane {
    /// POI id.
    pub from: String,
    pub to: LaneEnd,
    /// "warp" (default), "frontier", "bluespace" or "gate".
    #[serde(rename = "type", default)]
    pub kind: Option<String>,
}

/// Where a lane ends: a POI id, or a position in LY for routes leading off the map.
#[derive(Deserialize, Debug)]
#[serde(untagged)]
pub enum LaneEnd {
    Poi(String),
    Pos([f32; 2]),
}

/// Extra text to draw on top of everything, e.g. captions.
#[derive(Deserialize, Debug)]
pub struct TextParams {
    pub text: String,
    pub x: i32,
    pub y: i32,
    /// "#rrggbb", defaults to the title color.
    #[serde(default)]
    pub color: Option<String>,
    /// "left" (default), "center" or "right"; relative to `x`.
    #[serde(default)]
    pub align: Option<String>,
}

/// How to render the starmap. Everything optional defaults to the small stargazer hologram style.
#[derive(Deserialize, Debug)]
pub struct RenderParams {
    /// Center of the view, in LY. Also where the "current position" marker is drawn.
    pub center: [f32; 2],
    /// How many LY are visible from the center to the edge of `radius_px`.
    pub radius_ly: f32,
    /// Radius of the view, in pixels.
    pub radius_px: f32,
    /// Output image size, in pixels.
    pub width: u32,
    pub height: u32,
    /// Pixel position of the view center in the output image. Defaults to the image center.
    #[serde(default)]
    pub origin_px: Option<[f32; 2]>,
    /// Vertical scale, to fake perspective. 1 is no squashing.
    #[serde(default = "default_squash")]
    pub squash: f32,
    /// Size multiplier for text, markers and outlines, for bigger renders.
    #[serde(default = "default_pixel_scale")]
    pub pixel_scale: i32,
    /// Background fill color, "#rrggbb". Transparent if not set.
    #[serde(default)]
    pub background: Option<String>,
    /// How many background stars to scatter. Deterministic, so the same params give the same image.
    #[serde(default)]
    pub stars: u32,
    /// Optional PNG path; the map (but not the title) is masked by its alpha. Must be the same size as the output.
    #[serde(default)]
    pub mask: Option<String>,
    /// Optional PNG path, drawn over everything except the title and `texts`. Must be the same size as the output.
    #[serde(default)]
    pub overlay: Option<String>,
    /// How many of the nearest POIs get a name label.
    #[serde(default = "default_labels")]
    pub labels: usize,
    /// Whether named areas ("area" type POIs) can get labels too.
    #[serde(default, deserialize_with = "dm_bool")]
    pub label_areas: bool,
    /// Whether to draw region names.
    #[serde(default, deserialize_with = "dm_bool")]
    pub region_labels: bool,
    /// Whether to draw the grid's distance rings around the origin.
    #[serde(default, deserialize_with = "dm_bool")]
    pub rings: bool,
    /// How many of the nearest POIs get a dashed line from the current position, labelled with the distance.
    #[serde(default)]
    pub distance_lines: usize,
    /// Pixel rects `[x, y, w, h]` where no labels are placed, e.g. under a logo in the overlay.
    #[serde(default)]
    pub reserved: Vec<[i32; 4]>,
    /// Title drawn at the top. Defaults to the name of the region containing the center, or "Unclaimed Space".
    /// An empty string draws no title.
    #[serde(default)]
    pub title: Option<String>,
    /// Y pixel position of the title's top edge.
    #[serde(default = "default_title_y")]
    pub title_y: i32,
    /// Extra text drawn on top of everything.
    #[serde(default)]
    pub texts: Vec<TextParams>,
    /// Whether to draw the current position marker at `center`.
    #[serde(default = "default_true", deserialize_with = "dm_bool")]
    pub show_position: bool,
    /// Whether to draw the data's background image, if it has one.
    #[serde(default, deserialize_with = "dm_bool")]
    pub background_image: bool,
    /// Whether to draw the region emblems.
    #[serde(default = "default_true", deserialize_with = "dm_bool")]
    pub emblems: bool,
    /// Directory that image paths in the data are relative to. Defaults to the current directory,
    /// which is the repo root when running in game.
    #[serde(default)]
    pub asset_root: Option<String>,
    /// Whether to draw the travel lanes between POIs.
    #[serde(default = "default_true", deserialize_with = "dm_bool")]
    pub lanes: bool,
    /// Whether to draw the coordinate grid.
    #[serde(default = "default_true", deserialize_with = "dm_bool")]
    pub show_grid: bool,
    /// Whether to smooth the edges of region outlines, rings and lines. Off for a pixel-art look.
    #[serde(default, deserialize_with = "dm_bool")]
    pub anti_alias: bool,
}

fn default_true() -> bool {
    true
}

/// DM has no real booleans (`TRUE` is just `1`, and is json encoded as such), so accept numbers too.
/// Note that this applies to the starmap data too, as DM decodes and re-encodes it before passing it here.
fn dm_bool<'de, D: serde::Deserializer<'de>>(deserializer: D) -> Result<bool, D::Error> {
    #[derive(Deserialize)]
    #[serde(untagged)]
    enum BoolOrNumber {
        Bool(bool),
        Number(f64),
    }
    Ok(match BoolOrNumber::deserialize(deserializer)? {
        BoolOrNumber::Bool(value) => value,
        BoolOrNumber::Number(value) => value != 0.0,
    })
}

fn default_squash() -> f32 {
    1.0
}
fn default_pixel_scale() -> i32 {
    1
}
fn default_labels() -> usize {
    3
}
fn default_title_y() -> i32 {
    2
}

// ------------------------------------------------------------------- colors

type Rgba = (u8, u8, u8, u8);

const COLOR_GRID_MINOR: Rgba = (80, 120, 220, 40);
const COLOR_GRID_MAJOR: Rgba = (110, 150, 230, 80);
const COLOR_RING: Rgba = (200, 210, 255, 110);
const COLOR_PLANET: Rgba = (230, 245, 255, 255);
const COLOR_STAR: Rgba = (255, 224, 112, 255);
const COLOR_STATION: Rgba = (64, 224, 255, 255);
const COLOR_AREA: Rgba = (140, 255, 150, 255);
const COLOR_POSITION: Rgba = (255, 90, 74, 255);
const COLOR_DISTANCE_LINE: Rgba = (255, 90, 74, 170);
const COLOR_LANE_WARP: Rgba = (200, 215, 255, 70);
const COLOR_LANE_FRONTIER: Rgba = (200, 215, 255, 55);
const COLOR_LANE_ARROW: Rgba = (200, 215, 255, 120);
const COLOR_CAPITAL: Rgba = (255, 244, 214, 255);
const COLOR_LANE_BLUESPACE: Rgba = (70, 110, 255, 190);
const COLOR_LANE_GATE: Rgba = (90, 150, 255, 220);
const COLOR_LABEL: Rgba = (160, 220, 255, 255);
const COLOR_TITLE: Rgba = (255, 207, 74, 255);
const COLOR_TEXT_OUTLINE: Rgba = (12, 10, 24, 255);
const REGION_FILL_ALPHA: u8 = 40;
/// Alpha of the stripes of hatched regions.
const REGION_HATCH_ALPHA: u8 = 110;
/// Default opacity of region emblems.
const EMBLEM_OPACITY: f32 = 0.25;
const REGION_OUTLINE_ALPHA: u8 = 210;
const REGION_LABEL_ALPHA: u8 = 230;
/// Mask alpha at or above which a pixel counts as visible, for label placement.
/// The hologram dome fades out at its edges, so partially masked labels would be unreadable.
const MASK_VISIBLE_ALPHA: u8 = 200;
/// Maximum output width or height, in pixels.
const MAX_SIZE: u32 = 4096;

fn parse_hex_color(hex: &str) -> eyre::Result<(u8, u8, u8)> {
    let hex = hex.trim_start_matches('#');
    eyre::ensure!(hex.len() == 6, "color must be #rrggbb, got: {hex}");
    let channel = |i: usize| u8::from_str_radix(&hex[i..i + 2], 16);
    Ok((channel(0)?, channel(2)?, channel(4)?))
}

fn paint(color: Rgba) -> Paint<'static> {
    paint_aa(color, false)
}

fn paint_aa(color: Rgba, anti_alias: bool) -> Paint<'static> {
    let mut paint = Paint::default();
    paint.set_color_rgba8(color.0, color.1, color.2, color.3);
    paint.anti_alias = anti_alias;
    paint
}

// ------------------------------------------------------------------- helpers

/// Maps world coordinates (LY) to pixel coordinates.
struct Projection {
    center: [f32; 2],
    origin: [f32; 2],
    scale: f32,
    squash: f32,
}

impl Projection {
    fn to_px(&self, pos: [f32; 2]) -> (f32, f32) {
        (
            self.origin[0] + (pos[0] - self.center[0]) * self.scale,
            self.origin[1] - (pos[1] - self.center[1]) * self.scale * self.squash,
        )
    }

    fn to_px_i(&self, pos: [f32; 2]) -> (i32, i32) {
        let (x, y) = self.to_px(pos);
        (x.floor() as i32, y.floor() as i32)
    }

    fn to_world(&self, x: f32, y: f32) -> [f32; 2] {
        [
            self.center[0] + (x - self.origin[0]) / self.scale,
            self.center[1] - (y - self.origin[1]) / (self.scale * self.squash),
        ]
    }
}

/// Ray casting point-in-polygon test.
fn point_in_polygon(point: [f32; 2], polygon: &[[f32; 2]]) -> bool {
    let mut inside = false;
    let mut j = polygon.len().wrapping_sub(1);
    for i in 0..polygon.len() {
        let (xi, yi) = (polygon[i][0], polygon[i][1]);
        let (xj, yj) = (polygon[j][0], polygon[j][1]);
        if (yi > point[1]) != (yj > point[1])
            && point[0] < (xj - xi) * (point[1] - yi) / (yj - yi) + xi
        {
            inside = !inside;
        }
        j = i;
    }
    inside
}

/// Closed polygon through the points, same as the tgui starmap does.
fn polygon_path(points: &[(f32, f32)]) -> Option<tiny_skia::Path> {
    if points.len() < 3 {
        return None;
    }
    let mut pb = PathBuilder::new();
    pb.move_to(points[0].0, points[0].1);
    for point in &points[1..] {
        pb.line_to(point.0, point.1);
    }
    pb.close();
    pb.finish()
}

/// Resolves an image path from the data against `asset_root`.
fn asset_path(params: &RenderParams, path: &str) -> std::path::PathBuf {
    match &params.asset_root {
        Some(root) => std::path::Path::new(root).join(path),
        None => std::path::PathBuf::from(path),
    }
}

/// Pixel transform mapping a `width` x `height` image onto the map area of `rect`.
fn image_transform(proj: &Projection, rect: &ImageRect, width: f32, height: f32) -> Transform {
    let (x, y) = proj.to_px([rect.x, rect.y]);
    let sx = rect.width * proj.scale / width;
    let sy = rect.height * proj.scale * proj.squash / height;
    Transform::from_row(sx, 0.0, 0.0, sy, x, y)
}

/// Draws a png image onto the map area of `rect`.
fn draw_png(
    map: &mut Pixmap,
    proj: &Projection,
    params: &RenderParams,
    rect: &ImageRect,
    opacity: f32,
) -> eyre::Result<()> {
    let path = asset_path(params, &rect.image);
    let image =
        Pixmap::load_png(&path).wrap_err(format!("failed to load starmap image {path:?}"))?;
    let paint = PixmapPaint {
        opacity: opacity.clamp(0.0, 1.0),
        quality: tiny_skia::FilterQuality::Bilinear,
        ..PixmapPaint::default()
    };
    let transform = image_transform(proj, rect, image.width() as f32, image.height() as f32);
    map.draw_pixmap(0, 0, image.as_ref(), &paint, transform, None);
    Ok(())
}

/// Draws an svg image onto the map area of `rect`.
fn draw_svg(
    map: &mut Pixmap,
    proj: &Projection,
    params: &RenderParams,
    rect: &ImageRect,
    opacity: f32,
) -> eyre::Result<()> {
    let path = asset_path(params, &rect.image);
    let svg = std::fs::read(&path).wrap_err(format!("failed to read starmap image {path:?}"))?;
    let tree = resvg::usvg::Tree::from_data(&svg, &resvg::usvg::Options::default())
        .wrap_err(format!("failed to parse svg {path:?}"))?;
    let size = tree.size();
    let transform = image_transform(proj, rect, size.width(), size.height());
    // Rendered on its own layer, covering only the visible part of the image,
    // so the opacity applies to the emblem as a whole.
    let (x0, y0) = proj.to_px([rect.x, rect.y]);
    let (x1, y1) = proj.to_px([rect.x + rect.width, rect.y - rect.height]);
    let left = (x0.min(x1).floor() as i32).max(0);
    let top = (y0.min(y1).floor() as i32).max(0);
    let right = (x0.max(x1).ceil() as i32).min(map.width() as i32);
    let bottom = (y0.max(y1).ceil() as i32).min(map.height() as i32);
    if right <= left || bottom <= top {
        return Ok(());
    }
    let mut layer = Pixmap::new((right - left) as u32, (bottom - top) as u32)
        .wrap_err("failed to allocate pixmap")?;
    resvg::render(
        &tree,
        transform.post_translate(-left as f32, -top as f32),
        &mut layer.as_mut(),
    );
    let paint = PixmapPaint {
        opacity: opacity.clamp(0.0, 1.0),
        ..PixmapPaint::default()
    };
    map.draw_pixmap(
        left,
        top,
        layer.as_ref(),
        &paint,
        Transform::identity(),
        None,
    );
    Ok(())
}

/// Fills the path with diagonal stripes, `spacing` pixels apart.
fn hatch_path(
    map: &mut Pixmap,
    path: &tiny_skia::Path,
    color: Rgba,
    spacing: f32,
    width: f32,
    aa: bool,
) {
    let Some(mut mask) = Mask::new(map.width(), map.height()) else {
        return;
    };
    mask.fill_path(path, FillRule::Winding, aa, Transform::identity());
    let bounds = path.bounds();
    let (top, bottom) = (bounds.top() - 1.0, bounds.bottom() + 1.0);
    // Lines going up and to the right (x + y = k), on a fixed grid so neighbouring regions line up.
    let mut pb = PathBuilder::new();
    let mut k = ((bounds.left() + top) / spacing).floor() * spacing;
    while k <= bounds.right() + bottom {
        pb.move_to(k - bottom, bottom);
        pb.line_to(k - top, top);
        k += spacing;
    }
    if let Some(stripes) = pb.finish() {
        let stroke = Stroke {
            width,
            ..Stroke::default()
        };
        map.stroke_path(
            &stripes,
            &paint_aa(color, aa),
            &stroke,
            Transform::identity(),
            Some(&mask),
        );
    }
}

/// Darkens the map by the vignette. Without anti-aliasing, the gradient is quantized and
/// ordered-dithered in `s` sized pixels, to fit the pixel-art look.
fn draw_vignette(map: &mut Pixmap, proj: &Projection, vignette: &Vignette, s: i32, aa: bool) {
    const BAYER: [[f32; 4]; 4] = [
        [0.0, 8.0, 2.0, 10.0],
        [12.0, 4.0, 14.0, 6.0],
        [3.0, 11.0, 1.0, 9.0],
        [15.0, 7.0, 13.0, 5.0],
    ];
    const LEVELS: f32 = 8.0;
    let s = s.max(1) as u32;
    let width = map.width();
    let pixels = map.pixels_mut();
    for (i, pixel) in pixels.iter_mut().enumerate() {
        let (x, y) = (i as u32 % width, i as u32 / width);
        let mut darkness = if aa {
            vignette.darkness_at(proj.to_world(x as f32 + 0.5, y as f32 + 0.5))
        } else {
            // Sampled once per (scaled) pixel, so the dither is made of whole pixels.
            let (bx, by) = (x / s, y / s);
            let level = vignette.darkness_at(proj.to_world(
                (bx * s) as f32 + s as f32 / 2.0,
                (by * s) as f32 + s as f32 / 2.0,
            )) * LEVELS;
            let threshold = (BAYER[(by % 4) as usize][(bx % 4) as usize] + 0.5) / 16.0;
            let step = if level.fract() > threshold {
                level.ceil()
            } else {
                level.floor()
            };
            step / LEVELS
        };
        darkness = darkness.clamp(0.0, 1.0);
        if darkness <= 0.0 {
            continue;
        }
        // Black drawn over the (premultiplied) pixel with `darkness` alpha.
        let keep = 1.0 - darkness;
        let scale = |c: u8| (c as f32 * keep).round() as u8;
        let a = (pixel.alpha() as f32 * keep + 255.0 * darkness).round() as u8;
        if let Some(p) = tiny_skia::PremultipliedColorU8::from_rgba(
            scale(pixel.red()),
            scale(pixel.green()),
            scale(pixel.blue()),
            a,
        ) {
            *pixel = p;
        }
    }
}

/// Draws a 5x5 (times scale) pixel star, centered on the 2x2 POI dot at (x, y), with a dark outline.
fn draw_capital_star(pixmap: &mut Pixmap, x: i32, y: i32, s: i32) {
    const STAR: [u8; 5] = [0b00100, 0b11111, 0b01110, 0b01010, 0b10001];
    let (left, top) = (x - 2 * s + s / 2, y - 2 * s + s / 2);
    for pass in 0..2 {
        for (row, bits) in STAR.iter().enumerate() {
            for col in 0..5 {
                if bits & (1 << (4 - col)) == 0 {
                    continue;
                }
                let (px, py) = (left + col * s, top + row as i32 * s);
                if pass == 0 {
                    fill_px(pixmap, px - s, py, 3 * s, s, COLOR_TEXT_OUTLINE);
                    fill_px(pixmap, px, py - s, s, 3 * s, COLOR_TEXT_OUTLINE);
                } else {
                    fill_px(pixmap, px, py, s, s, COLOR_CAPITAL);
                }
            }
        }
    }
}

fn fill_px(pixmap: &mut Pixmap, x: i32, y: i32, w: i32, h: i32, color: Rgba) {
    if let Some(rect) = Rect::from_xywh(x as f32, y as f32, w as f32, h as f32) {
        pixmap.fill_rect(rect, &paint(color), Transform::identity(), None);
    }
}

fn load_png_sized(path: &str, width: u32, height: u32, what: &str) -> eyre::Result<Pixmap> {
    let pixmap = Pixmap::load_png(path).wrap_err(format!("failed to load {what} png: {path}"))?;
    eyre::ensure!(
        pixmap.width() == width && pixmap.height() == height,
        "{what} size {}x{} does not match output size {width}x{height}",
        pixmap.width(),
        pixmap.height()
    );
    Ok(pixmap)
}

/// Pixel-font text, scaled up by an integer factor.
struct Text<'a> {
    text: &'a str,
    scale: i32,
}

impl Text<'_> {
    fn width(&self) -> i32 {
        font::text_width(self.text) * self.scale
    }

    fn height(&self) -> i32 {
        font::GLYPH_HEIGHT * self.scale
    }

    /// Draws the text with an outline, top-left corner at (x, y).
    fn draw(&self, pixmap: &mut Pixmap, x: i32, y: i32, color: Rgba) {
        let s = self.scale;
        font::for_each_pixel(self.text, 0, 0, |px, py| {
            let (px, py) = (x + px * s, y + py * s);
            fill_px(pixmap, px - s, py, 3 * s, s, COLOR_TEXT_OUTLINE);
            fill_px(pixmap, px, py - s, s, 3 * s, COLOR_TEXT_OUTLINE);
        });
        font::for_each_pixel(self.text, 0, 0, |px, py| {
            fill_px(pixmap, x + px * s, y + py * s, s, s, color)
        });
    }
}

/// Pixel rect `(x, y, w, h)`.
type PxRect = (i32, i32, i32, i32);

fn rects_overlap(a: PxRect, b: PxRect) -> bool {
    a.0 < b.0 + b.2 && b.0 < a.0 + a.2 && a.1 < b.1 + b.3 && b.1 < a.1 + a.3
}

/// Keeps track of where text has been placed, so labels don't overlap each other or reserved areas,
/// and are not placed where the mask hides them.
struct LabelPlacer<'a> {
    taken: Vec<PxRect>,
    width: i32,
    height: i32,
    mask: Option<&'a Mask>,
}

impl LabelPlacer<'_> {
    fn is_visible(&self, x: i32, y: i32) -> bool {
        x >= 0
            && y >= 0
            && x < self.width
            && y < self.height
            && self
                .mask
                .map(|m| m.data()[(y * self.width + x) as usize] >= MASK_VISIBLE_ALPHA)
                .unwrap_or(true)
    }

    /// Tries to reserve space for text with its top-left corner at (x, y).
    /// Returns false, reserving nothing, if it would overlap something or not be fully visible.
    fn try_place(&mut self, text: &Text, x: i32, y: i32) -> bool {
        let pad = text.scale;
        let rect = (
            x - pad,
            y - pad,
            text.width() + 2 * pad,
            text.height() + 2 * pad,
        );
        let (right, bottom) = (x + text.width() - 1, y + text.height() - 1);
        let fully_visible = [(x, y), (right, y), (x, bottom), (right, bottom)]
            .iter()
            .all(|&(x, y)| self.is_visible(x, y));
        if !fully_visible || self.taken.iter().any(|t| rects_overlap(rect, *t)) {
            return false;
        }
        self.taken.push(rect);
        true
    }
}

/// Small deterministic PRNG, so the same params always give the same image.
struct Rng(u64);

impl Rng {
    /// Returns a float in [0, 1).
    fn next(&mut self) -> f32 {
        self.0 = self
            .0
            .wrapping_mul(6364136223846793005)
            .wrapping_add(1442695040888963407);
        (self.0 >> 40) as f32 / (1u64 << 24) as f32
    }
}

// ------------------------------------------------------------------- rendering

/// Renders the starmap to a new pixmap.
pub fn render(data: &StarmapData, params: &RenderParams) -> eyre::Result<Pixmap> {
    let (width, height) = (params.width, params.height);
    let (width_i, height_i) = (width as i32, height as i32);
    eyre::ensure!(
        width > 0 && height > 0 && width <= MAX_SIZE && height <= MAX_SIZE,
        "invalid image size {width}x{height}"
    );
    eyre::ensure!(
        params.radius_ly > 0.0 && params.radius_px > 0.0,
        "radius_ly and radius_px must be positive"
    );
    let s = params.pixel_scale.clamp(1, 8);
    let aa = params.anti_alias;

    let proj = Projection {
        center: params.center,
        origin: params
            .origin_px
            .unwrap_or([width as f32 / 2.0, height as f32 / 2.0]),
        scale: params.radius_px / params.radius_ly,
        squash: params.squash,
    };

    let mask = match &params.mask {
        Some(path) => {
            let mask_pixmap = load_png_sized(path, width, height, "mask")?;
            Some(Mask::from_pixmap(mask_pixmap.as_ref(), MaskType::Alpha))
        }
        None => None,
    };

    // The map itself is drawn on its own layer, so it can be masked separately from the title.
    let mut map = Pixmap::new(width, height).wrap_err("failed to allocate pixmap")?;

    // Background and stars.
    if let Some(background) = &params.background {
        let (r, g, b) = parse_hex_color(background).wrap_err("invalid background color")?;
        map.fill(tiny_skia::Color::from_rgba8(r, g, b, 255));
    }
    if params.background_image {
        if let Some(background) = &data.background {
            draw_png(
                &mut map,
                &proj,
                params,
                background,
                background.opacity.unwrap_or(1.0),
            )?;
        }
    }
    let mut rng = Rng(1337);
    for _ in 0..params.stars {
        let x = (rng.next() * width as f32) as i32;
        let y = (rng.next() * height as f32) as i32;
        let alpha = (40.0 + rng.next() * 160.0) as u8;
        let size = if rng.next() > 0.93 { s } else { 1 };
        fill_px(&mut map, x, y, size, size, (255, 255, 255, alpha));
    }

    // Grid. Skips lines so they are at least 4 pixels (times scale) apart.
    let spacing = data.grid.spacing.max(0.01);
    let step = spacing * ((4 * s) as f32 / (spacing * proj.scale)).ceil().max(1.0);
    let major = spacing * data.grid.major_every.max(1.0);
    let view_ly = (width.max(height) as f32) / proj.scale / proj.squash.min(1.0);
    let first = ((params.center[0].min(params.center[1]) - view_ly) / step).floor() as i32;
    let last = ((params.center[0].max(params.center[1]) + view_ly) / step).ceil() as i32;
    for i in (first..=last).filter(|_| params.show_grid) {
        let world = i as f32 * step;
        let is_major = ((world / major).round() * major - world).abs() < step * 0.01;
        let color = if is_major {
            COLOR_GRID_MAJOR
        } else {
            COLOR_GRID_MINOR
        };
        let (x, _) = proj.to_px_i([world, 0.0]);
        let (_, y) = proj.to_px_i([0.0, world]);
        if (0..width_i).contains(&x) {
            fill_px(&mut map, x, 0, 1, height_i, color);
        }
        if (0..height_i).contains(&y) {
            fill_px(&mut map, 0, y, width_i, 1, color);
        }
    }

    // Darkness over the edges of the map and uncharted space.
    if let Some(vignette) = &data.vignette {
        draw_vignette(&mut map, &proj, vignette, s, aa);
    }

    let stroke = Stroke {
        width: s as f32,
        ..Stroke::default()
    };

    // Distance rings around the origin.
    if params.rings {
        let (ox, oy) = proj.to_px([0.0, 0.0]);
        for ring in &data.grid.rings {
            let (rx, ry) = (ring * proj.scale, ring * proj.scale * proj.squash);
            if let Some(path) = Rect::from_xywh(ox - rx, oy - ry, 2.0 * rx, 2.0 * ry)
                .and_then(PathBuilder::from_oval)
            {
                map.stroke_path(
                    &path,
                    &paint_aa(COLOR_RING, aa),
                    &stroke,
                    Transform::identity(),
                    None,
                );
            }
        }
    }

    // Regions.
    for region in &data.regions {
        let (r, g, b) = parse_hex_color(&region.color)
            .wrap_err(format!("region '{}' has an invalid color", region.name))?;
        let points: Vec<_> = region.points.iter().map(|p| proj.to_px(*p)).collect();
        if let Some(path) = polygon_path(&points) {
            if region.hatch {
                hatch_path(
                    &mut map,
                    &path,
                    (r, g, b, REGION_HATCH_ALPHA),
                    (5 * s) as f32,
                    (2 * s) as f32,
                    aa,
                );
            } else {
                map.fill_path(
                    &path,
                    &paint_aa((r, g, b, REGION_FILL_ALPHA), aa),
                    FillRule::Winding,
                    Transform::identity(),
                    None,
                );
            }
            map.stroke_path(
                &path,
                &paint_aa((r, g, b, REGION_OUTLINE_ALPHA), aa),
                &stroke,
                Transform::identity(),
                None,
            );
        }
    }

    // Region emblems, over the regions.
    if params.emblems {
        for region in &data.regions {
            if let Some(emblem) = &region.emblem {
                draw_svg(
                    &mut map,
                    &proj,
                    params,
                    emblem,
                    emblem.opacity.unwrap_or(EMBLEM_OPACITY),
                )
                .wrap_err(format!(
                    "failed to draw the emblem of region '{}'",
                    region.name
                ))?;
            }
        }
    }

    // Travel lanes. Lanes referencing unknown POIs are skipped; the DM unit test catches those.
    if params.lanes {
        let pos_by_id: std::collections::HashMap<&str, [f32; 2]> =
            data.pois.iter().map(|p| (p.id.as_str(), p.pos)).collect();
        let solid = Stroke {
            width: s as f32,
            ..Stroke::default()
        };
        let dashed = Stroke {
            width: s as f32,
            dash: StrokeDash::new(vec![3.0 * s as f32, 2.0 * s as f32], 0.0),
            ..Stroke::default()
        };
        for lane in &data.lanes {
            let Some(&from) = pos_by_id.get(lane.from.as_str()) else {
                continue;
            };
            let to = match &lane.to {
                LaneEnd::Poi(id) => match pos_by_id.get(id.as_str()) {
                    Some(&pos) => pos,
                    None => continue,
                },
                LaneEnd::Pos(pos) => *pos,
            };
            let (color, stroke) = match lane.kind.as_deref() {
                Some("frontier") => (COLOR_LANE_FRONTIER, &dashed),
                Some("bluespace") => (COLOR_LANE_BLUESPACE, &dashed),
                Some("gate") => (COLOR_LANE_GATE, &solid),
                _ => (COLOR_LANE_WARP, &solid),
            };
            let (x0, y0) = proj.to_px(from);
            let (x1, y1) = proj.to_px(to);
            let mut pb = PathBuilder::new();
            pb.move_to(x0, y0);
            pb.line_to(x1, y1);
            if let Some(path) = pb.finish() {
                map.stroke_path(
                    &path,
                    &paint_aa(color, aa),
                    stroke,
                    Transform::identity(),
                    None,
                );
            }
            // Frontier routes lead off the map, so they get an arrowhead at their far end.
            if lane.kind.as_deref() == Some("frontier") {
                let (dx, dy) = (x1 - x0, y1 - y0);
                let length = dx.hypot(dy);
                if length > 0.0 {
                    let (ux, uy) = (dx / length, dy / length);
                    let size = (4 * s) as f32;
                    // Two barbs, 30 degrees off the line, pointing back from the tip.
                    let (cos, sin) = (30f32.to_radians().cos(), 30f32.to_radians().sin());
                    let mut pb = PathBuilder::new();
                    for side in [-1.0, 1.0] {
                        let bx = -(ux * cos - uy * sin * side);
                        let by = -(uy * cos + ux * sin * side);
                        pb.move_to(x1, y1);
                        pb.line_to(x1 + bx * size, y1 + by * size);
                    }
                    if let Some(path) = pb.finish() {
                        map.stroke_path(
                            &path,
                            &paint_aa(COLOR_LANE_ARROW, aa),
                            &solid,
                            Transform::identity(),
                            None,
                        );
                    }
                }
            }
        }
    }

    let distance = |p: &Poi| (p.pos[0] - params.center[0]).hypot(p.pos[1] - params.center[1]);
    let mut nearest: Vec<&Poi> = data.pois.iter().collect();
    nearest.sort_by(|a, b| distance(a).total_cmp(&distance(b)));
    let (cx, cy) = proj.to_px_i(params.center);

    // Dashed lines to the nearest POIs.
    let distance_lines: Vec<&Poi> = nearest
        .iter()
        .filter(|p| p.kind != "area")
        .take(params.distance_lines)
        .copied()
        .collect();
    let dash_stroke = Stroke {
        width: s as f32,
        dash: StrokeDash::new(vec![4.0 * s as f32, 3.0 * s as f32], 0.0),
        ..Stroke::default()
    };
    for poi in &distance_lines {
        let (x, y) = proj.to_px(poi.pos);
        let mut pb = PathBuilder::new();
        pb.move_to(cx as f32 + 0.5, cy as f32 + 0.5);
        pb.line_to(x, y);
        if let Some(path) = pb.finish() {
            map.stroke_path(
                &path,
                &paint_aa(COLOR_DISTANCE_LINE, aa),
                &dash_stroke,
                Transform::identity(),
                None,
            );
        }
    }

    // POIs.
    for poi in &data.pois {
        let (x, y) = proj.to_px_i(poi.pos);
        match poi.kind.as_str() {
            "area" => fill_px(&mut map, x, y, s, s, COLOR_AREA),
            "star" => fill_px(&mut map, x, y, 2 * s, 2 * s, COLOR_STAR),
            "station" => fill_px(&mut map, x, y, s, s, COLOR_STATION),
            _ if poi.capital => draw_capital_star(&mut map, x, y, s),
            _ => fill_px(&mut map, x, y, 2 * s, 2 * s, COLOR_PLANET),
        }
    }

    // Current position marker.
    if params.show_position {
        fill_px(&mut map, cx - 3 * s, cy, 7 * s, s, COLOR_POSITION);
        fill_px(&mut map, cx, cy - 3 * s, s, 7 * s, COLOR_POSITION);
    }

    // Title, computed up front so labels don't overlap it.
    let title = params.title.clone().unwrap_or_else(|| {
        data.regions
            .iter()
            .find(|r| point_in_polygon(params.center, &r.points))
            .map(|r| r.short_name.clone().unwrap_or_else(|| r.name.clone()))
            .unwrap_or_else(|| "Unclaimed Space".to_string())
    });
    // Cut the title down to fit, if needed.
    let max_chars = ((width_i - 2 + 1) / (font::ADVANCE * s)).max(0) as usize;
    let title: String = title.chars().take(max_chars).collect();
    let title_text = Text {
        text: &title,
        scale: s,
    };
    let title_x = (width_i - title_text.width()) / 2;

    // Labels. Placed in order of importance, skipping any that would overlap.
    let mut placer = LabelPlacer {
        taken: if params.show_position {
            vec![(cx - 4 * s, cy - 4 * s, 9 * s, 9 * s)]
        } else {
            vec![]
        },
        width: width_i,
        height: height_i,
        mask: mask.as_ref(),
    };
    placer
        .taken
        .extend(params.reserved.iter().map(|r| (r[0], r[1], r[2], r[3])));
    for text in &params.texts {
        // Approximate, as alignment is applied later; reserve the whole row around it.
        let w = font::text_width(&text.text) * s;
        placer
            .taken
            .push((text.x - w, text.y - s, 2 * w, (font::GLYPH_HEIGHT + 2) * s));
    }
    if !title.is_empty() {
        placer.taken.push((
            title_x - s,
            params.title_y - s,
            title_text.width() + 2 * s,
            title_text.height() + 2 * s,
        ));
    }

    // POI names, nearest first.
    let mut labelled = 0;
    for poi in nearest {
        if labelled >= params.labels {
            break;
        }
        if poi.kind == "area" && !params.label_areas {
            continue;
        }
        let (x, y) = proj.to_px_i(poi.pos);
        if !placer.is_visible(x, y) {
            continue;
        }
        let text = Text {
            text: &poi.name,
            scale: s,
        };
        // Try above the dot first, then below, right, and left.
        let centered_x = (x - text.width() / 2).clamp(s, (width_i - text.width() - s).max(s));
        let centered_y = y + s - text.height() / 2;
        let candidates = [
            (centered_x, y - text.height() - 2 * s),
            (centered_x, y + 4 * s),
            (x + 4 * s, centered_y),
            (x - text.width() - 3 * s, centered_y),
        ];
        let Some((lx, ly)) = candidates
            .into_iter()
            .find(|&(lx, ly)| placer.try_place(&text, lx, ly))
        else {
            continue;
        };
        let color = if poi.kind == "area" {
            COLOR_AREA
        } else {
            COLOR_LABEL
        };
        text.draw(&mut map, lx, ly, color);
        labelled += 1;
    }

    // Distances, at the middle of the distance lines.
    for poi in &distance_lines {
        let label = format!("{:.1} LY", distance(poi));
        let text = Text {
            text: &label,
            scale: s,
        };
        let (x, y) = proj.to_px_i([
            (poi.pos[0] + params.center[0]) / 2.0,
            (poi.pos[1] + params.center[1]) / 2.0,
        ]);
        let (lx, ly) = (x - text.width() / 2, y - text.height() / 2);
        if placer.try_place(&text, lx, ly) {
            text.draw(&mut map, lx, ly, COLOR_POSITION);
        }
    }

    // Region names, trying the full name first, then the short one.
    if params.region_labels {
        for region in &data.regions {
            let at = region.label_at.unwrap_or_else(|| {
                let n = region.points.len().max(1) as f32;
                [
                    region.points.iter().map(|p| p[0]).sum::<f32>() / n,
                    region.points.iter().map(|p| p[1]).sum::<f32>() / n,
                ]
            });
            let (x, y) = proj.to_px_i(at);
            let (r, g, b) = parse_hex_color(&region.color)?;
            let names = std::iter::once(&region.name).chain(region.short_name.as_ref());
            for name in names {
                let name = name.to_uppercase();
                let text = Text {
                    text: &name,
                    scale: s,
                };
                let (lx, ly) = (x - text.width() / 2, y - text.height() / 2);
                if placer.try_place(&text, lx, ly) {
                    text.draw(&mut map, lx, ly, (r, g, b, REGION_LABEL_ALPHA));
                    break;
                }
            }
        }
    }

    if let Some(mask) = &mask {
        map.apply_mask(mask);
    }

    // Overlay, title and texts on top, unmasked.
    let mut output = Pixmap::new(width, height).wrap_err("failed to allocate pixmap")?;
    output.draw_pixmap(
        0,
        0,
        map.as_ref(),
        &PixmapPaint::default(),
        Transform::identity(),
        None,
    );
    if let Some(path) = &params.overlay {
        let overlay = load_png_sized(path, width, height, "overlay")?;
        output.draw_pixmap(
            0,
            0,
            overlay.as_ref(),
            &PixmapPaint::default(),
            Transform::identity(),
            None,
        );
    }
    if !title.is_empty() {
        title_text.draw(&mut output, title_x, params.title_y, COLOR_TITLE);
    }
    for extra in &params.texts {
        let text = Text {
            text: &extra.text,
            scale: s,
        };
        let color = match &extra.color {
            Some(hex) => {
                let (r, g, b) = parse_hex_color(hex).wrap_err("invalid text color")?;
                (r, g, b, 255)
            }
            None => COLOR_TITLE,
        };
        let x = match extra.align.as_deref() {
            Some("center") => extra.x - text.width() / 2,
            Some("right") => extra.x - text.width(),
            _ => extra.x,
        };
        text.draw(&mut output, x, extra.y, color);
    }

    Ok(output)
}

/// Parses the data and params JSON, renders the starmap, and saves it as a PNG at `out_path`.
pub fn render_to_file(data_json: &str, params_json: &str, out_path: &str) -> eyre::Result<()> {
    let data: StarmapData =
        serde_json::from_str(data_json).wrap_err("failed to parse starmap data json")?;
    let params: RenderParams =
        serde_json::from_str(params_json).wrap_err("failed to parse starmap render params json")?;
    let pixmap = render(&data, &params)?;
    if let Some(parent) = std::path::Path::new(out_path).parent() {
        if !parent.as_os_str().is_empty() {
            std::fs::create_dir_all(parent)
                .wrap_err(format!("failed to create output dir for: {out_path}"))?;
        }
    }
    pixmap
        .save_png(out_path)
        .wrap_err(format!("failed to save starmap png: {out_path}"))?;
    Ok(())
}

#[cfg(test)]
mod test {
    use super::*;

    fn repo_data() -> String {
        let data = std::fs::read_to_string("../../code/modules/overmap/starmap/starmap.jsonc")
            .expect("failed to read starmap.jsonc");
        variants::strip_json_comments(&data)
    }

    fn render_and_check(params: &str, out: &str, size: (u32, u32)) {
        render_to_file(&repo_data(), params, out).expect("render failed");
        let pixmap = Pixmap::load_png(out).expect("output is not a valid png");
        assert_eq!((pixmap.width(), pixmap.height()), size);
    }

    /// DM decodes and re-encodes the data before passing it to bapi, which turns booleans into numbers.
    #[test]
    fn parses_dm_encoded_data() {
        fn bools_to_numbers(value: &mut serde_json::Value) {
            match value {
                serde_json::Value::Bool(b) => *value = serde_json::Value::from(*b as i32),
                serde_json::Value::Array(items) => items.iter_mut().for_each(bools_to_numbers),
                serde_json::Value::Object(map) => map.values_mut().for_each(bools_to_numbers),
                _ => {}
            }
        }
        let mut data: serde_json::Value = serde_json::from_str(&repo_data()).unwrap();
        bools_to_numbers(&mut data);
        let data: StarmapData =
            serde_json::from_value(data).expect("DM encoded starmap data failed to parse");
        assert!(data.regions.iter().any(|r| r.hatch));
        assert!(data.pois.iter().any(|p| p.capital));
    }

    /// Same params as the stargazer hologram.
    #[test]
    fn renders_stargazer() {
        let params = r#"{
            "center": [-1.5, -6], "radius_ly": 14, "radius_px": 40,
            "width": 96, "height": 96, "origin_px": [48, 44], "squash": 0.85, "title_y": 9,
            "asset_root": "../..",
            "mask": "../../icons/obj/machinery/stargazer_starmap_mask.png"
        }"#;
        render_and_check(params, "target/starmap_test_stargazer.png", (96, 96));
    }

    /// Same params as the lobby title screen, as DM json encodes them (booleans as numbers).
    #[test]
    fn renders_titlescreen() {
        let params = r##"{
            "center": [-1.5, -6], "radius_ly": 20, "radius_px": 210,
            "width": 480, "height": 480, "origin_px": [260, 250], "pixel_scale": 2, "asset_root": "../..",
            "background": "#05060d", "stars": 700, "labels": 40, "label_areas": 1,
            "region_labels": 1, "rings": 1, "distance_lines": 3, "title": "",
            "reserved": [[0, 0, 290, 110], [0, 370, 150, 110]],
            "overlay": "../../icons/misc/titlescreens/starmap/starmap_frame.png",
            "texts": [
                {"text": "Biesel", "x": 466, "y": 438, "align": "right"},
                {"text": "Position -1.5, -6.0 LY", "x": 466, "y": 454, "align": "right", "color": "#ff5a4a"}
            ]
        }"##;
        render_and_check(params, "target/starmap_test_titlescreen.png", (480, 480));
    }
}
