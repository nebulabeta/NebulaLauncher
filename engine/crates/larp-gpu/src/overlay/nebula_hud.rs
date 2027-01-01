//! The F9 counter's measurements, layout pass and caches, the shader card
//! and the performance alerts. What the counter shows and how it is drawn is
//! in `nebula_counter`.
//!
//! Everything here runs on the `larp-perf-overlay` worker, never on the
//! thread that presents. The glass, the emblem and the name are drawn once
//! per size and kept, so a refresh only draws the figures.

use std::sync::Mutex;

use super::advisor::Diagnosis;
use super::canvas::{Canvas, FontStyle, Rect, TextAlign};
use super::nebula_counter::flow;
use super::nebula_draw::{emblem, paint_shell, wordmark};
use super::nebula_fr::{pick, tr};
use super::theme::{GlassTheme, blend, rgba};
use crate::framewarp::{OverlayStats as FrameWarpStats, WarpState};
use crate::hostmem::Pool;


/// Logical widths (before outer drop-shadow padding and DPI/panel scaling).
pub(crate) const SIMPLE_W: f32 = 236.0;
pub(crate) const FULL_W: f32 = 340.0;
/// Soft drop-shadow margin around the floating glass shell (logical px).
const SHADOW_PAD: f32 = 10.0;
/// Desired visual clearance from the top-left output edge (logical px).
const CORNER_MARGIN: f32 = 16.0;
/// Maximum recent frame samples shown on the frame-time graph.
pub(super) const GRAPH_SLOTS: usize = 120;
/// Threshold at which untracked VRAM (`NoPool`) is visually flagged. The
/// driver's own memory for the pipelines is in it: 1.4 to 3.2 GB in ordinary
/// play, a quarter of what an 8 GB card has in use.
const NO_POOL_WARN_BYTES: u64 = 4 << 30;
const NO_POOL_WARN_SHARE: f64 = 0.40;

/// F9 display mode mirrored from [`super::perf::Size`].
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum HudMode {
    /// The thin strip ([`super::minibar`]), which this file does not lay out.
    Mini,
    Simple,
    Full,
}

/// How the advisor's block is coloured.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum LimiterSeverity {
    /// Good to know, and gone by itself.
    Info,
    /// A memory problem.
    Danger,
}

/// The tag of a card whose memory is full.
pub(super) const VRAM_FULL: &str = "VRAM FULL";

/// A problem the performance advisor found, for the F9 HUD.
#[derive(Debug, Clone, PartialEq, Eq)]
pub(crate) struct LimiterInfo {
    pub(crate) tag: &'static str,
    pub(crate) headline: String,
    pub(crate) tip: Option<String>,
    pub(crate) severity: LimiterSeverity,
    pub(crate) is_memory: bool,
}

impl LimiterInfo {
    /// `None` unless `d` is a problem ([`Diagnosis::is_problem`]) or the
    /// idle power saver, whose figures look like one.
    pub(crate) fn from_diagnosis(d: &Diagnosis) -> Option<Self> {
        let tag = match d {
            Diagnosis::VramFull { .. } => VRAM_FULL,
            Diagnosis::LowMemory { shared: true, .. } => "SHARED FULL",
            Diagnosis::LowMemory { shared: false, .. } => "LOW MEMORY",
            Diagnosis::CompilingShaders { .. } => "SHADERS",
            // Nothing is wrong, but the figures look as if something were.
            Diagnosis::IdleSaver { .. } => "IDLE SAVER",
            Diagnosis::Measuring
            | Diagnosis::FrameCap { .. }
            | Diagnosis::GpuBound { .. }
            | Diagnosis::CpuBound { .. }
            | Diagnosis::Fine { .. } => return None,
        };
        let is_memory = d.is_memory();
        Some(Self {
            tag,
            headline: d.short(),
            tip: d.tip().map(str::to_owned),
            severity: if is_memory { LimiterSeverity::Danger } else { LimiterSeverity::Info },
            is_memory,
        })
    }
}

/// One pool item inside the VRAM breakdown card.
#[derive(Debug, Clone, PartialEq, Eq)]
pub(crate) struct VramPoolEntry {
    pub(crate) name: &'static str,
    pub(crate) bytes: u64,
    pub(crate) color: [u8; 3],
    pub(crate) is_no_pool: bool,
}

/// Complete VRAM usage, target, budget, shared spillover, and pool breakdown.
#[derive(Debug, Clone, PartialEq)]
pub(crate) struct VramInfo {
    pub(crate) used_bytes: u64,
    pub(crate) target_bytes: Option<u64>,
    pub(crate) budget_bytes: u64,
    pub(crate) shared_used_bytes: u64,
    pub(crate) shared_budget_bytes: u64,
    pub(crate) no_pool_bytes: u64,
    pub(crate) pools: smallvec::SmallVec<[VramPoolEntry; 8]>,
    pub(crate) bar_segments: smallvec::SmallVec<[(f32, [u8; 3]); 32]>,
    pub(crate) budget_mark_frac: Option<f32>,
    pub(crate) target_mark_frac: Option<f32>,
}

