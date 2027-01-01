//! A tree near by changes from its flat picture into its model over 10 metres in place of 5. In a car at speed 5 metres are a
//! quarter of a second, which looks as if the tree went and another came. The distance at which the change ends is the title's.
//! Off with `LARP_TREE_FADE=0`, asked once as the game starts.
//!
//! The length is one load in `CS_Tree_BatchCull`'s packet, for trees alone; it reads the title's own 10.0 here. From the native
//! version (`native/crates/tequila-pc/src/engine/tree_fade.rs`, GPL-3.0-or-later).

/// `vmovss xmm0, dword ptr [r15 + 0x334]`.
const LOAD: (usize, [u8; 9]) = (0x35a_40d8, [0xc4, 0xc1, 0x7a, 0x10, 0x87, 0x34, 0x03, 0x00, 0x00]);
/// The title's 10.0.
const TEN: usize = 0x615_9bd0;
/// `vmovss xmm0, dword ptr [rip + (TEN - (LOAD + 8))]; nop`.
const LONGER: [u8; 9] = [0xc5, 0xfa, 0x10, 0x05, 0xf0, 0x5a, 0xbb, 0x02, 0x90];

fn wanted(said: Option<&str>) -> bool {
    !said.is_some_and(|v| matches!(v.trim().to_ascii_lowercase().as_str(), "0" | "5" | "5m" | "off" | "false" | "no" | "stock"))
}

/// # Safety
/// `base` is where the title of this `hash` is mapped, and none of its code runs yet.
pub unsafe fn install(hash: &str, base: usize) {
    if !hash.eq_ignore_ascii_case(crate::poolfix::image::BUILD) || !wanted(std::env::var("LARP_TREE_FADE").ok().as_deref()) {
        return;
    }
    // SAFETY: by contract.
    match unsafe { lengthen(base) } {
        Ok(()) => tracing::info!("trees: near ones change over 10 m in place of 5 (LARP_TREE_FADE=0: as the game has it)"),
        Err(why) => tracing::warn!("trees: near ones change over 5 m, as the game has it: {why}"),
    }
}

/// # Safety
/// As for [`install`].
unsafe fn lengthen(base: usize) -> Result<(), String> {
    // SAFETY: a number of the title's, in its mapped image.
    if unsafe { ((base + TEN) as *const f32).read_unaligned() } != 10.0 {
        return Err("the title's 10.0 is not where it was".into());
    }
    // SAFETY: by contract; it compares what is there first.
    unsafe { larp_loader::patch(base + LOAD.0, &LOAD.1, &LONGER) }.map_err(|e| e.to_string())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_load_reads_the_titles_ten() {
        let far = i32::from_le_bytes(LONGER[4..8].try_into().unwrap());
        assert_eq!((LOAD.0 + 8) as i64 + i64::from(far), TEN as i64);
        assert!(wanted(None) && wanted(Some("10")) && !wanted(Some(" OFF ")) && !wanted(Some("0")));
    }

    #[test]
    fn only_what_is_known_is_changed() {
        let mut image = vec![0u8; TEN + 16];
        let base = image.as_ptr() as usize;
        // SAFETY: memory of our own, as large as what is read and written.
        assert!(unsafe { lengthen(base) }.is_err());
        image[TEN..TEN + 4].copy_from_slice(&10.0f32.to_le_bytes());
        // SAFETY: as above.
        assert!(unsafe { lengthen(base) }.is_err() && image[LOAD.0..LOAD.0 + 9] == [0; 9]);
        image[LOAD.0..LOAD.0 + 9].copy_from_slice(&LOAD.1);
        // SAFETY: as above.
        unsafe { lengthen(base) }.unwrap();
        assert_eq!(image[LOAD.0..LOAD.0 + 9], LONGER);
    }
}
