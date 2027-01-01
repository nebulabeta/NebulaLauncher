//! The Nebula F9 counter: what it shows and where.
//!
//! Its figures come from [`PerfSnapshot`], measured by `overlay::perf`; its
//! layout and drawing are Nebula's own. The small view has the orbit gauge,
//! the game's own rate, the image time, the last images and three figures.
//! The full view adds the image's settings, the lows, a tile for the card
//! (with its temperature, power and clock), the processor, the memory and
//! the shaders, and what fills the video memory. A figure the computer does
//! not give is left out, never guessed.
//!
//! Drawn on the overlay's worker thread, twice a second, never on the game's.

use super::canvas::{Canvas, FontStyle, Rect, TextAlign};
use super::nebula_draw::rate_gauge;
use super::nebula_fr::{pick, tr};
use super::nebula_hud::*;
use super::theme::{GlassTheme, blend, rgba};

const CHIP_H: f32 = 17.0;
const CHIP_GAP: f32 = 4.0;
const TILE_H: f32 = 45.0;
const TILE_GAP: f32 = 7.0;

/// Places every part from top to bottom, and draws it when there is a canvas.
pub(super) fn flow(pen: &mut Pen<'_>, snap: &PerfSnapshot, theme: &GlassTheme) {
    if snap.mode == HudMode::Full { full(pen, snap, theme) } else { small(pen, snap, theme) }
}

fn small(pen: &mut Pen<'_>, snap: &PerfSnapshot, theme: &GlassTheme) {
    let s = pen.s;
    pen.gap(10.0);
    let r = pen.block(Section::Header, 14.0);
    if let Some(c) = pen.canvas.as_deref_mut() {
        stamp(c, r, s, &chips(snap)[..], theme);
    }
    pen.gap(8.0);
    let r = pen.block(Section::Hero, 58.0);
    if let Some(c) = pen.canvas.as_deref_mut() {
        hero(c, r, s, snap, theme);
    }
    pen.gap(7.0);
    let r = pen.block(Section::Graph, 22.0);
    if let Some(c) = pen.canvas.as_deref_mut() {
        bars(c, r, s, snap, theme);
    }
    pen.gap(8.0);
    let r = pen.block(Section::Lows, 26.0);
    if let Some(c) = pen.canvas.as_deref_mut() {
        let vram = snap.vram.as_ref().map_or_else(none, |v| draw_text!("{:.1}/{:.1}", gb(v.used_bytes), gb(v.budget_bytes)));
        let last = match snap.gpu_temp_c {
            Some(t) => (pick("Température", "Temperature"), draw_text!("{t} °C")),
            None => (pick("Processeur", "CPU"), percent(snap.cpu_game_pct)),
        };
        let cells = [
            (pick("Carte", "GPU"), percent(snap.gpu_busy_pct)),
            (pick("VRAM (Go)", "VRAM (GB)"), vram),
            last,
        ];
        for (at, (name, value)) in [0.0, 0.27, 0.66].into_iter().zip(&cells) {
            figure(c, r.x + r.w * at, r.y, s, name, value, 8.5, 11.5, theme);
        }
    }
    if let Some(lim) = snap.limiter.as_ref().filter(|l| l.is_memory) {
        pen.gap(8.0);
        let r = pen.block(Section::Alert, 22.0);
        if let Some(c) = pen.canvas.as_deref_mut() {
            let text = if lim.tag == VRAM_FULL { draw_text!("{}", title_of(lim)) } else { draw_text!("{} \u{00B7} {}", pick("Mémoire", "Memory"), tr(&lim.headline)) };
            let rgb = severity_rgb(lim.severity, theme);
            c.fill_rounded_rect(r, 7.0 * s, rgba(rgb, 34));
            c.fill_circle(r.x + 10.0 * s, r.center_y(), 2.8 * s, rgba(rgb, 255));
            let f = 9.5 * s;
            c.draw_text_ellipsis(r.x + 18.0 * s, text_top(r.center_y(), FontStyle::UiSemi, f, &text), r.w - 24.0 * s, FontStyle::UiSemi, f, rgba(theme.palette.fg, 250), &text);
        }
    }
    pen.gap(11.0);
}