impl VramInfo {
    /// Builds a [`VramInfo`] from live DXGI memory group readings and `hostmem` pool counts.
    pub(crate) fn from_live(
        used_bytes: u64,
        target_bytes: Option<u64>,
        budget_bytes: u64,
        shared_used_bytes: u64,
        shared_budget_bytes: u64,
        pool_bytes: Vec<(Pool, u64)>,
        heaps_free_bytes: u64,
        named_total_bytes: u64,
    ) -> Self {
        let no_pool_bytes = used_bytes.saturating_sub(named_total_bytes);
        let no_pool_elevated = is_no_pool_elevated(no_pool_bytes, used_bytes);
        let no_pool_color = if no_pool_elevated {
            [0xfb, 0x92, 0x3c] // Elevated warning amber-peach
        } else {
            [0x64, 0x7b, 0xa2] // Calm slate
        };
        let free_color = [0x47, 0x62, 0x94];
        let other_color = [0x7e, 0x93, 0xb8];

        let mut raw_parts: smallvec::SmallVec<[(&'static str, u64, [u8; 3], bool); 32]> = pool_bytes
            .into_iter()
            .filter(|&(_, b)| b > 0)
            .map(|(p, b)| (pool_short_name(p), b, pool_color(p), false))
            .collect();

        if heaps_free_bytes > 0 {
            raw_parts.push(("Heap Free", heaps_free_bytes, free_color, false));
        }
        raw_parts.sort_by_key(|p| std::cmp::Reverse(p.1));

        let scale = budget_bytes.max(used_bytes).max(named_total_bytes).max(1) as f64;
        let mut bar_segments: smallvec::SmallVec<[(f32, [u8; 3]); 32]> = raw_parts
            .iter()
            .map(|(_, b, c, _)| ((*b as f64 / scale) as f32, *c))
            .collect();
        if no_pool_bytes > 0 {
            bar_segments.push(((no_pool_bytes as f64 / scale) as f32, no_pool_color));
            let at = raw_parts
                .iter()
                .position(|p| p.1 < no_pool_bytes)
                .unwrap_or(raw_parts.len());
            raw_parts.insert(at, ("NoPool", no_pool_bytes, no_pool_color, true));
        }

        // Keep significant pools (>= 64 MiB), always retain elevated NoPool, and
        // cap displayed legend cells to 8 (4 rows × 2 cols) by rolling tail into "Other".
        const MIN_ROW_BYTES: u64 = 64 << 20;
        let mut kept: smallvec::SmallVec<[VramPoolEntry; 8]> = smallvec::SmallVec::new();
        let mut other_bytes = 0u64;
        for (name, bytes, color, is_no_pool) in raw_parts {
            if bytes >= MIN_ROW_BYTES || (is_no_pool && no_pool_elevated) {
                kept.push(VramPoolEntry {
                    name,
                    bytes,
                    color,
                    is_no_pool,
                });
            } else {
                other_bytes = other_bytes.saturating_add(bytes);
            }
        }
        if kept.len() > 8 || (kept.len() == 8 && other_bytes > 0) {
            // Preserve NoPool if elevated when trimming tail beyond 7 entries.
            let mut trimmed = smallvec::SmallVec::<[VramPoolEntry; 8]>::new();
            let mut overflow = other_bytes;
            let elevated_np_idx = kept
                .iter()
                .position(|e| e.is_no_pool && is_no_pool_elevated(e.bytes, used_bytes));
            for (idx, entry) in kept.into_iter().enumerate() {
                if trimmed.len() < 7 {
                    trimmed.push(entry);
                } else if Some(idx) == elevated_np_idx {
                    if let Some(evicted) = trimmed.pop() {
                        overflow = overflow.saturating_add(evicted.bytes);
                    }
                    trimmed.push(entry);
                } else {
                    overflow = overflow.saturating_add(entry.bytes);
                }
            }
            kept = trimmed;
            other_bytes = overflow;
        }
        if other_bytes > 0 {
            kept.push(VramPoolEntry {
                name: "Other",
                bytes: other_bytes,
                color: other_color,
                is_no_pool: false,
            });
        }

        let budget_mark_frac = if budget_bytes > 0 && used_bytes > budget_bytes {
            Some((budget_bytes as f64 / scale).clamp(0.02, 0.99) as f32)
        } else {
            None
        };
        let target_mark_frac = target_bytes
            .filter(|&t| t > 0 && (t as f64 / scale) < 0.985)
            .map(|t| (t as f64 / scale).clamp(0.02, 0.98) as f32);

        Self {
            used_bytes,
            target_bytes,
            budget_bytes,
            shared_used_bytes,
            shared_budget_bytes,
            no_pool_bytes,
            pools: kept,
            bar_segments,
            budget_mark_frac,
            target_mark_frac,
        }
    }

    pub(crate) fn no_pool_elevated(&self) -> bool {
        is_no_pool_elevated(self.no_pool_bytes, self.used_bytes)
    }
}

fn is_no_pool_elevated(no_pool_bytes: u64, used_bytes: u64) -> bool {
    no_pool_bytes >= NO_POOL_WARN_BYTES
        || (used_bytes >= (2 << 30)
            && no_pool_bytes >= (512 << 20)
            && (no_pool_bytes as f64 / used_bytes as f64) >= NO_POOL_WARN_SHARE)
}

/// Concise, unmistakable short name for each `hostmem::Pool`.
pub(crate) fn pool_short_name(pool: Pool) -> &'static str {
    match pool {
        Pool::Streamed => "Streamed",
        Pool::Textures => "Textures",
        Pool::Copies => "Copies",
        Pool::FedHeap => "FedHeap",
        Pool::Geometry => "Geometry",
        Pool::RayTracing => "RayTracing",
        Pool::Bind => "Bind",
        Pool::FrameGen => "FrameGen",
        Pool::Sharpen => "Sharpen",
        Pool::RayReconstruction => "RayRecon",
        Pool::Upload => "Upload",
        Pool::ReadBack => "ReadBack",
        Pool::Diagnostics => "Diag",
        Pool::AliasPool => "AliasPool",
    }
}

/// High-contrast colour per VRAM pool.
pub(crate) fn pool_color(pool: Pool) -> [u8; 3] {
    match pool {
        Pool::Streamed => [0x60, 0xa5, 0xfa],          // Sky
        Pool::Textures => [0xff, 0xb3, 0x47],          // Warm amber
        Pool::Copies => [0x5e, 0xea, 0xd4],            // Mint Teal
        Pool::FedHeap => [0x38, 0xbd, 0xf8],           // Electric Cyan
        Pool::Geometry => [0xc0, 0x84, 0xfc],          // Soft Violet
        Pool::RayTracing => [0xfb, 0x71, 0x85],        // Coral Rose
        Pool::Bind => [0x2d, 0xd4, 0xbf],              // Deep Teal
        Pool::FrameGen => [0xff, 0x74, 0xbe],          // Vice Sunset Pink
        Pool::Sharpen => [0x86, 0xef, 0xac],           // Pastel Mint
        Pool::RayReconstruction => [0x81, 0x8c, 0xf8], // Periwinkle
        Pool::Upload => [0xa3, 0xe6, 0x35],            // Crisp Lime
        Pool::ReadBack => [0xd6, 0xb2, 0x8a],          // Warm Sand
        Pool::Diagnostics => [0xa8, 0x9f, 0x96],       // Warm Stone
        Pool::AliasPool => [0xfd, 0xe0, 0x47],         // Bright Gold
    }
}

/// Reflex 2 Frame Warp telemetry summary for Full Mode.
#[derive(Debug, Clone, PartialEq)]
pub(crate) struct FrameWarpInfo {
    pub(crate) active: bool,
    pub(crate) ok: bool,
    pub(crate) status_label: &'static str,
    pub(crate) detail: Option<String>,
}

impl FrameWarpInfo {
    pub(crate) fn from_stats(fw: FrameWarpStats) -> Self {
        match fw.state {
            WarpState::Active => Self {
                active: true,
                ok: true,
                status_label: "Reflex 2",
                detail: Some(format!(
                    "Age {:.1}ms · {:.2}ms · {:.1}°",
                    fw.age_ms,
                    fw.gpu_us as f64 / 1000.0,
                    fw.warp_deg
                )),
            },
            WarpState::Ready => Self {
                active: false,
                ok: true,
                status_label: "Reflex 2 Ready",
                detail: None,
            },
            WarpState::CalibratingMouse => Self {
                active: false,
                ok: false,
                status_label: "Calibrating mouse",
                detail: None,
            },
            WarpState::BlockedByFg if !fw.with_fg => Self {
                active: false,
                ok: false,
                status_label: "Off with FG",
                detail: None,
            },
            WarpState::BlockedByFg => Self {
                active: false,
                ok: false,
                status_label: "FG unsupported",
                detail: None,
            },
            WarpState::MissingDll => Self {
                active: false,
                ok: false,
                status_label: "No latewarp DLL",
                detail: None,
            },
            WarpState::NgxFailed => Self {
                active: false,
                ok: false,
                status_label: "NGX failed",
                detail: None,
            },
            WarpState::FieldRefused => Self {
                active: false,
                ok: false,
                status_label: "Field refused",
                detail: None,
            },
            WarpState::Stretched => Self {
                active: false,
                ok: false,
                status_label: "Off (stretched)",
                detail: None,
            },
        }
    }
}

/// Complete, renderer-ready snapshot of all live F9 metrics for one tick.
#[derive(Debug, Clone, PartialEq)]
pub(crate) struct PerfSnapshot {
    pub(crate) mode: HudMode,
    // Headline frame pacing
    pub(crate) fps: Option<f32>,
    pub(crate) frame_ms: Option<f32>,
    pub(crate) jitter_ms: Option<f32>,
    pub(crate) fg_shown_fps: Option<f32>,
    pub(crate) fg_backend: Option<String>,
    pub(crate) fg_multiplier: Option<f32>,
    // Recent per-frame times in ms (oldest first)
    pub(crate) frame_times_ms: Vec<f32>,
    // 1-minute gameplay lows (StallFilter excluded loads/pauses)
    pub(crate) low_1pct_ms: Option<f32>,
    pub(crate) low_01pct_ms: Option<f32>,
    pub(crate) longest_ms: Option<f32>,
    // Resolution & config stamp for bug/benchmark clips
    pub(crate) render_size: Option<(u32, u32)>,
    pub(crate) output_size: Option<(u32, u32)>,
    pub(crate) upscaler: Option<String>,
    pub(crate) upscaler_preset: Option<String>,
    pub(crate) ray_reconstruction: bool,
    pub(crate) neural_rendering: bool,
    pub(crate) rt_active: bool,
    pub(crate) hdr_active: bool,
    pub(crate) reflex_label: Option<String>,
    pub(crate) console_profile: &'static str,
    pub(crate) build_version: &'static str,
    // Limiter / Performance Advisor
    pub(crate) limiter: Option<LimiterInfo>,
    // GPU telemetry
    pub(crate) gpu_busy_pct: Option<f32>,
    pub(crate) gpu_copied_mb: Option<f32>,
    pub(crate) gpu_clock_mhz: Option<u32>,
    pub(crate) gpu_power_w: Option<u32>,
    pub(crate) gpu_temp_c: Option<u32>,
    // CPU telemetry
    pub(crate) cpu_game_pct: Option<f32>,
    pub(crate) cpu_pc_pct: Option<f32>,
    pub(crate) cpu_busiest_pct: Option<f32>,
    // System RAM
    pub(crate) ram_used_gb: Option<f32>,
    pub(crate) ram_free_gb: Option<f32>,
    // VRAM & pools
    pub(crate) vram: Option<VramInfo>,
    // Host pipelines
    pub(crate) pipelines_total: u64,
    pub(crate) pipelines_making: u64,
    pub(crate) pipelines_queued: u64,
    // Optional Reflex 2 Frame Warp
    pub(crate) framewarp: Option<FrameWarpInfo>,
}

impl Default for PerfSnapshot {
    fn default() -> Self {
        Self {
            mode: HudMode::Simple,
            fps: None,
            frame_ms: None,
            jitter_ms: None,
            fg_shown_fps: None,
            fg_backend: None,
            fg_multiplier: None,
            frame_times_ms: Vec::new(),
            low_1pct_ms: None,
            low_01pct_ms: None,
            longest_ms: None,
            render_size: None,
            output_size: None,
            upscaler: None,
            upscaler_preset: None,
            ray_reconstruction: false,
            neural_rendering: false,
            rt_active: false,
            hdr_active: false,
            reflex_label: None,
            console_profile: "XSX",
            build_version: env!("CARGO_PKG_VERSION"),
            limiter: None,
            gpu_busy_pct: None,
            gpu_copied_mb: None,
            gpu_clock_mhz: None,
            gpu_power_w: None,
            gpu_temp_c: None,
            cpu_game_pct: None,
            cpu_pc_pct: None,
            cpu_busiest_pct: None,
            ram_used_gb: None,
            ram_free_gb: None,
            vram: None,
            pipelines_total: 0,
            pipelines_making: 0,
            pipelines_queued: 0,
            framewarp: None,
        }
    }
}

/// Computes mean frame-to-frame absolute jitter (ms) over up to the last 60 frames.
pub(crate) fn compute_jitter_ms(times: &[f32]) -> Option<f32> {
    let take = times.len().min(60);
    if take < 4 {
        return None;
    }
    let slice = &times[times.len() - take..];
    let mut sum = 0.0f64;
    let mut count = 0u32;
    for w in slice.windows(2) {
        if w[0].is_finite() && w[1].is_finite() {
            sum += f64::from((w[1] - w[0]).abs());
            count += 1;
        }
    }
    (count > 0).then(|| (sum / f64::from(count)) as f32)
}

// ============================================================================
// Responsive Layout & Scaling
// ============================================================================

// Keep common draw labels inline. Long driver and preset names can spill without truncation.
#[derive(Clone, Debug, Default)]
pub(super) struct DrawText(smallvec::SmallVec<[u8; 64]>);

impl std::fmt::Write for DrawText {
    fn write_str(&mut self, text: &str) -> std::fmt::Result {
        self.0.extend_from_slice(text.as_bytes());
        Ok(())
    }
}

impl std::ops::Deref for DrawText {
    type Target = str;

    fn deref(&self) -> &str {
        std::str::from_utf8(&self.0).expect("DrawText only accepts UTF-8")
    }
}

impl std::fmt::Display for DrawText {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.write_str(self)
    }
}

impl DrawText {
    pub(super) fn formatted(args: std::fmt::Arguments<'_>) -> Self {
        let mut text = Self::default();
        std::fmt::write(&mut text, args).unwrap();
        text
    }

    pub(super) fn append_part(&mut self, part: std::fmt::Arguments<'_>) {
        use std::fmt::Write;
        if !self.is_empty() {
            self.write_str(" · ").unwrap();
        }
        self.write_fmt(part).unwrap();
    }
}

macro_rules! draw_text {
    ($($arg:tt)*) => {
        super::nebula_hud::DrawText::formatted(format_args!($($arg)*))
    };
}
pub(super) use draw_text;

// ============================================================================
// Feature pills: what is switched on, shared by all three sizes of F9
// ============================================================================

/// One active feature.
#[derive(Clone, Debug)]
pub(super) struct Pill {
    pub(super) label: DrawText,
    /// Said instead where the row is tight.
    short: Option<DrawText>,
    dot: [u8; 3],
}

impl PartialEq for Pill {
    fn eq(&self, other: &Pill) -> bool {
        (&*self.label, self.dot) == (&*other.label, other.dot)
    }
}

pub(super) type Pills = smallvec::SmallVec<[Pill; 6]>;

/// The active features, the one to keep longest first.
pub(super) fn feature_pills(snap: &PerfSnapshot) -> Pills {
    let mut pills = Pills::new();
    let mut add = |label: DrawText, short: Option<DrawText>, dot: [u8; 3]| pills.push(Pill { label, short, dot });
    if let Some(up) = snap.upscaler.as_deref()
        && !up.is_empty()
    {
        let label = match snap.upscaler_preset.as_deref() {
            Some(preset) if !preset.is_empty() => draw_text!("{up} {preset}"),
            _ => draw_text!("{up}"),
        };
        add(label, None, [0x60, 0xA5, 0xFA]);
    }
    if snap.rt_active {
        add(draw_text!("RT"), None, [0xFB, 0xBF, 0x24]);
    }
    if snap.ray_reconstruction {
        add(draw_text!("RR"), None, [0x22, 0xD3, 0xEE]);
    }
    if snap.neural_rendering {
        add(draw_text!("NR"), None, [0x34, 0xD3, 0x99]);
    }
    if let Some(m) = snap.fg_multiplier
        && m >= 1.2
    {
        add(draw_text!("FG {m:.0}\u{00D7}"), Some(draw_text!("{m:.0}\u{00D7}")), [0xF4, 0x72, 0xB6]);
    }
    if snap.hdr_active {
        add(draw_text!("HDR"), None, [0xA7, 0x8B, 0xFA]);
    }
    pills
}

/// A pill's measures before scaling.
#[derive(Clone, Copy, Debug)]
pub(super) struct PillSize {
    font: f32,
    h: f32,
    /// Room at both ends.
    pad: f32,
    dot: f32,
    /// Between the dot and the label.
    after_dot: f32,
    /// Between two pills.
    gap: f32,
}

impl PillSize {
    /// The mini bar's.
    pub(super) const STRIP: Self = Self { font: 11.5, h: 18.0, pad: 6.0, dot: 5.0, after_dot: 4.0, gap: 5.0 };
    /// The panels'.
    pub(super) const PANEL: Self = Self { font: 9.5, h: 14.0, pad: 5.0, dot: 4.0, after_dot: 3.0, gap: 3.0 };

    /// The same letters with less room around them.
    fn tight(self) -> Self {
        Self { pad: self.pad - 1.5, dot: self.dot - 0.5, after_dot: self.after_dot - 0.5, gap: self.gap - 1.0, ..self }
    }

