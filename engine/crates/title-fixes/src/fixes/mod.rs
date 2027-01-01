//! Fixes in the game's own code (build 1.0.2.1) for where it stops itself, reads what is gone, or stands still. The console seldom gets there; a PC
//! with a slow disk, a full card or another number of cores does. Both renderers use them: this folder is compiled into `shiraz-fixes` for Default
//! (`crates/shiraz-fixes`) and into the crate of the same name for Native (`native/crates/shiraz-fixes`), each over its own loader.
//!
//! Each names the code it changes by length and sum ([`code::Code`]) and leaves it alone where it is other code: another build, or a place that
//! something else in Shiraz changed first. Each has a switch in the environment to leave it out (docs/SWITCHES.md), and none is a setting.
//!
//! From Mandy classic (`apps/leonida`, 2026-12-27, GPL-3.0-or-later; docs/CREDITS.md): the finds, the places and most of the code are its authors'.
//! Shiraz put them into one crate, made the order one place ([`install`]) and left out what changes the look. Those of [`guard`] are from Bedrock.

mod broken_halves;
pub(crate) mod code;
mod guard;
mod in_place;
mod job_room;
mod known_faults;
mod late_mark;
mod late_pass;
mod light_cache;
mod late_unsubscribe;
mod list_room;
mod list_search;
mod loading;
mod many_doors;
pub(crate) mod mem;
mod missing_part;
pub(crate) mod place;
mod reset_pass;
mod script_end;
mod sound_effects;
mod spare_jobs;
mod step_locks;
pub(crate) mod switch;
mod tables;
mod task_end;
mod texture_room;
mod wheel_contacts;
mod world_clear;

/// The BLAKE3 of the one program the places are known in (1.0.2.1).
pub const BUILD: &str = "b99f876b74d4a77f03af5f878223b27bd647b5c35a79d5decd9f716504239e93";

/// Puts the fixes in their places in the program mapped at `base`, whose file has the BLAKE3 `blake3_hex`; none in another build. Last of all that
/// changes the program, before any of its code runs.
/// `mine`: what the renderer that calls has of its own in those places, by name: those are left out.
pub fn install(blake3_hex: &str, base: usize, mine: &[&str]) {
    if blake3_hex != BUILD {
        tracing::warn!("the fixes in the game's own code are for build 1.0.2.1: none is placed in this one");
        return;
    }
    let mut fixes: Vec<(&str, fn(&str, usize))> = vec![
        ("job_room", job_room::install),
        ("in_place", in_place::install),
        ("known_faults", known_faults::install),
        ("late_unsubscribe", late_unsubscribe::install),
        ("list_search", list_search::install),
        ("spare_jobs", spare_jobs::install),
        ("late_mark", late_mark::install),
        ("world_clear", world_clear::install),
        ("late_pass", late_pass::install),
        ("light_cache", light_cache::install),
        ("texture_room", texture_room::install),
        ("reset_pass", reset_pass::install),
        ("broken_halves", broken_halves::install),
        ("missing_part", missing_part::install),
        ("script_end", script_end::install),
        ("many_doors", many_doors::install),
        ("task_end", task_end::install),
        ("step_locks", step_locks::install),
        ("sound_effects", sound_effects::install),
        ("loading", loading::install),
        ("list_room", list_room::install),
        ("wheel_contacts", wheel_contacts::install),
    ];
    fixes.retain(|(name, _)| !mine.contains(name));
    for (_, install) in &fixes {
        install(blake3_hex, base);
    }
    tracing::info!("fixes in the game's own code: {} looked for their places ({})", fixes.len(), names(&fixes));
    if let Err(e) = std::thread::Builder::new().name("title fixes".into()).spawn(tell) {
        tracing::warn!("the fixes in the game's own code: what they did is not told: {e}");
    }
}

fn names(fixes: &[(&str, fn(&str, usize))]) -> String {
    fixes.iter().map(|(name, _)| *name).collect::<Vec<_>>().join(", ")
}

/// Writes in the log, now and then, what those did that cannot write it where they stand.
fn tell() {
    loop {
        std::thread::sleep(std::time::Duration::from_secs(5));
        for line in [list_search::notice(), spare_jobs::notice(), known_faults::notice()].into_iter().flatten() {
            tracing::warn!("{line}");
        }
    }
}