fn full(pen: &mut Pen<'_>, snap: &PerfSnapshot, theme: &GlassTheme) {
    let s = pen.s;
    pen.gap(13.0);
    let r = pen.block(Section::Header, 18.0);
    if let Some(c) = pen.canvas.as_deref_mut() {
        let text = snap.vram.as_ref().and(snap.output_size).map_or_else(DrawText::default, |(w, h)| draw_text!("{w}\u{00D7}{h}"));
        stamp(c, r, s, &[text], theme);
    }
    pen.gap(11.0);
    let r = pen.block(Section::Hero, 92.0);
    if let Some(c) = pen.canvas.as_deref_mut() {
        hero(c, r, s, snap, theme);
    }

    let list = chips(snap);
    let rows = chip_rows(&list, pen.w / s);
    pen.gap(9.0);
    let r = pen.block(Section::Config, rows as f32 * (CHIP_H + CHIP_GAP) - CHIP_GAP);
    if let Some(c) = pen.canvas.as_deref_mut() {
        paint_chips(c, r, s, &list, theme);
    }

    pen.gap(10.0);
    let r = pen.block(Section::Graph, 54.0);
    if let Some(c) = pen.canvas.as_deref_mut() {
        let p = &theme.palette;
        let f = 9.0 * s;
        let (top, _) = graph_scale_and_median(&snap.frame_times_ms);
        let name = pick("Les 120 dernières images", "The last 120 frames");
        c.draw_text(r.x, r.y, FontStyle::Ui, f, rgba(p.fg_subtle, 240), TextAlign::Left, name);
        c.draw_text(r.right(), r.y, FontStyle::Numeric, f, rgba(p.fg_subtle, 220), TextAlign::Right, &draw_text!("{top:.0} ms"));
        bars(c, Rect::new(r.x, r.y + 14.0 * s, r.w, r.h - 14.0 * s), s, snap, theme);
    }

    pen.gap(9.0);
    let r = pen.block(Section::Lows, 28.0);
    if let Some(c) = pen.canvas.as_deref_mut() {
        let longest = valid(snap.longest_ms).map_or_else(none, |ms| draw_text!("{} ms", fmt_ms(ms)));
        let cells = [
            (pick("1 % les plus lentes", "1% low"), fps_of(snap.low_1pct_ms)),
            (pick("0,1 % les plus lentes", "0.1% low"), fps_of(snap.low_01pct_ms)),
            (pick("Pire image", "Longest frame"), longest),
        ];
        for (at, (name, value)) in [0.0, 0.35, 0.74].into_iter().zip(&cells) {
            figure(c, r.x + r.w * at, r.y, s, name, value, 9.0, 13.0, theme);
        }
    }

    if let Some(lim) = snap.limiter.as_ref() {
        pen.gap(10.0);
        let tip = lim.tip.as_deref().is_some_and(|t| !t.is_empty());
        let r = pen.block(Section::Limiter, if tip { 40.0 } else { 26.0 });
        if let Some(c) = pen.canvas.as_deref_mut() {
            alert(c, r, s, lim, theme);
        }
    }

    pen.gap(11.0);
    let r = pen.block(Section::Meters, 2.0 * TILE_H + TILE_GAP);
    if let Some(c) = pen.canvas.as_deref_mut() {
        tiles(c, r, s, snap, theme);
    }

    if let Some(vram) = snap.vram.as_ref() {
        pen.gap(12.0);
        let r = pen.block(Section::Vram, vram_block_h(vram));
        if let Some(c) = pen.canvas.as_deref_mut() {
            memory(c, r, s, vram, snap.limiter.as_ref().is_some_and(|l| l.tag == VRAM_FULL), theme);
        }
    }

    if let Some(fw) = snap.framewarp.as_ref() {
        pen.gap(9.0);
        let r = pen.block(Section::Footer, 15.0);
        if let Some(c) = pen.canvas.as_deref_mut() {
            let value = fw.detail.as_ref().map_or_else(|| draw_text!("{}", fw.status_label), |d| draw_text!("{} \u{00B7} {d}", fw.status_label));
            let p = &theme.palette;
            label_value(c, r.x, r.right(), r.center_y(), s, "Frame Warp", &value, p.fg_muted, if fw.ok { p.fg } else { p.warn });
        }
    }
    pen.gap(14.0);
}