    fn pill_w(self, label: &str, s: f32) -> f32 {
        let text = Canvas::measure_text(FontStyle::UiSemi, self.font * s, label).0;
        (text + (2.0 * self.pad + self.dot + self.after_dot) * s).ceil()
    }
}

/// The pills that fit a width, measured.
pub(super) struct PillRow<'a> {
    pills: smallvec::SmallVec<[(&'a str, [u8; 3], f32); 6]>,
    size: PillSize,
    pub(super) width: f32,
}

impl PillRow<'_> {
    pub(super) fn is_empty(&self) -> bool {
        self.pills.is_empty()
    }
}

/// As many of the pills as go into `max_w` pixels at scale `s`: first with short
/// labels, then with less room around them, and only then without the last ones.
pub(super) fn fit_pills(pills: &[Pill], size: PillSize, s: f32, max_w: f32) -> PillRow<'_> {
    for count in (1..=pills.len()).rev() {
        for (short, size) in [(false, size), (true, size), (true, size.tight())] {
            let gap = (size.gap * s).round();
            let mut row = PillRow { pills: smallvec::SmallVec::new(), size, width: gap * (count - 1) as f32 };
            for pill in &pills[..count] {
                let label: &str = pill.short.as_ref().filter(|_| short).unwrap_or(&pill.label);
                let w = size.pill_w(label, s);
                row.pills.push((label, pill.dot, w));
                row.width += w;
            }
            if row.width <= max_w {
                return row;
            }
        }
    }
    PillRow { pills: smallvec::SmallVec::new(), size, width: 0.0 }
}

/// Draws a fitted row from `x` rightwards, centred on `cy`. `light`: on a light ground.
pub(super) fn draw_pills(c: &mut Canvas, x: f32, cy: f32, s: f32, row: &PillRow<'_>, light: bool, text: [u8; 4]) {
    let (fill, border) =
        if light { ([15, 23, 42, 16], [15, 23, 42, 34]) } else { ([255, 255, 255, 18], [255, 255, 255, 38]) };
    let size = row.size;
    let h = (size.h * s).round();
    let y = (cy - h * 0.5).round();
    let line = s.round().max(1.0);
    let mut x = x.floor();
    for &(label, dot, w) in &row.pills {
        c.fill_rounded_rect(Rect::new(x, y, w, h), h * 0.5, fill);
        // (The stroke is centred on its path: half a line inside keeps it sharp.)
        let edge = Rect::new(x + line * 0.5, y + line * 0.5, w - line, h - line);
        c.stroke_rounded_rect(edge, edge.h * 0.5, line, border);
        let d = size.dot * s;
        c.fill_circle(x + size.pad * s + d * 0.5, y + h * 0.5, d * 0.5, rgba(dot, 255));
        let font = size.font * s;
        let top = text_top(y + h * 0.5, FontStyle::UiSemi, font, label).round();
        c.draw_text(x + size.pad * s + d + size.after_dot * s, top, FontStyle::UiSemi, font, text, TextAlign::Left, label);
        x += w + (size.gap * s).round();
    }
}

// ============================================================================
// The F9 counter: one translucent panel, a flowing column of sections
// ============================================================================

/// The F9 panel's parts, top to bottom (used by layout tests and the backdrop).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum Section {
    Header,
    Hero,
    Config,
    Graph,
    Lows,
    Limiter,
    Meters,
    Vram,
    Footer,
    Alert,
}

#[derive(Debug, Clone)]
pub(crate) struct HudLayout {
    pub(crate) mode: HudMode,
    pub(crate) scale: f32,
    pub(crate) inset: u32,
    pub(crate) canvas_w: u32,
    pub(crate) canvas_h: u32,
    pub(crate) shell: Rect,
    pub(crate) sections: smallvec::SmallVec<[(Section, Rect); 12]>,
    /// The advisor block (zero-sized when there is none).
    #[cfg_attr(not(test), allow(dead_code))]
    pub(crate) limiter_card: Rect,
    /// Whether the advisor block has its tip on a second line.
    #[cfg_attr(not(test), allow(dead_code))]
    pub(crate) limiter_two_line: bool,
}

impl HudLayout {
    pub(crate) fn section(&self, which: Section) -> Option<Rect> {
        self.sections.iter().find(|(s, _)| *s == which).map(|&(_, r)| r)
    }
}

/// Computes the natural DPI + resolution-aware scale factor for the F9
/// HUD, then clamps smoothly so the full canvas + corner inset always fits
/// inside `(out_w, out_h)`.
pub(crate) fn compute_scale(
    logical_w: f32,
    logical_h: f32,
    out_w: u32,
    out_h: u32,
    dpi: u32,
    client_height: u32,
    panel_percent: u32,
) -> Option<(f32, u32)> {
    if out_w < 480 || out_h < 270 {
        return None;
    }
    let stretch = if client_height > 0 {
        out_h as f32 / client_height as f32
    } else {
        1.0
    };
    let dpi_scale = (dpi.max(72) as f32 / 96.0) * stretch;
    let res_scale = (out_h as f32 / 1080.0).clamp(0.75, 1.50);
    let base = if out_h < 900 {
        dpi_scale.min(res_scale)
    } else {
        dpi_scale.max(res_scale).min(1.625)
    };
    let percent = panel_percent.clamp(75, 200) as f32 / 100.0;
    let asked = (base * percent).clamp(0.5625, 2.25);

    let total_logical_w = logical_w + 2.0 * CORNER_MARGIN;
    let total_logical_h = logical_h + 2.0 * CORNER_MARGIN;
    let max_fit_w = out_w as f32 / total_logical_w;
    let max_fit_h = out_h as f32 / total_logical_h;
    let max_fit = max_fit_w.min(max_fit_h);

    let mut scale = asked.min(max_fit);
    // Quantize cleanly to 1/16th steps for razor-sharp TrueType hinting & cache hits.
    scale = (scale * 16.0).floor() / 16.0;
    if scale < 0.5 {
        return None;
    }

    let shadow = (SHADOW_PAD * scale).round();
    let desired_margin = (CORNER_MARGIN * scale).round();
    let inset = (desired_margin - shadow).max(2.0).round() as u32;
    let cw = ((logical_w * scale).round() + 2.0 * shadow) as u32;
    let ch = ((logical_h * scale).round() + 2.0 * shadow) as u32;
    if cw + inset > out_w || ch + inset > out_h {
        return None;
    }
    Some((scale, inset))
}

fn limiter_has_tip(limiter: &LimiterInfo) -> bool {
    limiter.tip.as_ref().is_some_and(|t| !t.is_empty())
}

/// Lays the panel out top to bottom and, given a canvas, paints it. The
/// same pass measures the height (no canvas, scale 1) and places sections.
pub(super) struct Pen<'c> {
    pub(super) canvas: Option<&'c mut Canvas>,
    pub(super) s: f32,
    x: f32,
    pub(super) w: f32,
    y: f32,
    sections: smallvec::SmallVec<[(Section, Rect); 12]>,
}

impl Pen<'_> {
    pub(super) fn gap(&mut self, logical: f32) {
        self.y += logical * self.s;
    }

    pub(super) fn block(&mut self, which: Section, logical_h: f32) -> Rect {
        let rect = Rect::new(self.x, self.y, self.w, logical_h * self.s);
        self.sections.push((which, rect));
        self.y += rect.h;
        rect
    }
}

fn pad_x(mode: HudMode) -> f32 {
    match mode {
        HudMode::Mini | HudMode::Simple => 12.0,
        HudMode::Full => 16.0,
    }
}

pub(super) fn vram_rows(vram: &VramInfo) -> usize {
    vram.pools.len().div_ceil(2).clamp(1, 4)
}

pub(super) fn vram_has_shared(vram: &VramInfo) -> bool {
    vram.shared_used_bytes >= (512 << 20)
}

// DXGI non-local usage includes upload and readback heaps. It cannot
// distinguish normal shared allocations from evicted local resources.
pub(super) fn shared_over_budget(vram: &VramInfo) -> bool {
    vram.shared_budget_bytes != 0 && vram.shared_used_bytes > vram.shared_budget_bytes
}

pub(super) fn vram_block_h(vram: &VramInfo) -> f32 {
    // Title(15) + gap(6) + bar(6) + gap(9) + legend rows + shared row.
    let shared = if vram_has_shared(vram) { 16.0 } else { 0.0 };
    36.0 + vram_rows(vram) as f32 * 15.0 + shared
}

fn logical_height(snap: &PerfSnapshot, theme: &GlassTheme) -> f32 {
    let w = match snap.mode {
        HudMode::Mini | HudMode::Simple => SIMPLE_W,
        HudMode::Full => FULL_W,
    };
    let mut pen = Pen {
        canvas: None,
        s: 1.0,
        x: 0.0,
        w: w - 2.0 * pad_x(snap.mode),
        y: 0.0,
        sections: smallvec::SmallVec::new(),
    };
    flow(&mut pen, snap, theme);
    pen.y.ceil()
}

impl HudLayout {
    pub(crate) fn compute(
        snap: &PerfSnapshot,
        out_w: u32,
        out_h: u32,
        dpi: u32,
        client_height: u32,
        panel_percent: u32,
        theme: &GlassTheme,
    ) -> Option<Self> {
        let logical_w = match snap.mode {
            HudMode::Mini | HudMode::Simple => SIMPLE_W,
            HudMode::Full => FULL_W,
        };
        let logical_h = logical_height(snap, theme);
        let (scale, inset) =
            compute_scale(logical_w, logical_h, out_w, out_h, dpi, client_height, panel_percent)?;

        let pad = (SHADOW_PAD * scale).round();
        let sw = (logical_w * scale).round();
        let sh = (logical_h * scale).round();
        let canvas_w = ((sw + 2.0 * pad).round() as u32).min(out_w);
        let canvas_h = ((sh + 2.0 * pad).round() as u32).min(out_h);
        let shell = Rect::new(pad, pad, sw, sh);

        let px = (pad_x(snap.mode) * scale).round();
        let mut pen = Pen {
            canvas: None,
            s: scale,
            x: shell.x + px,
            w: shell.w - 2.0 * px,
            y: shell.y,
            sections: smallvec::SmallVec::new(),
        };
        flow(&mut pen, snap, theme);
        let sections = pen.sections;
        let limiter_card = sections
            .iter()
            .find(|(s, _)| *s == Section::Limiter)
            .map_or_else(Rect::default, |&(_, r)| r);
        let limiter_two_line = snap.mode == HudMode::Full && snap.limiter.as_ref().is_some_and(limiter_has_tip);
        Some(Self {
            mode: snap.mode,
            scale,
            inset,
            canvas_w,
            canvas_h,
            shell,
            sections,
            limiter_card,
            limiter_two_line,
        })
    }
}

// ============================================================================
// 2-Slot Static Shell Backdrop Cache
// ============================================================================

#[derive(Clone)]
struct PerfBackdropEntry {
    canvas_w: u32,
    canvas_h: u32,
    scale_bits: u32,
    mode: HudMode,
    theme_name: &'static str,
    opacity_bits: u32,
    canvas: Canvas,
}

static PERF_BACKDROP_CACHE: Mutex<Vec<PerfBackdropEntry>> = Mutex::new(Vec::new());

/// Releases cached backdrop canvases when F9 is closed (`Size::Off`).
pub(crate) fn clear_backdrop_cache() {
    PERF_BACKDROP_CACHE
        .lock()
        .unwrap_or_else(|e| e.into_inner())
        .clear();
}

