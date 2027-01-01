//! Repairs in the title's own code, for the native renderer. The code is the classic one's (`crates/title-fixes/src/fixes`), over this one's loader, so
//! that a repair goes into both at once. (As Shiraz has it.)
#![cfg(windows)]

pub(crate) use larp_loader as loader;

#[path = "../../../../crates/title-fixes/src/fixes/mod.rs"]
mod fixes;

pub use fixes::{BUILD, install};
pub use fixes::switch::on_by_default;
use fixes::switch;

/// Asks the engine how many frames it has made.
static FRAMES: std::sync::OnceLock<fn() -> u64> = std::sync::OnceLock::new();

/// The engine's count of its frames, for the guard that has to know whether the game still goes on. Before [`install`].
pub fn frames_by(count: fn() -> u64) {
    let _ = FRAMES.set(count);
}

pub(crate) fn frames() -> u64 {
    FRAMES.get().map_or(0, |count| count())
}