fn none() -> DrawText {
    draw_text!("--")
}

fn percent(v: Option<f32>) -> DrawText {
    v.filter(|v| v.is_finite()).map_or_else(none, |v| draw_text!("{v:.0} %"))
}

/// A small caption with its figure under it.
#[allow(clippy::too_many_arguments)]
fn figure(c: &mut Canvas, x: f32, y: f32, s: f32, name: &str, value: &str, small: f32, big: f32, theme: &GlassTheme) {
    let p = &theme.palette;
    let (_, h) = Canvas::measure_text(FontStyle::Ui, small * s, name);
    c.draw_text(x, y, FontStyle::Ui, small * s, rgba(p.fg_subtle, 240), TextAlign::Left, name);
    c.draw_text(x, y + h + 1.0 * s, FontStyle::Numeric, big * s, rgba(p.fg, 252), TextAlign::Left, value);
}

/// The header's right side (the emblem and the name are in the backdrop).
fn stamp(c: &mut Canvas, r: Rect, s: f32, parts: &[DrawText], theme: &GlassTheme) {
    let mut text = DrawText::default();
    for part in parts {
        text.append_part(format_args!("{part}"));
    }
    let f = 9.0 * s;
    let left = r.x + r.h * 5.2;
    let room = r.right() - left;
    let (w, _) = Canvas::measure_text(FontStyle::Numeric, f, &text);
    let y = text_top(r.center_y(), FontStyle::Numeric, f, "0");
    let color = rgba(theme.palette.fg_muted, 235);
    if w <= room {
        c.draw_text(r.right(), y, FontStyle::Numeric, f, color, TextAlign::Right, &text);
    } else {
        c.draw_text_ellipsis(left, y, room, FontStyle::Numeric, f, color, &text);
    }
}

/// The orbit gauge with the shown rate, and beside it what the game itself
/// makes, each image's time and how even they are.
fn hero(c: &mut Canvas, r: Rect, s: f32, snap: &PerfSnapshot, theme: &GlassTheme) {
    let p = &theme.palette;
    let full = snap.mode == HudMode::Full;
    let real = valid(snap.fps);
    let shown = valid(snap.fg_shown_fps).or(real);
    let radius = r.h * 0.5 - if full { 4.0 } else { 3.0 } * s;
    let cx = r.x + r.h * 0.5;
    rate_gauge(c, cx, r.center_y() + 1.0 * s, radius, if full { 5.0 } else { 3.6 } * s, shown, theme);

    let rate = |v: Option<f32>| v.map_or_else(none, |v| draw_text!("{v:.0} FPS"));
    let time = valid(snap.frame_ms).map_or_else(none, |ms| draw_text!("{} ms", fmt_ms(ms)));
    let steady = snap.jitter_ms.map_or_else(none, |j| draw_text!("\u{00B1} {j:.1} ms"));
    let x = r.x + r.h + if full { 15.0 } else { 12.0 } * s;
    let rows: [(&str, DrawText); 3] = if full {
        [
            (pick("Calculées par le jeu", "Rendered by the game"), rate(real)),
            (pick("Temps par image", "Frame time"), time),
            (pick("Écart entre images", "Frame-to-frame"), steady),
        ]
    } else {
        [
            (pick("Jeu", "Game"), rate(real)),
            (pick("Image", "Frame"), time),
            (pick("1 % lentes", "1% low"), fps_of(snap.low_1pct_ms)),
        ]
    };
    let step = if full { 25.0 } else { 18.0 } * s;
    for (i, (name, value)) in rows.iter().enumerate() {
        let cy = r.center_y() + (i as f32 - 1.0) * step;
        label_value(c, x, r.right(), cy, s, name, value, p.fg_muted, p.fg);
        if full && i < 2 {
            c.fill_hline(x, (cy + step * 0.5).round(), r.right() - x, 1.0, theme.divider);
        }
    }
}