/// How much of the theme's glass opacity the minimal panels keep: the game
/// shows through a little, as in VODKA's F9, while text stays readable.
const GLASS_OPACITY: f32 = 0.80;

fn backdrop_canvas(layout: &HudLayout, theme: &GlassTheme) -> Canvas {
    let scale_bits = layout.scale.to_bits();
    let theme_name = theme.palette.name;
    let opacity = super::panel_opacity();
    let opacity_bits = opacity.to_bits();
    {
        let guard = PERF_BACKDROP_CACHE.lock().unwrap_or_else(|e| e.into_inner());
        if let Some(hit) = guard.iter().find(|e| {
            e.canvas_w == layout.canvas_w
                && e.canvas_h == layout.canvas_h
                && e.scale_bits == scale_bits
                && e.mode == layout.mode
                && e.theme_name == theme_name
                && e.opacity_bits == opacity_bits
        }) {
            return hit.canvas.clone();
        }
    }

    let mut canvas = Canvas::new(layout.canvas_w, layout.canvas_h);
    let s = layout.scale;
    paint_shell(&mut canvas, layout.shell, s, theme, opacity);
    if let Some(header) = layout.section(Section::Header) {
        wordmark(&mut canvas, header.x, header.center_y(), header.h, theme);
    }

    let mut guard = PERF_BACKDROP_CACHE.lock().unwrap_or_else(|e| e.into_inner());
    if guard.len() >= 2 {
        guard.remove(0);
    }
    guard.push(PerfBackdropEntry {
        canvas_w: layout.canvas_w,
        canvas_h: layout.canvas_h,
        scale_bits,
        mode: layout.mode,
        theme_name,
        opacity_bits,
        canvas: canvas.clone(),
    });
    canvas
}

// ============================================================================
// Main Renderer Entry Points
// ============================================================================

/// Renders the F9 HUD sized cleanly for a live D3D12 output
/// `(out_w, out_h)` respecting monitor DPI, stretch, and `LARP_PANEL_SCALE`.
pub(crate) fn render_perf_hud_for_output(
    snap: &PerfSnapshot,
    out_w: u32,
    out_h: u32,
    dpi: u32,
    client_height: u32,
    panel_percent: u32,
    theme: &GlassTheme,
) -> Option<(Canvas, u32)> {
    if snap.mode == HudMode::Mini {
        return super::minibar::render(snap, (out_w, out_h), dpi, client_height, panel_percent, theme);
    }
    let layout = HudLayout::compute(snap, out_w, out_h, dpi, client_height, panel_percent, theme)?;
    let canvas = paint_hud(snap, &layout, theme);
    Some((canvas, layout.inset))
}

/// Renders the F9 HUD and returns both the premultiplied [`Canvas`] and its
/// computed [`HudLayout`] (used by layout/visual tests).
#[cfg(test)]
pub(crate) fn render_perf_hud_with_layout(
    snap: &PerfSnapshot,
    out_w: u32,
    out_h: u32,
    dpi: u32,
    client_height: u32,
    panel_percent: u32,
    theme: &GlassTheme,
) -> Option<(Canvas, HudLayout)> {
    let layout = HudLayout::compute(snap, out_w, out_h, dpi, client_height, panel_percent, theme)?;
    let canvas = paint_hud(snap, &layout, theme);
    Some((canvas, layout))
}

fn paint_hud(snap: &PerfSnapshot, layout: &HudLayout, theme: &GlassTheme) -> Canvas {
    let mut canvas = backdrop_canvas(layout, theme);
    let px = (pad_x(layout.mode) * layout.scale).round();
    let mut pen = Pen {
        canvas: Some(&mut canvas),
        s: layout.scale,
        x: layout.shell.x + px,
        w: layout.shell.w - 2.0 * px,
        y: layout.shell.y,
        sections: smallvec::SmallVec::new(),
    };
    flow(&mut pen, snap, theme);
    canvas
}

// ============================================================================
// Section painters
// ============================================================================

pub(super) fn text_top(cy: f32, style: FontStyle, size: f32, text: &str) -> f32 {
    cy - Canvas::measure_text(style, size, text).1 * 0.5
}

/// Label left, value right, on one line centred on `cy`.
#[allow(clippy::too_many_arguments)]
pub(super) fn label_value(
    c: &mut Canvas,
    x: f32,
    right: f32,
    cy: f32,
    s: f32,
    label: &str,
    value: &str,
    label_rgb: [u8; 3],
    value_rgb: [u8; 3],
) {
    let lf = 10.5 * s;
    let vf = 11.0 * s;
    let (vw, _) = Canvas::measure_text(FontStyle::Numeric, vf, value);
    c.draw_text(right, text_top(cy, FontStyle::Numeric, vf, value), FontStyle::Numeric, vf, rgba(value_rgb, 250), TextAlign::Right, value);
    let max_w = (right - x - vw - 8.0 * s).max(8.0);
    c.draw_text_ellipsis(x, text_top(cy, FontStyle::Ui, lf, label), max_w, FontStyle::Ui, lf, rgba(label_rgb, 235), label);
}

pub(super) fn valid(v: Option<f32>) -> Option<f32> {
    v.filter(|v| v.is_finite() && *v > 0.0)
}

pub(super) fn fps_of(ms: Option<f32>) -> DrawText {
    valid(ms).map_or_else(|| draw_text!("--"), |ms| draw_text!("{:.0} FPS", 1000.0 / ms))
}

pub(super) fn graph_scale_and_median(samples: &[f32]) -> (f32, f32) {
    if samples.is_empty() {
        return (33.333, 16.667);
    }
    let take = samples.len().min(GRAPH_SLOTS);
    let slice = &samples[samples.len() - take..];
    let mut storage = [0.0; GRAPH_SLOTS];
    let mut len = 0;
    let mut peak = 0.0_f32;
    for &v in slice {
        if v.is_finite() && v >= 0.0 {
            storage[len] = v;
            len += 1;
            peak = peak.max(v);
        }
    }
    let sorted = &mut storage[..len];
    if sorted.is_empty() {
        return (33.333, 16.667);
    }
    let median = *sorted.select_nth_unstable_by(len / 2, f32::total_cmp).1;
    // Keep chart vertical scale steady in crisp human milestones (33 / 50 / 75 / 100 / ceil).
    let top = if peak <= 32.0 {
        33.333
    } else if peak <= 48.0 {
        50.0
    } else if peak <= 72.0 {
        75.0
    } else if peak <= 96.0 {
        100.0
    } else {
        (peak * 1.08).min(250.0)
    };
    (top, median)
}

pub(super) fn gb(bytes: u64) -> f64 {
    bytes as f64 / f64::from(1u32 << 30)
}

#[cfg(test)]
fn fmt_vram_usage(used: u64, budget: u64) -> DrawText {
    draw_text!("{:.1} / {:.1} GB", gb(used), gb(budget))
}

pub(super) fn fmt_ms(ms: f32) -> DrawText {
    if ms < 99.95 {
        draw_text!("{ms:.1}")
    } else {
        draw_text!("{ms:.0}")
    }
}

pub(super) fn short_res(w: u32, h: u32) -> DrawText {
    match (w, h) {
        (3840, 2160) => draw_text!("4K"),
        (2560, 1440) => draw_text!("1440p"),
        (3440, 1440) => draw_text!("3440\u{00D7}1440"),
        (1920, 1080) => draw_text!("1080p"),
        (1280, 720) => draw_text!("720p"),
        _ => draw_text!("{w}\u{00D7}{h}"),
    }
}

pub(super) fn fmt_count(n: u64) -> DrawText {
    use std::fmt::Write;
    let raw = draw_text!("{n}");
    let mut out = DrawText::default();
    for (i, ch) in raw.chars().enumerate() {
        if i > 0 && (raw.len() - i) % 3 == 0 {
            out.write_char(if super::nebula_fr::english() { ',' } else { '\u{00A0}' }).unwrap();
        }
        out.write_char(ch).unwrap();
    }
    out
}

// ============================================================================
// Pipeline Compilation Progress HUD (Place::Top)
// ============================================================================

#[derive(Debug, Clone, PartialEq)]
pub(crate) struct PipelineProgress {
    pub(crate) made: u64,
    pub(crate) total: u64,
    pub(crate) fraction: f32,
    pub(crate) pressure: Option<String>,
}

/// Recognises the `pipeline::make::progress_panel` layout pushed to `Place::Top`.
pub(crate) fn is_pipeline_progress_panel(panel: &super::Panel) -> bool {
    parse_pipeline_progress(panel).is_some()
}

fn parse_pipeline_progress(panel: &super::Panel) -> Option<PipelineProgress> {
    let first = panel.rows.first()?;
    let title = first.spans.first()?.text.trim();
    if !title.eq_ignore_ascii_case("Compiling pipelines") {
        return None;
    }
    let count_str = first.spans.get(1)?.text.trim();
    let (made_s, total_s) = count_str.split_once('/')?;
    let made: u64 = made_s.trim().parse().ok()?;
    let total: u64 = total_s.trim().parse().ok()?;
    let fraction = if let Some(meter_row) = panel.rows.get(1)
        && let super::Band::Meter { parts, .. } = &meter_row.band
        && let Some(&(filled, _)) = parts.first()
    {
        (f32::from(filled) / f32::from(u16::MAX)).clamp(0.0, 1.0)
    } else if total == 0 {
        1.0
    } else {
        (made as f32 / total as f32).clamp(0.0, 1.0)
    };
    let pressure = panel
        .rows
        .get(2)
        .and_then(|r| r.spans.first())
        .map(|s| s.text.trim().to_owned())
        .filter(|s| !s.is_empty());
    Some(PipelineProgress { made, total, fraction, pressure })
}

#[derive(Clone)]
struct PipelineBackdropEntry {
    canvas_w: u32,
    canvas_h: u32,
    scale_bits: u32,
    has_pressure: bool,
    theme_name: &'static str,
    canvas: Canvas,
}

static PIPELINE_BACKDROP_CACHE: Mutex<Option<PipelineBackdropEntry>> = Mutex::new(None);
static PIPELINE_PACE: Mutex<Option<PipelinePace>> = Mutex::new(None);

/// How many pipelines are made each second, smoothed, while the progress card shows.
/// From Tequila 0.7.0 (Katkat95, GPL-3.0-or-later).
struct PipelinePace {
    total: u64,
    made: u64,
    at: std::time::Instant,
    started: std::time::Instant,
    per_second: f64,
}

impl PipelinePace {
    fn new(made: u64, total: u64, now: std::time::Instant) -> Self {
        Self { total, made, at: now, started: now, per_second: 0.0 }
    }

    /// The pace and the seconds left, or `None` where they would mean nothing yet.
    fn sample(&mut self, made: u64, total: u64, now: std::time::Instant) -> Option<(f64, f64)> {
        if total == 0 || made >= total {
            (self.made, self.at) = (made, now);
            return None;
        }
        if total != self.total || made < self.made {
            *self = Self::new(made, total, now);
            return None;
        }
        let passed = now.duration_since(self.at).as_secs_f64();
        if passed >= 0.5 && made > self.made {
            let pace = (made - self.made) as f64 / passed;
            self.per_second = if self.per_second <= 0.0 { pace } else { self.per_second * 0.7 + pace * 0.3 };
            (self.made, self.at) = (made, now);
        } else if passed >= 3.0 {
            self.per_second = 0.0;
        }
        if now.duration_since(self.started).as_secs_f64() < 1.5 || self.per_second < 0.05 {
            return None;
        }
        Some((self.per_second, (total - made) as f64 / self.per_second))
    }
}

