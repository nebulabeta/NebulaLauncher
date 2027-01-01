//! Places where the game's own code ends the game, and what keeps it from that. `LARP_GAME_GUARDS=0` leaves all of them out.
//!
//! All but one are those of Tequila 1.0's native version (`native/crates/tequila-pc/src/engine`, GPL-3.0-or-later; the head of each file says whose it is:
//! PengVIn, Suspect, Darner, Kelvaroq-Resurrectum), brought to the classic version, which had none of them, for Nebula Engine 1.12: the image is the same.
//! `dead_drawable` and `absent_interior` are this engine's own. Each compares the game's code first and stands alone: where it differs, that one is left out and said in the log.
mod absent_interior;
mod addon_records;
mod dead_drawable;
mod entity_components;
mod event_pool;
mod interior_bounds;
mod kind_lookup;
mod model_check;
mod page_transitions;
mod requests;
mod title_code;
mod uploads;
mod vehicle_lod_distances;
mod vehicleguard;

/// The image all of them were written for.
const BUILD: &str = "b99f876b74d4a77f03af5f878223b27bd647b5c35a79d5decd9f716504239e93";

/// Changes some bytes of the game's code.
///
/// # Safety
/// `rva` is in the program mapped at `base`, and nobody runs that code now.
unsafe fn change(base: usize, rva: usize, old: &[u8], new: &[u8], what: &str) -> Result<(), String> {
    // SAFETY: by contract; the bytes are compared.
    unsafe { larp_loader::patch(base + rva, old, new) }.map_err(|e| format!("{what} at +{rva:#x}: {e}"))
}

/// # Safety
/// `base` is the mapped title image `hash` names, and no title thread runs yet.
pub unsafe fn install(hash: &str, base: usize) {
    if !hash.eq_ignore_ascii_case(BUILD) {
        return;
    }
    event_pool::install(base);
    vehicle_lod_distances::install(base);
    interior_bounds::install(base);
    entity_components::install(base);
    page_transitions::install(base);
    model_check::install(base);
    kind_lookup::install(base);
    addon_records::install(base);
    uploads::install(base);
    dead_drawable::install(base);
    absent_interior::install(base);
    // SAFETY: by contract.
    title_code::guard(title_code::GUARDS, "a request emptied while in work", "it ends the game with a read at 0x28", || unsafe { requests::install(base) });
    // SAFETY: by contract.
    unsafe { vehicleguard::install(hash, base) };
}

#[cfg(test)]
mod tests {
    /// Every guard and repair of the engine placed in the title's own image, one after the other, as a start does it: which stand, and which find their
    /// place taken. Needs `LARP_TEST_IMAGE`, the image as the engine keeps it (`cache/images/larp-image-*.dll`); nothing of the title runs.
    #[test]
    #[ignore = "needs the title's image (LARP_TEST_IMAGE)"]
    fn the_repairs_stand_beside_the_guards_in_the_titles_image() {
        use std::os::windows::ffi::OsStrExt;
        #[link(name = "kernel32")]
        unsafe extern "system" {
            fn LoadLibraryExW(name: *const u16, file: isize, flags: u32) -> usize;
        }
        let path = std::env::var_os("LARP_TEST_IMAGE").expect("LARP_TEST_IMAGE");
        let wide: Vec<u16> = path.encode_wide().chain([0]).collect();
        // SAFETY: mapped only (DONT_RESOLVE_DLL_REFERENCES): neither its entry nor its imports run.
        let base = unsafe { LoadLibraryExW(wide.as_ptr(), 0, 1) };
        assert_ne!(base, 0, "the image is not mapped");
        tracing_subscriber::fmt().with_max_level(tracing::Level::DEBUG).with_ansi(false).init();
        let build = super::BUILD;
        crate::jobpool::install(build, base);
        crate::poolfix::install(build, base);
        crate::poolfull::install(build, base);
        // SAFETY: the image as mapped above; none of its threads exists.
        unsafe {
            super::install(build, base);
            larp_hle::crashguard::install(build, base);
            larp_hle::repairguard::install(build, base);
        }
        println!("=== repairs");
        title_fixes::install(build, base, &[]);
    }
}