/// How the image is made: sizes, upscaler, generated images, effects.
fn chips(snap: &PerfSnapshot) -> smallvec::SmallVec<[DrawText; 8]> {
    let mut out = smallvec::SmallVec::new();
    if let Some((ow, oh)) = snap.output_size.filter(|&(w, h)| w > 0 && h > 0) {
        out.push(match snap.render_size {
            Some((rw, rh)) if rw > 0 && rh > 0 && (rw, rh) != (ow, oh) => {
                draw_text!("{} \u{2192} {}", short_res(rw, rh), short_res(ow, oh))
            }
            Some((rw, rh)) if (rw, rh) == (ow, oh) => draw_text!("{} {}", short_res(ow, oh), pick("natif", "native")),
            // No upscaler of ours runs, so none says what is rendered: the game's own (TAAU) does, from a smaller image. It is no native one.
            _ => draw_text!("{} {}", short_res(ow, oh), pick("TAAU du jeu", "game TAAU")),
        });
    }
    if let Some(up) = snap.upscaler.as_deref().filter(|u| !u.is_empty()) {
        out.push(match snap.upscaler_preset.as_deref().filter(|p| !p.is_empty()) {
            Some(preset) => draw_text!("{up} {preset}"),
            None => draw_text!("{up}"),
        });
    }
    if let Some(m) = snap.fg_multiplier.filter(|m| *m >= 1.2) {
        out.push(draw_text!("\u{00D7}{m:.0}"));
    }
    if snap.mode == HudMode::Full {
        for (on, name) in [
            (snap.neural_rendering, "DLSS 5"),
            (snap.rt_active, "RT"),
            (snap.ray_reconstruction, "RR"),
            (snap.hdr_active, "HDR"),
        ] {
            if on {
                out.push(draw_text!("{name}"));
            }
        }
    }
    out
}

fn chip_w(text: &str, s: f32) -> f32 {
    Canvas::measure_text(FontStyle::Numeric, 9.5 * s, text).0 + 14.0 * s
}

fn chip_rows(list: &[DrawText], w: f32) -> usize {
    let (mut rows, mut x) = (1, 0.0);
    for text in list {
        let cw = chip_w(text, 1.0) + 2.0;
        if x > 0.0 && x + cw > w {
            rows += 1;
            x = 0.0;
        }
        x += cw + CHIP_GAP;
    }
    rows
}

fn paint_chips(c: &mut Canvas, r: Rect, s: f32, list: &[DrawText], theme: &GlassTheme) {
    let f = 9.5 * s;
    let (mut x, mut y, mut logical) = (r.x, r.y, 0.0);
    for text in list {
        // The same sums as `chip_rows`, so both break lines at one place.
        let cw = chip_w(text, 1.0) + 2.0;
        if logical > 0.0 && logical + cw > r.w / s {
            (x, logical) = (r.x, 0.0);
            y += (CHIP_H + CHIP_GAP) * s;
        }
        logical += cw + CHIP_GAP;
        let rect = Rect::new(x, y, chip_w(text, s), CHIP_H * s);
        c.fill_rounded_rect(rect, rect.h * 0.5, rgba(theme.accent_primary, 40));
        c.draw_text(rect.x + rect.w * 0.5, text_top(rect.center_y(), FontStyle::Numeric, f, text), FontStyle::Numeric, f, rgba(theme.palette.fg, 245), TextAlign::Center, text);
        x += rect.w + CHIP_GAP * s;
    }
}