fn time_left(seconds: f64) -> String {
    let total = if seconds.is_finite() { seconds.round().max(1.0) as u64 } else { 1 };
    match total {
        0..60 => format!("{total} s"),
        60..3600 => format!("{} min {:02} s", total / 60, total % 60),
        _ => format!("{} h {:02} min", total / 3600, total % 3600 / 60),
    }
}

fn pipeline_pace(made: u64, total: u64) -> Option<String> {
    let now = std::time::Instant::now();
    let mut held = PIPELINE_PACE.lock().unwrap_or_else(|e| e.into_inner());
    let (pace, left) = held.get_or_insert_with(|| PipelinePace::new(made, total, now)).sample(made, total, now)?;
    Some(format!("{pace:.0}/s · {} {}", pick("reste", "left"), time_left(left)))
}

/// Releases cached pipeline-progress backdrop memory once warming hides.
pub(crate) fn clear_pipeline_backdrop_cache() {
    *PIPELINE_BACKDROP_CACHE.lock().unwrap_or_else(|e| e.into_inner()) = None;
    *PIPELINE_PACE.lock().unwrap_or_else(|e| e.into_inner()) = None;
}

/// Renders the shader progress card for `Place::Top`:
/// logo, title and percentage, one slim horizon-gradient bar, and the count.
pub(crate) fn render_pipeline_progress_for_output(
    panel: &super::Panel,
    out_w: u32,
    out_h: u32,
    dpi: u32,
    client_height: u32,
    theme: &GlassTheme,
) -> Option<(Canvas, u32)> {
    let prog = parse_pipeline_progress(panel)?;
    let has_pressure = prog.pressure.is_some();
    const PIPE_W: f32 = 330.0;
    // pad(11) + title(16) + gap(8) + bar(4) + gap(8) + count(13) [+ gap(5) + pressure(13)] + pad(11)
    let logical_h = if has_pressure { 89.0 } else { 71.0 };
    let (scale, inset) = compute_scale(PIPE_W, logical_h, out_w, out_h, dpi, client_height, 100)?;
    let s = |v: f32| v * scale;

    let pad = (SHADOW_PAD * scale).round();
    let sw = (PIPE_W * scale).round();
    let sh = (logical_h * scale).round();
    let canvas_w = ((sw + 2.0 * pad).round() as u32).min(out_w);
    let canvas_h = ((sh + 2.0 * pad).round() as u32).min(out_h);
    if canvas_w < 64 || canvas_h < 32 {
        return None;
    }

    let shell = Rect::new(pad, pad, sw, sh);
    let scale_bits = scale.to_bits();
    let theme_name = theme.palette.name;
    let x = shell.x + s(14.0);
    let w = shell.w - s(28.0);
    let title_cy = shell.y + s(11.0 + 8.0);
    let title = pick("Préparation des shaders", "Preparing shaders");
    let title_font = s(11.5);

    // 1. Reuse or paint the static shell, logo and title.
    let mut canvas = {
        let guard = PIPELINE_BACKDROP_CACHE.lock().unwrap_or_else(|e| e.into_inner());
        guard
            .as_ref()
            .filter(|e| {
                e.canvas_w == canvas_w
                    && e.canvas_h == canvas_h
                    && e.scale_bits == scale_bits
                    && e.has_pressure == has_pressure
                    && e.theme_name == theme_name
            })
            .map(|e| e.canvas.clone())
    }
    .unwrap_or_else(|| {
        let mut c = Canvas::new(canvas_w, canvas_h);
        paint_shell(&mut c, shell, scale, theme, GLASS_OPACITY);
        emblem(&mut c, Rect::new(x, title_cy - s(8.0), s(16.0), s(16.0)), theme);
        let tx = x + s(23.0);
        c.draw_text(
            tx,
            text_top(title_cy, FontStyle::UiSemi, title_font, title),
            FontStyle::UiSemi,
            title_font,
            rgba(theme.palette.fg, 250),
            TextAlign::Left,
            title,
        );
        *PIPELINE_BACKDROP_CACHE.lock().unwrap_or_else(|e| e.into_inner()) = Some(PipelineBackdropEntry {
            canvas_w,
            canvas_h,
            scale_bits,
            has_pressure,
            theme_name,
            canvas: c.clone(),
        });
        c
    });

    // 2. Percentage on the right of the title.
    let p = &theme.palette;
    let pct = (prog.fraction * 100.0).floor().clamp(0.0, 100.0) as u32;
    let pct_txt = draw_text!("{pct}%");
    let pct_font = s(12.5);
    canvas.draw_text(
        x + w,
        text_top(title_cy, FontStyle::Numeric, pct_font, &pct_txt),
        FontStyle::Numeric,
        pct_font,
        rgba(p.fg, 255),
        TextAlign::Right,
        &pct_txt,
    );

    // 3. Slim bar: violet to pink over a quiet track.
    let bar_h = s(4.0).max(3.0);
    let bar = Rect::new(x, shell.y + s(11.0 + 16.0 + 8.0), w, bar_h);
    let bar_r = bar_h * 0.5;
    canvas.fill_rounded_rect(bar, bar_r, theme.meter_track);
    let fill_w = (w * prog.fraction).round();
    if fill_w >= 1.0 {
        canvas.push_clip(Rect::new(bar.x, bar.y - 1.0, fill_w.min(w), bar.h + 2.0));
        canvas.fill_rounded_rect_grad_h(bar, bar_r, rgba(theme.accent_primary, 255), rgba(theme.accent_warm, 255));
        canvas.pop_clip();
    }

    // 4. Count on the left, smoothed rate/ETA on the right, then memory note if throttled.
    let count_cy = bar.bottom() + s(8.0 + 6.5);
    let count_txt = draw_text!("{} {} {} {}", fmt_count(prog.made), pick("sur", "of"), fmt_count(prog.total), pick("prêts", "ready"));
    let cf = s(10.0);
    canvas.draw_text(
        x,
        text_top(count_cy, FontStyle::Ui, cf, &count_txt),
        FontStyle::Ui,
        cf,
        rgba(p.fg_muted, 240),
        TextAlign::Left,
        &count_txt,
    );
    if let Some(pace) = pipeline_pace(prog.made, prog.total) {
        canvas.draw_text(
            x + w,
            text_top(count_cy, FontStyle::Ui, cf, &pace),
            FontStyle::Ui,
            cf,
            rgba(p.fg_muted, 220),
            TextAlign::Right,
            &pace,
        );
    }
    if let Some(msg) = prog.pressure.as_deref().map(tr) {
        let msg = &*msg;
        let cy = count_cy + s(6.5 + 5.0 + 6.5);
        canvas.fill_circle(x + s(2.5), cy, s(2.6), rgba(p.warn, 255));
        canvas.draw_text_ellipsis(
            x + s(10.0),
            text_top(cy, FontStyle::Ui, cf, msg),
            w - s(10.0),
            FontStyle::Ui,
            cf,
            rgba(blend(p.fg, p.warn, 0.45), 250),
            msg,
        );
    }

    Some((canvas, inset))
}

// ============================================================================
// Advisor alert & limiter bar (Place::Alert) in the same minimal look
// ============================================================================

/// Turns an all-caps alert title into sentence case, keeping acronyms.
fn sentence_case(title: &str) -> String {
    const KEEP: [&str; 12] = ["VRAM", "GPU", "CPU", "RAM", "GB", "MB", "DLSS", "RR", "NR", "FG", "F10", "PSO"];
    let mut out = String::with_capacity(title.len());
    for (i, word) in title.split(' ').enumerate() {
        if i > 0 {
            out.push(' ');
        }
        let bare = word.trim_matches(|c: char| !c.is_ascii_alphanumeric());
        let shouty = bare.len() > 1 && bare.chars().all(|c| c.is_ascii_uppercase());
        if !shouty || KEEP.contains(&bare) {
            out.push_str(word);
        } else if i == 0 {
            let mut chars = word.chars();
            if let Some(first) = chars.next() {
                out.push(first);
                out.push_str(&chars.as_str().to_ascii_lowercase());
            }
        } else {
            out.push_str(&word.to_ascii_lowercase());
        }
    }
    out
}

fn row_text(row: &super::Row) -> String {
    let mut text = String::new();
    for span in &row.spans {
        if !text.is_empty() {
            text.push(' ');
        }
        text.push_str(span.text.trim());
    }
    text
}

fn row_rgb(row: &super::Row) -> Option<[u8; 3]> {
    row.spans.iter().find_map(|s| match s.tone {
        super::Tone::Rgb(rgb) => Some(rgb),
        _ => None,
    })
}

/// Renders an advisor panel (a three-line alert or the one-line limiter bar)
/// as a small card: a status dot, a short title and the fix.
pub(crate) fn render_alert_for_output(
    panel: &super::Panel,
    out_w: u32,
    out_h: u32,
    dpi: u32,
    client_height: u32,
    theme: &GlassTheme,
) -> Option<(Canvas, u32)> {
    let p = &theme.palette;
    let first = panel.rows.first()?;
    let (title, detail, hint, accent) = if panel.rows.len() >= 2 {
        // "WHAT (figures) - effect" / "Fix: ..." / "F11 to dismiss | ..."
        let what = row_text(first);
        let title = sentence_case(what.split(" - ").next().unwrap_or(&what).trim());
        let fix = row_text(&panel.rows[1]);
        let fix = fix.strip_prefix("Fix: ").or_else(|| fix.strip_prefix("Tip: ")).unwrap_or(&fix);
        let fix = fix.replace(" -> ", " \u{203A} ");
        let hint = panel
            .rows
            .get(2)
            .map(row_text)
            .and_then(|h| h.split('|').next().map(|h| h.trim().to_owned()))
            .filter(|h| !h.is_empty());
        (title, Some(fix), hint, row_rgb(first).unwrap_or(p.warn))
    } else {
        // "Limiter:" + summary.
        let summary = first.spans.get(1).map_or_else(|| row_text(first), |s| s.text.trim().to_owned());
        let accent = row_rgb(first).unwrap_or(theme.metric);
        (summary.replace(" -> ", " \u{203A} "), None, None, accent)
    };

    let title = tr(&title).into_owned();
    let detail = detail.map(|d| tr(&d).into_owned());
    let hint = hint.map(|h| tr(&h).into_owned());

    let tf = 11.0;
    let df = 10.0;
    let hf = 9.0;
    let (title_w, _) = Canvas::measure_text(FontStyle::UiSemi, tf, &title);
    let detail_w = detail.as_deref().map_or(0.0, |d| Canvas::measure_text(FontStyle::Ui, df, d).0);
    let hint_w = hint.as_deref().map_or(0.0, |h| Canvas::measure_text(FontStyle::Ui, hf, h).0 + 16.0);
    let text_x = 14.0 + 12.0;
    let logical_w = (text_x + title_w.max(detail_w) + hint_w + 14.0).clamp(160.0, 560.0).ceil();
    let logical_h = if detail.is_some() { 46.0 } else { 28.0 };
    let (scale, inset) = compute_scale(logical_w, logical_h, out_w, out_h, dpi, client_height, 100)?;
    let s = |v: f32| v * scale;

    let pad = (SHADOW_PAD * scale).round();
    let shell = Rect::new(pad, pad, (logical_w * scale).round(), (logical_h * scale).round());
    let canvas_w = ((shell.w + 2.0 * pad) as u32).min(out_w);
    let canvas_h = ((shell.h + 2.0 * pad) as u32).min(out_h);
    let mut c = Canvas::new(canvas_w, canvas_h);
    paint_shell(&mut c, shell, scale, theme, GLASS_OPACITY);

    let x = shell.x + s(14.0);
    let tx = shell.x + s(text_x);
    let right = shell.right() - s(14.0);
    let line1 = shell.y + if detail.is_some() { s(17.0) } else { shell.h * 0.5 };
    c.fill_circle(x + s(3.0), line1, s(3.2), rgba(accent, 255));
    let hint_room = if detail.is_none() { s(hint_w) } else { 0.0 };
    c.draw_text_ellipsis(
        tx,
        text_top(line1, FontStyle::UiSemi, s(tf), &title),
        right - tx - hint_room,
        FontStyle::UiSemi,
        s(tf),
        rgba(p.fg, 255),
        &title,
    );
    if let Some(detail) = detail.as_deref() {
        let line2 = shell.y + s(32.0);
        c.draw_text_ellipsis(
            tx,
            text_top(line2, FontStyle::Ui, s(df), detail),
            right - tx - s(hint_w),
            FontStyle::Ui,
            s(df),
            rgba(p.fg_muted, 240),
            detail,
        );
        if let Some(hint) = hint.as_deref() {
            c.draw_text(
                right,
                text_top(line2, FontStyle::Ui, s(hf), hint),
                FontStyle::Ui,
                s(hf),
                rgba(p.fg_subtle, 220),
                TextAlign::Right,
                hint,
            );
        }
    }
    Some((c, inset))
}

// ============================================================================
// Unit Tests & Visual Preview Generator
// ============================================================================

#[cfg(test)]
pub(crate) mod tests {
    use super::*;
    use crate::overlay::advisor::{GpuFix, Usage, VramFix};
    use crate::overlay::theme::OverlayPalette;

    #[test]
    fn vram_usage_keeps_one_decimal_for_used_and_budget() {
        let tenths = |n: u64| (n << 30) / 10;
        assert_eq!(&*fmt_vram_usage(tenths(61), tenths(64)), "6.1 / 6.4 GB");
        assert_eq!(&*fmt_vram_usage(tenths(62), tenths(66)), "6.2 / 6.6 GB");
        assert_eq!(&*fmt_vram_usage(tenths(124), tenths(153)), "12.4 / 15.3 GB");
    }

    #[test]
    fn inline_draw_labels_preserve_separators_and_long_utf8() {
        let mut label = fmt_count(u64::MAX);
        assert_eq!(&*label, "18,446,744,073,709,551,615".replace(',', "\u{a0}"));
        assert!(!label.0.spilled());
        let long = "\u{2192}".repeat(32);
        label.append_part(format_args!("{long}"));
        assert_eq!(&*label, format!("{} \u{b7} {long}", "18,446,744,073,709,551,615".replace(',', "\u{a0}")));
    }

    #[test]
    fn graph_uses_recent_valid_samples_and_upper_median() {
        let mut samples = [f32::NAN; GRAPH_SLOTS + 1];
        samples[..6].copy_from_slice(&[200.0, 49.0, 2.0, -1.0, 8.0, 5.0]);
        assert_eq!(graph_scale_and_median(&samples), (75.0, 8.0));
    }

    #[test]
    fn shared_usage_does_not_imply_spill_or_change_local_accounting() {
        let gib = 1u64 << 30;
        let mut vram = VramInfo::from_live(
            12 * gib, None, 13 * gib, 2 * gib, 16 * gib,
            vec![(Pool::Textures, 8 * gib)], gib, 9 * gib,
        );
        assert_eq!(vram.no_pool_bytes, 3 * gib);
        // What an ordinary session has: the pipelines' code is in it.
        assert!(!vram.no_pool_elevated());
        assert!(vram_has_shared(&vram));
        assert!(!shared_over_budget(&vram));
        vram.shared_budget_bytes = 0;
        assert!(!shared_over_budget(&vram));
        vram.shared_budget_bytes = gib;
        assert!(shared_over_budget(&vram));
    }

    #[test]
    fn alert_titles_drop_the_shouting_but_keep_acronyms() {
        assert_eq!(sentence_case("VRAM NEARLY FULL (6.2 / 6.7 GB)"), "VRAM nearly full (6.2 / 6.7 GB)");
        assert_eq!(
            sentence_case("LOW VIRTUAL MEMORY (1.4 GB RAM + page file left)"),
            "Low virtual memory (1.4 GB RAM + page file left)"
        );
        assert_eq!(sentence_case("GPU SHARED MEMORY NEARLY FULL"), "GPU shared memory nearly full");
    }

    #[test]
    fn a_game_that_runs_well_gets_no_advisor_block() {
        let usage = Usage { used: 16 << 30, budget: 15 << 30 };
        for (d, tag) in [
            (Diagnosis::Measuring, None),
            (Diagnosis::FrameCap { cap: 60 }, None),
            (Diagnosis::GpuBound { busy: 99.0, fix: GpuFix::FrameGeneration }, None),
            (Diagnosis::CpuBound { busy: 54.0, frame_generation: true }, None),
            (Diagnosis::Fine { busy: 78.0 }, None),
            (Diagnosis::VramFull { usage, fix: VramFix::TextureDetail }, Some("VRAM FULL")),
            (Diagnosis::LowMemory { left: 1 << 30, shared: false }, Some("LOW MEMORY")),
            (Diagnosis::LowMemory { left: 0, shared: true }, Some("SHARED FULL")),
            (Diagnosis::CompilingShaders { left: 42 }, Some("SHADERS")),
            (Diagnosis::IdleSaver { cap: 5 }, Some("IDLE SAVER")),
        ] {
            let info = LimiterInfo::from_diagnosis(&d);
            assert_eq!(info.as_ref().map(|i| i.tag), tag, "{d:?}");
            assert_eq!(info.is_some(), d.is_problem() || matches!(d, Diagnosis::IdleSaver { .. }), "{d:?}");
            if let Some(info) = info {
                assert_eq!(info.severity == LimiterSeverity::Danger, d.is_memory(), "{d:?}");
            }
        }
    }

    fn synthetic_frametimes(n: usize) -> Vec<f32> {
        (0..n)
            .map(|i| {
                let base = 16.4 + ((i as f32 * 0.27).sin() * 1.1) + ((i as f32 * 0.71).cos() * 0.6);
                match i {
                    28 => 38.5,
                    29 => 24.0,
                    67 => 54.2,
                    68 => 27.5,
                    96 => 35.8,
                    _ => base,
                }
            })
            .collect()
    }

    fn sample_snapshot(mode: HudMode) -> PerfSnapshot {
        let pools = vec![
            (Pool::Streamed, 4_617 << 20),
            (Pool::Textures, 2_458 << 20),
            (Pool::AliasPool, 1_536 << 20),
            (Pool::RayTracing, 1_229 << 20),
            (Pool::Copies, 922 << 20),
            (Pool::Geometry, 614 << 20),
            (Pool::FedHeap, 180 << 20),
            (Pool::FrameGen, 410 << 20),
            (Pool::Bind, 42 << 20),
        ];
        let named_total: u64 = pools.iter().map(|&(_, b)| b).sum::<u64>() + (320 << 20);
        let used = named_total + (840 << 20);
        let vram = VramInfo::from_live(
            used,
            Some(13_824 << 20),
            16_384 << 20,
            0,
            16_384 << 20,
            pools,
            320 << 20,
            named_total,
        );
        let times = synthetic_frametimes(120);
        PerfSnapshot {
            mode,
            fps: Some(58.6),
            frame_ms: Some(17.1),
            jitter_ms: compute_jitter_ms(&times),
            fg_shown_fps: Some(117.2),
            fg_backend: Some("DLSS".to_owned()),
            fg_multiplier: Some(2.0),
            frame_times_ms: times,
            low_1pct_ms: Some(21.4),
            low_01pct_ms: Some(27.8),
            longest_ms: Some(54.2),
            render_size: Some((2560, 1440)),
            output_size: Some((3840, 2160)),
            upscaler: Some("DLSS".to_owned()),
            upscaler_preset: Some("K".to_owned()),
            ray_reconstruction: true,
            neural_rendering: false,
            rt_active: true,
            hdr_active: true,
            reflex_label: Some("Reflex".to_owned()),
            console_profile: "XSX",
            build_version: "0.5.0",
            limiter: None,
            gpu_busy_pct: Some(96.0),
            gpu_copied_mb: Some(14.0),
            gpu_clock_mhz: Some(2_610),
            gpu_power_w: Some(112),
            gpu_temp_c: Some(63),
            cpu_game_pct: Some(34.0),
            cpu_pc_pct: Some(46.0),
            cpu_busiest_pct: Some(84.0),
            ram_used_gb: Some(9.4),
            ram_free_gb: Some(18.2),
            vram: Some(vram),
            pipelines_total: 4_821,
            pipelines_making: 0,
            pipelines_queued: 0,
            framewarp: Some(FrameWarpInfo::from_stats(FrameWarpStats {
                state: WarpState::Active,
                with_fg: true,
                gpu_us: 120,
                age_ms: 18.4,
                warp_deg: 1.4,
            })),
        }
    }

    #[test]
    fn feature_pills_say_what_is_on_and_give_way_from_the_end() {
        let snap = PerfSnapshot { neural_rendering: true, ..sample_snapshot(HudMode::Full) };
        let pills = feature_pills(&snap);
        let said: Vec<&str> = pills.iter().map(|p| &*p.label).collect();
        assert_eq!(said, ["DLSS K", "RT", "RR", "NR", "FG 2\u{00D7}", "HDR"]);
        assert!(feature_pills(&PerfSnapshot::default()).is_empty());
        assert!(feature_pills(&PerfSnapshot { fg_multiplier: Some(1.0), ..PerfSnapshot::default() }).is_empty());

        for s in [0.5625, 1.0, 1.5, 2.25] {
            let whole = fit_pills(&pills, PillSize::PANEL, s, f32::MAX).width;
            let mut shown = pills.len();
            let mut short = false;
            let mut max_w = whole;
            while max_w > 0.0 {
                let row = fit_pills(&pills, PillSize::PANEL, s, max_w);
                assert!(row.width <= max_w && row.pills.len() <= shown, "{s} {max_w}");
                for (pill, &(label, ..)) in pills.iter().zip(&row.pills) {
                    assert!(label == &*pill.label || pill.short.as_deref() == Some(label));
                    short |= label != &*pill.label;
                }
                shown = row.pills.len();
                max_w -= 1.0;
            }
            assert!(short && shown == 0, "{s}");
        }
    }

    #[test]
    fn small_card_says_its_features_beside_its_name() {
        let theme = GlassTheme::from_palette(OverlayPalette::SUNSET);
        let on = sample_snapshot(HudMode::Simple);
        let off = PerfSnapshot {
            upscaler: None,
            ray_reconstruction: false,
            rt_active: false,
            hdr_active: false,
            fg_multiplier: None,
            ..on.clone()
        };
        let layout = |snap| HudLayout::compute(snap, 1920, 1080, 96, 1080, 100, &theme).unwrap();
        let (on, off) = (layout(&on), layout(&off));
        // (The card's own row of Tequila's is not in ours: they stand in the header, so it is no taller for them.)
        assert!(off.section(Section::Config).is_none() && on.section(Section::Config).is_none());
        let [header, hero] = [Section::Header, Section::Hero].map(|s| on.section(s).unwrap());
        assert!(header.bottom() <= hero.y);
        assert_eq!(on.canvas_h, off.canvas_h);
    }