/// One thin bar per image, the newest on the right: even in violet, late
/// ones in pink, so a stutter is seen at once.
fn bars(c: &mut Canvas, r: Rect, s: f32, snap: &PerfSnapshot, theme: &GlassTheme) {
    let times = &snap.frame_times_ms;
    let (top, median) = graph_scale_and_median(times);
    let recent = &times[times.len() - times.len().min(GRAPH_SLOTS)..];
    let step = r.w / GRAPH_SLOTS as f32;
    let width = (step * 0.62).max(1.0);
    let first = r.right() - recent.len() as f32 * step;
    let base = r.bottom() - 1.0;
    let lit = blend(theme.accent_primary, theme.palette.fg, 0.12);
    for (i, &ms) in recent.iter().enumerate() {
        if !ms.is_finite() || ms <= 0.0 {
            continue;
        }
        let h = ((ms / top).min(1.0) * (r.h - 2.0)).max(1.0);
        let late = ms > median * 1.5 && ms - median > 4.0;
        let color = if late { rgba(theme.accent_warm, 255) } else { rgba(lit, 175) };
        c.fill_rounded_rect(Rect::new(first + i as f32 * step, base - h, width, h), width * 0.4, color);
    }
    // Where 60 images a second stand.
    let at = base - (16.667 / top) * (r.h - 2.0);
    c.fill_hline(r.x, at.round(), r.w, 1.0, rgba(theme.accent_cool, 90));
    c.draw_text(r.x + 1.0 * s, at - 10.0 * s, FontStyle::Numeric, 7.5 * s, rgba(theme.accent_cool, 200), TextAlign::Left, "60");
    c.fill_hline(r.x, base.round(), r.w, 1.0, theme.divider);
}

fn title_of(lim: &LimiterInfo) -> &'static str {
    match lim.tag {
        VRAM_FULL => pick("Mémoire vidéo pleine", "Video memory full"),
        "SHARED FULL" => pick("Mémoire partagée pleine", "Shared memory full"),
        "LOW MEMORY" => pick("Mémoire presque pleine", "Low memory"),
        _ => pick("Préparation des shaders", "Preparing shaders"),
    }
}

fn severity_rgb(sev: LimiterSeverity, theme: &GlassTheme) -> [u8; 3] {
    match sev {
        LimiterSeverity::Info => theme.accent_cool,
        LimiterSeverity::Danger => theme.palette.danger,
    }
}

fn alert(c: &mut Canvas, r: Rect, s: f32, lim: &LimiterInfo, theme: &GlassTheme) {
    let p = &theme.palette;
    let rgb = severity_rgb(lim.severity, theme);
    c.fill_rounded_rect(r, 9.0 * s, rgba(rgb, 32));
    c.fill_rounded_rect(Rect::new(r.x, r.y + 7.0 * s, 3.0 * s, r.h - 14.0 * s), 1.5 * s, rgba(rgb, 255));
    let x = r.x + 12.0 * s;
    let right = r.right() - 10.0 * s;
    let cy = r.y + 13.0 * s;
    label_value(c, x, right, cy, s, title_of(lim), &tr(&lim.headline), p.fg, blend(p.fg, rgb, 0.45));
    if let Some(tip) = lim.tip.as_deref().filter(|t| !t.is_empty()) {
        let f = 9.5 * s;
        let tip = tr(tip);
        c.draw_text_ellipsis(x, text_top(cy + 14.0 * s, FontStyle::Ui, f, &tip), right - x, FontStyle::Ui, f, rgba(p.fg_muted, 240), &tip);
    }
}

/// Card, processor, memory and shaders, two by two.
fn tiles(c: &mut Canvas, r: Rect, s: f32, snap: &PerfSnapshot, theme: &GlassTheme) {
    let share = |v: Option<f32>| v.filter(|v| v.is_finite()).map(|v| (v / 100.0).clamp(0.0, 1.0));
    let mut card = DrawText::default();
    if let Some(t) = snap.gpu_temp_c {
        card.append_part(format_args!("{t} °C"));
    }
    if let Some(w) = snap.gpu_power_w {
        card.append_part(format_args!("{w} W"));
    }
    if let Some(mhz) = snap.gpu_clock_mhz {
        card.append_part(format_args!("{mhz} MHz"));
    }
    let core = snap.cpu_busiest_pct.filter(|v| v.is_finite()).map_or_else(DrawText::default, |v| draw_text!("{} {v:.0} %", pick("tâche principale", "busiest thread")));
    let used = snap.ram_used_gb.filter(|v| v.is_finite() && *v > 0.0);
    let free = snap.ram_free_gb.filter(|v| v.is_finite() && *v >= 0.0);
    let unit = pick("Go", "GB");
    let ram_share = used.zip(free).map(|(u, f)| (u / (u + f)).clamp(0.0, 1.0));
    let ram_free = free.map_or_else(DrawText::default, |f| draw_text!("{f:.1} {unit} {}", pick("libres", "free")));
    let busy = snap.pipelines_making + snap.pipelines_queued;
    let made = snap.pipelines_total as f32 / (snap.pipelines_total + busy).max(1) as f32;
    let shaders = if busy > 0 {
        draw_text!("{} {}", fmt_count(busy), pick("à préparer", "to prepare"))
    } else {
        draw_text!("{}", pick("tous prêts", "all ready"))
    };
    let list = [
        (pick("Carte graphique", "Graphics card"), percent(snap.gpu_busy_pct), share(snap.gpu_busy_pct), card),
        (pick("Processeur", "Processor"), percent(snap.cpu_game_pct), share(snap.cpu_game_pct), core),
        (pick("Mémoire vive", "Memory"), used.map_or_else(none, |u| draw_text!("{u:.1} {unit}")), ram_share, ram_free),
        ("Shaders", fmt_count(snap.pipelines_total), Some(made), shaders),
    ];
    let w = (r.w - TILE_GAP * s) * 0.5;
    for (i, (name, value, part, note)) in list.iter().enumerate() {
        let x = r.x + (i % 2) as f32 * (w + TILE_GAP * s);
        let y = r.y + (i / 2) as f32 * (TILE_H + TILE_GAP) * s;
        let tile = Rect::new(x, y, w, TILE_H * s);
        c.fill_rounded_rect(tile, 9.0 * s, theme.card_bottom);
        let (left, right) = (tile.x + 9.0 * s, tile.right() - 9.0 * s);
        let p = &theme.palette;
        label_value(c, left, right, tile.y + 12.0 * s, s, name, value, p.fg_muted, p.fg);
        let bar = Rect::new(left, tile.y + 22.0 * s, right - left, (3.5 * s).max(2.5));
        c.draw_progress_bar(bar, part.unwrap_or(0.0), theme.accent_primary, theme.accent_warm, theme.meter_track);
        let f = 9.0 * s;
        c.draw_text_ellipsis(left, text_top(tile.y + 35.0 * s, FontStyle::Ui, f, note), right - left, FontStyle::Ui, f, rgba(p.fg_subtle, 245), note);
    }
}

fn pool_name(entry: &VramPoolEntry) -> &'static str {
    match entry.name {
        _ if entry.is_no_pool => pick("Pilote et jeu", "Driver and game"),
        "Streamed" => pick("Textures du monde", "Streamed"),
        "Copies" => pick("Copies", "Copies"),
        "Geometry" => pick("Géométrie", "Geometry"),
        "RayTracing" => pick("Ray tracing", "Ray tracing"),
        "FrameGen" => pick("Images générées", "Frame gen"),
        "Sharpen" => pick("Netteté", "Sharpening"),
        "RayRecon" => pick("Ray Reconstr.", "Ray Reconstr."),
        "Upload" => pick("Envois", "Upload"),
        "ReadBack" => pick("Lectures", "Read back"),
        "Diag" => pick("Diagnostic", "Diagnostics"),
        "AliasPool" => pick("Images du rendu", "Render targets"),
        "FedHeap" => pick("Tampons", "Buffers"),
        "Bind" => pick("Descripteurs", "Descriptors"),
        "Heap Free" => pick("Réserve libre", "Free in heaps"),
        "Other" => pick("Autres", "Other"),
        name => name,
    }
}