    #[test]
    fn simple_and_full_layouts_fit_all_resolutions_and_scales_without_overlap() {
        let theme = GlassTheme::from_palette(OverlayPalette::NEBULA);
        let low = LimiterInfo::from_diagnosis(&Diagnosis::LowMemory { left: 1 << 30, shared: false });
        for (mode, limiter) in [
            (HudMode::Simple, None),
            (HudMode::Simple, low.clone()),
            (HudMode::Full, None),
            (HudMode::Full, low),
        ] {
            let snap = PerfSnapshot { limiter, ..sample_snapshot(mode) };
            for (w, h, dpi) in [
                (1280u32, 720u32, 96u32),
                (1920, 1080, 96),
                (2560, 1440, 120),
                (3440, 1440, 120),
                (3840, 2160, 144),
                (3840, 2160, 96),
            ] {
                for percent in [75u32, 100, 125, 150, 200] {
                    let (canvas, layout) =
                        render_perf_hud_with_layout(&snap, w, h, dpi, h, percent, &theme)
                            .unwrap_or_else(|| {
                                panic!("HUD {mode:?} must fit {w}x{h} @ {dpi}dpi {percent}%")
                            });
                    assert!(
                        canvas.width + layout.inset <= w && canvas.height + layout.inset <= h,
                        "{mode:?} {w}x{h} {percent}% overflows: {}x{} + inset {}",
                        canvas.width,
                        canvas.height,
                        layout.inset
                    );
                    // Transparent shadow corner, translucent but readable glass.
                    assert_eq!(canvas.pixels[0][3], 0, "outer corner must stay transparent");
                    let mid = canvas.pixels[((canvas.height / 2) * canvas.width + canvas.width / 2) as usize];
                    assert!(mid[3] > 140, "glass body must stay readable: {}", mid[3]);
                    // Sections flow top to bottom inside the shell without overlap.
                    for pair in layout.sections.windows(2) {
                        assert!(pair[0].1.bottom() <= pair[1].1.y + 0.01, "{:?} overlaps {:?}", pair[0], pair[1]);
                    }
                    let last = layout.sections.last().unwrap().1;
                    assert!(last.bottom() <= layout.shell.bottom() + 1.0, "{mode:?} content spills");
                    assert!(layout.section(Section::Header).unwrap().y > layout.shell.y);
                    if mode == HudMode::Full {
                        assert!(layout.section(Section::Vram).is_some());
                        assert_eq!(layout.limiter_card.h > 0.0, snap.limiter.is_some());
                    } else {
                        assert_eq!(layout.section(Section::Alert).is_some(), snap.limiter.is_some());
                    }
                }
            }
        }
        // Impossibly tiny outputs refuse cleanly without panicking.
        assert!(
            render_perf_hud_with_layout(&sample_snapshot(HudMode::Full), 320, 200, 96, 200, 100, &theme)
                .is_none()
        );
    }

    #[test]
    fn renders_cleanly_across_all_theme_presets_and_elevated_no_pool_warning() {
        let mut snap = sample_snapshot(HudMode::Full);
        snap.limiter = LimiterInfo::from_diagnosis(&Diagnosis::VramFull {
            usage: Usage { used: 16_800 << 20, budget: 16_000 << 20 },
            fix: VramFix::TextureDetail,
        });
        snap.pipelines_making = 2;
        snap.pipelines_queued = 14;
        let pools = vec![
            (Pool::Streamed, 5_000 << 20),
            (Pool::Textures, 3_000 << 20),
            (Pool::RayTracing, 2_000 << 20),
        ];
        let named = 10_000 << 20;
        let used = 16_800 << 20;
        let vram = VramInfo::from_live(
            used,
            Some(14_000 << 20),
            16_000 << 20,
            1_400 << 20,
            16_000 << 20,
            pools,
            0,
            named,
        );
        assert!(vram.no_pool_elevated(), "6.8 GB NoPool must trigger elevated warning");
        assert!(vram.budget_mark_frac.is_some(), "over-budget must draw DXGI budget tick");
        snap.vram = Some(vram);

        for preset in ["nebula", "sunset", "ember", "obsidian", "paper", "zinc", "chalk", "ink"] {
            let theme = GlassTheme::from_palette(OverlayPalette::parse(preset));
            let (canvas, _) =
                render_perf_hud_with_layout(&snap, 1920, 1080, 96, 1080, 100, &theme)
                    .unwrap_or_else(|| panic!("preset {preset} failed"));
            assert!(canvas.width > 0 && canvas.height > 0);
        }
    }

    #[test]
    fn backdrop_cache_reuses_and_clears_cleanly() {
        clear_backdrop_cache();
        let theme = GlassTheme::from_palette(OverlayPalette::NEBULA);
        let snap = sample_snapshot(HudMode::Full);
        let (c1, _) = render_perf_hud_with_layout(&snap, 1920, 1080, 96, 1080, 100, &theme).unwrap();
        let (c2, _) = render_perf_hud_with_layout(&snap, 1920, 1080, 96, 1080, 100, &theme).unwrap();
        assert_eq!(c1.width, c2.width);
        assert_eq!(c1.height, c2.height);
        assert_eq!(c1.pixels, c2.pixels);
        {
            let cache = PERF_BACKDROP_CACHE.lock().unwrap_or_else(|e| e.into_inner());
            assert!(!cache.is_empty());
        }
        clear_backdrop_cache();
        {
            let cache = PERF_BACKDROP_CACHE.lock().unwrap_or_else(|e| e.into_inner());
            assert!(cache.is_empty());
        }
    }

    #[test]
    fn buffer_footprint_stays_compact_even_at_4k() {
        let theme = GlassTheme::from_palette(OverlayPalette::NEBULA);
        let (simple_4k, _) = render_perf_hud_with_layout(
            &sample_snapshot(HudMode::Simple),
            3840,
            2160,
            144,
            2160,
            100,
            &theme,
        )
        .unwrap();
        let (full_4k, _) = render_perf_hud_with_layout(
            &sample_snapshot(HudMode::Full),
            3840,
            2160,
            144,
            2160,
            100,
            &theme,
        )
        .unwrap();
        let simple_mb = (simple_4k.pixels.len() * 4) as f64 / (1024.0 * 1024.0);
        let full_mb = (full_4k.pixels.len() * 4) as f64 / (1024.0 * 1024.0);
        assert!(simple_mb < 0.8, "Simple 4K buffer too large: {simple_mb:.2} MB");
        assert!(full_mb < 2.4, "Full 4K buffer too large: {full_mb:.2} MB");
    }

    #[test]
    fn the_counter_leaves_clean_room_for_advisor_alerts_and_zero_work_when_off() {
        let theme = GlassTheme::from_palette(OverlayPalette::NEBULA);
        for (w, h, dpi) in [(1280u32, 720u32, 96u32), (1920, 1080, 96), (2560, 1440, 120), (3840, 2160, 144)] {
            for mode in [HudMode::Simple, HudMode::Full] {
                let snap = sample_snapshot(mode);
                let (canvas, layout) =
                    render_perf_hud_with_layout(&snap, w, h, dpi, h, 100, &theme).unwrap();
                let corner_right = layout.inset + canvas.width;
                let corner_bottom = layout.inset + canvas.height;
                assert!(
                    corner_right < (w * 30) / 100,
                    "{mode:?} {w}x{h}: corner_right={corner_right} too wide for alerts"
                );
                assert!(
                    corner_bottom < h,
                    "{mode:?} {w}x{h}: corner_bottom={corner_bottom} exceeds screen height {h}"
                );
            }
        }
        // Closing F9 (`Size::Off`) leaves zero work on `perf::panel_open()`.
        assert_eq!(crate::overlay::perf::Size::of(0), crate::overlay::perf::Size::Off);
    }

    fn alert_panel_for(cause: crate::overlay::advisor::Cause) -> crate::overlay::Panel {
        crate::overlay::advisor::alert_panel(cause)
    }

    #[test]
    fn advisor_alert_card_is_small_and_fits() {
        use crate::overlay::advisor::Cause;
        let theme = GlassTheme::from_palette(OverlayPalette::NEBULA);
        let gib = 1u64 << 30;
        for cause in [
            Cause::Vram { usage: Usage { used: 68 * gib / 10, budget: 67 * gib / 10 }, fix: VramFix::RayReconstruction },
            Cause::LowCommit { left: 14 * gib / 10 },
            Cause::Shaders { left: 42 },
        ] {
            let panel = alert_panel_for(cause);
            for (w, h, dpi) in [(1280u32, 720u32, 96u32), (1920, 1080, 96), (3840, 2160, 144)] {
                let (c, inset) = render_alert_for_output(&panel, w, h, dpi, h, &theme).unwrap();
                assert!(c.width + inset <= w && c.height < h / 8, "{w}x{h}: {}x{}", c.width, c.height);
            }
        }
    }

    pub(crate) fn encode_png_rgb(width: u32, height: u32, rgb: &[[u8; 3]]) -> Vec<u8> {
        let mut raw = Vec::with_capacity((width as usize * 3 + 1) * height as usize);
        for y in 0..height as usize {
            raw.push(0);
            for &[r, g, b] in &rgb[y * width as usize..(y + 1) * width as usize] {
                raw.extend_from_slice(&[r, g, b]);
            }
        }
        let mut compressed = vec![0u8; raw.len() + raw.len() / 100 + 64];
        let (zdata, rc) = zlib_rs::compress_slice(
            &mut compressed,
            &raw,
            zlib_rs::DeflateConfig::default(),
        );
        assert_eq!(rc, zlib_rs::ReturnCode::Ok, "zlib compress failed");
        let zlen = zdata.len();
        compressed.truncate(zlen);

        fn crc32(bytes: &[u8]) -> u32 {
            let mut crc = 0xFFFF_FFFFu32;
            for &b in bytes {
                crc ^= u32::from(b);
                for _ in 0..8 {
                    crc = if (crc & 1) != 0 {
                        (crc >> 1) ^ 0xEDB8_8320
                    } else {
                        crc >> 1
                    };
                }
            }
            !crc
        }
        fn push_chunk(out: &mut Vec<u8>, tag: &[u8; 4], data: &[u8]) {
            out.extend_from_slice(&(data.len() as u32).to_be_bytes());
            let start = out.len();
            out.extend_from_slice(tag);
            out.extend_from_slice(data);
            let crc = crc32(&out[start..]);
            out.extend_from_slice(&crc.to_be_bytes());
        }

        let mut png = Vec::with_capacity(compressed.len() + 64);
        png.extend_from_slice(b"\x89PNG\r\n\x1a\n");
        let mut ihdr = Vec::with_capacity(13);
        ihdr.extend_from_slice(&width.to_be_bytes());
        ihdr.extend_from_slice(&height.to_be_bytes());
        ihdr.extend_from_slice(&[8, 2, 0, 0, 0]);
        push_chunk(&mut png, b"IHDR", &ihdr);
        push_chunk(&mut png, b"IDAT", &compressed);
        push_chunk(&mut png, b"IEND", &[]);
        png
    }

    /// Generates a crisp side-by-side preview PNG (Simple Mode + Full Mode +
    /// VRAM-warning/compiling Full Mode over a Vice-City twilight scene) when
    /// `NEBULA_F9_PREVIEW_OUT` is set.

    /// A busy sunset street, so the panels' translucency shows.
    fn preview_scene(w: u32, h: u32) -> Canvas {
        let mut scene = Canvas::new(w, h);
        let full_rect = Rect::new(0.0, 0.0, w as f32, h as f32);
        scene.fill_rounded_rect_grad_v(full_rect, 0.0, [64, 92, 148, 255], [214, 132, 96, 255]);
        scene.fill_radial_glow(w as f32 * 0.25, h as f32 * 0.55, 620.0, 260.0, [255, 150, 120, 150], full_rect, 0.0);
        scene.fill_radial_glow(w as f32 * 0.75, h as f32 * 0.30, 520.0, 240.0, [120, 180, 255, 120], full_rect, 0.0);
        let horizon = h as f32 * 0.68;
        scene.fill_rounded_rect(Rect::new(0.0, horizon, w as f32, h as f32 - horizon), 0.0, [40, 38, 52, 255]);
        let mut x = 0.0;
        let mut i = 0u32;
        while x < w as f32 {
            let bw = 60.0 + ((i * 37) % 50) as f32;
            let bh = 120.0 + ((i * 71) % 220) as f32;
            let shade = 30 + ((i * 13) % 40) as u8;
            scene.fill_rounded_rect(Rect::new(x, horizon - bh, bw - 6.0, bh), 2.0, [shade, shade, shade + 12, 255]);
            for wy in 0..(bh as u32 / 18) {
                for wx in 0..((bw as u32 - 14) / 12) {
                    if (wx * 7 + wy * 3 + i) % 4 == 0 {
                        scene.fill_rounded_rect(
                            Rect::new(x + 5.0 + wx as f32 * 12.0, horizon - bh + 8.0 + wy as f32 * 18.0, 6.0, 9.0),
                            1.0,
                            [255, 214, 150, 200],
                        );
                    }
                }
            }
            x += bw;
            i += 1;
        }
        scene.fill_rounded_rect(Rect::new(0.0, h as f32 - 60.0, w as f32, 60.0), 0.0, [235, 235, 240, 255]);
        scene
    }

    fn stress_snapshot() -> PerfSnapshot {
        let mut s = sample_snapshot(HudMode::Full);
        let stress_times: Vec<f32> = (0..120)
            .map(|i| {
                let base = 28.4 + ((i as f32 * 0.31).sin() * 2.4) + ((i as f32 * 0.77).cos() * 1.4);
                match i {
                    22 => 49.5,
                    58 => 68.4,
                    59 => 41.0,
                    91 => 56.2,
                    _ => base,
                }
            })
            .collect();
        s.fps = Some(34.8);
        s.frame_ms = Some(28.7);
        s.jitter_ms = compute_jitter_ms(&stress_times);
        s.frame_times_ms = stress_times;
        s.low_1pct_ms = Some(43.8);
        s.low_01pct_ms = Some(58.6);
        s.longest_ms = Some(68.4);
        s.fg_shown_fps = None;
        s.fg_backend = None;
        s.fg_multiplier = None;
        s.render_size = Some((3840, 2160));
        s.output_size = Some((3840, 2160));
        s.upscaler_preset = Some("M".to_owned());
        s.ray_reconstruction = false;
        s.neural_rendering = true;
        s.framewarp = None;
        s.cpu_game_pct = Some(48.0);
        s.cpu_busiest_pct = Some(95.0);
        s.gpu_busy_pct = Some(99.0);
        s.pipelines_making = 2;
        s.pipelines_queued = 14;
        s.limiter = LimiterInfo::from_diagnosis(&Diagnosis::VramFull {
            usage: Usage { used: 16_700 << 20, budget: 16_000 << 20 },
            fix: VramFix::TextureDetail,
        });
        let pools = vec![
            (Pool::Streamed, 5_100 << 20),
            (Pool::Textures, 2_800 << 20),
            (Pool::AliasPool, 1_750 << 20),
            (Pool::RayTracing, 1_450 << 20),
            (Pool::Copies, 980 << 20),
            (Pool::Geometry, 720 << 20),
        ];
        s.vram = Some(VramInfo::from_live(
            16_700 << 20,
            Some(14_200 << 20),
            16_000 << 20,
            1_430 << 20,
            16_000 << 20,
            pools,
            300 << 20,
            13_100 << 20,
        ));
        s
    }

    fn progress_panel(made: u64, total: u64, pressure: Option<&str>) -> crate::overlay::Panel {
        use crate::overlay::{Band, Panel, Row, Span, Tone};
        let filled = if total == 0 { u16::MAX } else { (made * u64::from(u16::MAX) / total) as u16 };
        let mut rows = vec![
            Row {
                band: Band::Plain,
                spans: vec![
                    Span { column: 0, text: "Compiling pipelines".into(), tone: Tone::Text },
                    Span { column: 28, text: format!("{made} / {total}"), tone: Tone::Value },
                ],
            },
            Row {
                band: Band::Meter { parts: vec![(filled, [255, 116, 190])], mark: None, thick: 4 },
                spans: Vec::new(),
            },
        ];
        if let Some(msg) = pressure {
            rows.push(Row { band: Band::Plain, spans: vec![Span { column: 0, text: msg.into(), tone: Tone::Value }] });
        }
        Panel { columns: 40, rows, tabs: Vec::new(), active_tab: 0 }
    }

    #[test]
    fn render_side_by_side_f9_preview_png_when_requested() {
        let Some(out_path) = std::env::var_os("NEBULA_F9_PREVIEW_OUT") else {
            return;
        };
        let (w, h) = (1500u32, 1430u32);
        let mut scene = preview_scene(w, h);
        let theme = GlassTheme::from_palette(OverlayPalette::NEBULA);

        let simple = sample_snapshot(HudMode::Simple);
        let (c_simple, _) = render_perf_hud_with_layout(&simple, 1920, 1080, 96, 1080, 100, &theme).unwrap();
        let mut simple_mem = sample_snapshot(HudMode::Simple);
        simple_mem.fg_shown_fps = None;
        simple_mem.fg_multiplier = None;
        simple_mem.limiter = LimiterInfo::from_diagnosis(&Diagnosis::LowMemory { left: 1 << 30, shared: false });
        let (c_simple2, _) = render_perf_hud_with_layout(&simple_mem, 1920, 1080, 96, 1080, 100, &theme).unwrap();
        let (c_full, _) =
            render_perf_hud_with_layout(&sample_snapshot(HudMode::Full), 1920, 1080, 96, 1080, 100, &theme).unwrap();
        let (c_stress, _) = render_perf_hud_with_layout(&stress_snapshot(), 1920, 1080, 96, 1080, 100, &theme).unwrap();

        let (c_pipe, _) =
            render_pipeline_progress_for_output(&progress_panel(5_607, 18_204, None), 1920, 1080, 96, 1080, &theme)
                .unwrap();
        let (c_pipe2, _) = render_pipeline_progress_for_output(
            &progress_panel(412, 1_890, Some("Low free RAM - up to 2 workers")),
            1920,
            1080,
            96,
            1080,
            &theme,
        )
        .unwrap();
        let gib = 1u64 << 30;
        let vram_alert = crate::overlay::advisor::alert_panel(crate::overlay::advisor::Cause::Vram {
            usage: Usage { used: 68 * gib / 10, budget: 67 * gib / 10 },
            fix: VramFix::RayReconstruction,
        });
        let (c_alert, _) = render_alert_for_output(&vram_alert, 1920, 1080, 96, 1080, &theme).unwrap();
        let mem_alert =
            crate::overlay::advisor::alert_panel(crate::overlay::advisor::Cause::LowCommit { left: gib });
        let (c_alert2, _) = render_alert_for_output(&mem_alert, 1920, 1080, 96, 1080, &theme).unwrap();

        c_simple.composite_onto(&mut scene, 10, 10);
        c_simple2.composite_onto(&mut scene, 10, 10 + c_simple.height as i32 + 10);
        c_full.composite_onto(&mut scene, 300, 10);
        c_stress.composite_onto(&mut scene, 640, 10);
        c_pipe.composite_onto(&mut scene, 980, 10);
        c_pipe2.composite_onto(&mut scene, 980, 10 + c_pipe.height as i32 + 4);
        c_alert.composite_onto(&mut scene, 960, 260);
        c_alert2.composite_onto(&mut scene, 960, 260 + c_alert.height as i32 + 4);

        // Feature pills: everything on, the usual preset and nothing, on dark and light glass.
        let every = |mode| PerfSnapshot { neural_rendering: true, ..sample_snapshot(mode) };
        let none = |mode| PerfSnapshot {
            upscaler: None,
            upscaler_preset: None,
            ray_reconstruction: false,
            rt_active: false,
            hdr_active: false,
            fg_multiplier: None,
            ..sample_snapshot(mode)
        };
        let light = GlassTheme::from_palette(OverlayPalette::parse("paper"));
        let mut x = 10;
        let native = PerfSnapshot {
            render_size: Some((2560, 1440)),
            output_size: Some((2560, 1440)),
            upscaler_preset: Some("F".to_owned()),
            ..every(HudMode::Full)
        };
        for (snap, theme) in [
            (native, &theme),
            (every(HudMode::Full), &light),
            (none(HudMode::Full), &theme),
        ] {
            let (card, _) = render_perf_hud_with_layout(&snap, 1920, 1080, 96, 1080, 100, theme).unwrap();
            card.composite_onto(&mut scene, x, 870);
            x += card.width as i32 + 6;
        }
        let mut y = 870;
        for (snap, theme) in [
            (every(HudMode::Simple), &theme),
            (every(HudMode::Simple), &light),
            (none(HudMode::Simple), &theme),
        ] {
            let (card, _) = render_perf_hud_with_layout(&snap, 1920, 1080, 96, 1080, 100, theme).unwrap();
            card.composite_onto(&mut scene, x, y);
            y += card.height as i32 + 4;
        }

        let rgb = scene.composite_over_rgb([0, 0, 0]);
        let png = encode_png_rgb(w, h, &rgb);
        let path = std::path::PathBuf::from(out_path);
        if let Some(parent) = path.parent() {
            std::fs::create_dir_all(parent).expect("create preview dir");
        }
        std::fs::write(&path, png).expect("write preview PNG");
    }

    #[test]
    fn pipeline_progress_card_renders_cleanly_with_and_without_pressure() {
        let theme = GlassTheme::from_palette(OverlayPalette::NEBULA);
        let plain = progress_panel(1420, 1890, None);
        assert!(is_pipeline_progress_panel(&plain));
        let (c_plain, inset_plain) =
            render_pipeline_progress_for_output(&plain, 1920, 1080, 96, 1080, &theme).unwrap();
        assert!(c_plain.width >= 280 && c_plain.height >= 60 && inset_plain > 0);

        let pressured = progress_panel(412, 1890, Some("Low free RAM - up to 2 workers"));
        let (c_warn, _) =
            render_pipeline_progress_for_output(&pressured, 3840, 2160, 144, 2160, &theme).unwrap();
        assert!(c_warn.height > c_plain.height);
        clear_pipeline_backdrop_cache();
    }

    #[test]
    fn the_shader_pace_starts_late_and_forgets_a_stall() {
        assert_eq!(time_left(42.4), "42 s");
        assert_eq!(time_left(125.0), "2 min 05 s");
        assert_eq!(time_left(3720.0), "1 h 02 min");
        let start = std::time::Instant::now();
        let at = |ms| start + std::time::Duration::from_millis(ms);
        let mut pace = PipelinePace::new(100, 1000, start);
        assert!(pace.sample(110, 1000, at(600)).is_none());
        let (per_second, left) = pace.sample(200, 1000, at(2000)).expect("a pace after a while");
        assert!(per_second > 0.0 && left > 0.0);
        assert!(pace.sample(200, 1000, at(5500)).is_none(), "a stall shows no time");
        assert!(pace.sample(10, 1000, at(6000)).is_none(), "a new batch starts over");
        assert!(pace.sample(1000, 1000, at(7000)).is_none());
    }
}