/// `full`: the advisor calls the memory full; one reading past the budget
/// does not turn the figure red by itself.
fn memory(c: &mut Canvas, r: Rect, s: f32, vram: &VramInfo, full: bool, theme: &GlassTheme) {
    let p = &theme.palette;
    let unit = pick("Go", "GB");
    let value = draw_text!("{:.1} / {:.1} {unit}", gb(vram.used_bytes), gb(vram.budget_bytes));
    label_value(c, r.x, r.right(), r.y + 7.5 * s, s, pick("Mémoire vidéo", "Video memory"), &value, p.fg_muted, if full { p.danger } else { p.fg });

    // From violet to teal by size, amber for untracked memory grown too big.
    let elevated = vram.no_pool_elevated();
    let shade = |rank: usize| blend(super::nebula_draw::orbit_rgb(theme, rank as f32 / 7.0), p.bg, 0.12);
    let of = |e: &VramPoolEntry, rank: usize| if e.is_no_pool && elevated { p.warn } else { shade(rank) };
    let other = vram.pools.iter().position(|e| e.name == "Other").unwrap_or(7);
    let segments: smallvec::SmallVec<[(f32, [u8; 3]); 32]> = vram
        .bar_segments
        .iter()
        .map(|&(part, color)| {
            let found = vram.pools.iter().enumerate().find(|(_, e)| e.color == color);
            (part, found.map_or_else(|| shade(other), |(i, e)| of(e, i)))
        })
        .collect();
    let bar = Rect::new(r.x, r.y + 20.0 * s, r.w, (7.0 * s).max(4.0));
    c.draw_segmented_bar(
        bar,
        &segments,
        theme.meter_track,
        [0, 0, 0, 0],
        vram.target_mark_frac.map(|f| (f, rgba(p.fg, 170))),
        vram.budget_mark_frac.map(|f| (f, rgba(p.danger, 235))),
    );
    let top = bar.bottom() + 8.0 * s;
    let gap = 18.0 * s;
    let w = (r.w - gap) * 0.5;
    let f = 9.5 * s;
    for (i, entry) in vram.pools.iter().take(8).enumerate() {
        let x = r.x + (i % 2) as f32 * (w + gap);
        let cy = top + (i / 2) as f32 * 15.0 * s + 7.0 * s;
        let warn = entry.is_no_pool && elevated;
        c.fill_circle(x + 3.0 * s, cy, 3.0 * s, rgba(of(entry, i), 255));
        let value = draw_text!("{:.1}", gb(entry.bytes));
        c.draw_text(x + w, text_top(cy, FontStyle::Numeric, f, &value), FontStyle::Numeric, f, rgba(if warn { p.warn } else { p.fg }, 245), TextAlign::Right, &value);
        c.draw_text_ellipsis(x + 11.0 * s, text_top(cy, FontStyle::Ui, f, "A"), w - 34.0 * s, FontStyle::Ui, f, rgba(if warn { p.warn } else { p.fg_muted }, 240), pool_name(entry));
    }
    if vram_has_shared(vram) {
        let cy = top + vram_rows(vram) as f32 * 15.0 * s + 8.0 * s;
        let value = draw_text!("{:.1} {unit}", gb(vram.shared_used_bytes));
        label_value(c, r.x, r.right(), cy, s, pick("Mémoire partagée avec Windows", "Shared GPU memory"), &value, p.fg_muted, if shared_over_budget(vram) { p.warn } else { p.fg });
    }
}
