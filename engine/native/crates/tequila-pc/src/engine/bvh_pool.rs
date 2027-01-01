//! The retail RT scene allocator chooses a 384- or 1,024-entry pool for moving
//! objects. Use the large allocation on cards with at least 10 GiB, preserving
//! the requested tier's animated object filter and all other quality settings.
//! Adapted from LMB v0.9.0 native/rt_scene.rs (GPL-3.0-or-later).
//!
//! At Low the engine also has room for the corners of moving objects that only a third of Medium's is: 1,048,576 a frame. Cars and people take theirs one
//! behind the other, and the first that does not fit fills the room up, so whoever comes behind it is in no reflection either. A card of 8 GB with memory
//! to spare gets Medium's room for them: 40 MiB, in two buffers the engine makes from this number right after it has set it.
//! `LARP_BVH_LOW_CORNERS=0` keeps the engine's. (From Mandy 2.2.7, GPL-3.0-or-later.)

use std::sync::atomic::{AtomicUsize, Ordering};

use super::image;

const ROOMY_CARD: u64 = 10 << 30;
const LARGE_POOL_TIER: u32 = 3;
const SIZE_STRUCTURES_CALL: usize = 0x00bf_b0d8;
const SIZE_STRUCTURES: usize = 0x0325_e740;
const ANIMATED_OBJECT_FILTER: usize = 0x0840_d8e2;
const CALL: [u8; 5] = [0xe8, 0x63, 0x36, 0x66, 0x02];

// In addition to the call target, check the tier comparison, large-pool
// selector store and the independent animated-object filter store.
const GUARDS: &[(usize, &[u8])] = &[
    (SIZE_STRUCTURES_CALL, &CALL),
    (
        SIZE_STRUCTURES,
        &[0x48, 0x83, 0xec, 0x28, 0x83, 0xf9, 0x03, 0x74, 0x3e],
    ),
    (0x0325_e78c, &[0xc6, 0x05, 0x45, 0x20, 0x1c, 0x05, 0x01]),
    (
        0x0325_e824,
        &[
            0x88, 0x05, 0xb8, 0xf0, 0x1a, 0x05, 0x48, 0x83, 0xc4, 0x28, 0xc3,
        ],
    ),
];

/// For how many corners of moving objects a frame has room.
const CORNERS: usize = 0x0842_07dc;
const LOW_CORNERS: u32 = 0x10_0000;
const MEDIUM_CORNERS: u32 = 0x30_0000;
/// Cards with less keep the engine's (one of 8 GB says a little under 8 GiB).
const CORNERS_CARD: u64 = 7 << 30;
/// So much has to be left on the card: as good as nothing is on it when the game begins, and the quality may be changed in play.
const CORNERS_LEFT: i64 = 1 << 30;
/// Who writes that number at Low and at Medium, the two buffers made from it, who asks for room, and who counts what is taken.
const CORNERS_GUARDS: &[(usize, &[u8])] = &[
    (0x0325_e759, &[0xc7, 0x05, 0x79, 0x20, 0x1c, 0x05, 0x00, 0x00, 0x10, 0x00]),
    (0x0325_e7d0, &[0xc7, 0x05, 0x02, 0x20, 0x1c, 0x05, 0x00, 0x00, 0x30, 0x00]),
    (0x00bf_b18e, &[0x8b, 0x15, 0x48, 0x56, 0x82, 0x07]),
    (0x00bf_b1fc, &[0x8b, 0x1d, 0xda, 0x55, 0x82, 0x07]),
    (
        0x0007_51c0,
        &[
            0x03, 0x0d, 0x46, 0x87, 0x39, 0x08, 0x8b, 0x05, 0x10, 0xb6, 0x3a, 0x08, 0x39, 0xc1, 0x76, 0x08, 0x89, 0x05, 0x36,
            0x87, 0x39, 0x08,
        ],
    ),
    (0x04ee_032a, &[0x8b, 0x3d, 0xdc, 0xd5, 0x52, 0x03]),
    (0x04ee_03b0, &[0x03, 0x7e, 0x1c, 0x89, 0x3d, 0x53, 0xd5, 0x52, 0x03]),
];

static BASE: AtomicUsize = AtomicUsize::new(0);

fn eligible(card_bytes: u64, enabled: bool) -> bool {
    enabled && card_bytes >= ROOMY_CARD
}

/// Whether a card of so many bytes is asked about the corners at all: one with 10 GiB has Ultra's room for them already.
fn small(card_bytes: u64, enabled: bool) -> bool {
    enabled && (CORNERS_CARD..ROOMY_CARD).contains(&card_bytes)
}

/// Whether the card has memory to spare: Windows lets the game have nearly all of its `card` bytes, so that no other program holds much, and enough of
/// that is left. `used`: what the game has and what it may have (nothing: nobody knows).
fn spare(card: u64, used: Option<[u64; 2]>) -> bool {
    /// What Windows and an ordinary desktop keep of a card.
    const USUAL: u64 = 5 << 28;
    used.is_some_and(|[used, room]| room + USUAL >= card && room as i64 - used as i64 >= CORNERS_LEFT)
}

/// The room for corners where the engine has set `own` for `tier`.
fn corners(tier: u32, own: u32, spare: bool) -> u32 {
    if tier == 0 && own == LOW_CORNERS && spare { MEDIUM_CORNERS } else { own }
}

unsafe extern "system" fn size_small(tier: u32) {
    let base = BASE.load(Ordering::Acquire);
    // SAFETY: the verified retail function, and the number it has just written, on its thread: the buffers are made from it behind this call.
    unsafe {
        let original: unsafe extern "system" fn(u32) = std::mem::transmute(base + SIZE_STRUCTURES);
        original(tier);
        if tier != 0 || !crate::render::finds_with_rays() {
            return;
        }
        let room = (base + CORNERS) as *mut u32;
        let own = room.read();
        let now = corners(tier, own, spare(crate::render::card_memory(), crate::render::card_memory_used()));
        if now != own {
            room.write(now);
        }
        tracing::info!("BVH pool: room for {now} corners of moving objects a frame (the engine's: {own})");
    }
}

unsafe extern "system" fn size_structures(tier: u32) {
    let base = BASE.load(Ordering::Acquire);
    // SAFETY: verified retail call site and stores. The engine sizes the whole
    // pool itself. Do not raise a counter without allocating its backing store.
    unsafe {
        let original: unsafe extern "system" fn(u32) = std::mem::transmute(base + SIZE_STRUCTURES);
        original(LARGE_POOL_TIER);
        ((base + ANIMATED_OBJECT_FILTER) as *mut u8).write(u8::from(tier == LARGE_POOL_TIER));
    }
}

/// # Safety
/// The title is mapped at base, hash verified, before startup.
pub(super) unsafe fn install(hash: &str, base: usize, card_bytes: u64) {
    let large = eligible(card_bytes, super::enabled("LARP_BVH_LARGE_POOL"));
    let small = small(card_bytes, super::enabled("LARP_BVH_LOW_CORNERS"));
    if hash != image::BUILD || base == 0 || !(large || small) {
        return;
    }
    for &(rva, bytes) in GUARDS.iter().chain(if small { CORNERS_GUARDS } else { &[] }) {
        if !image::matches(base, rva, bytes) {
            tracing::warn!(
                "BVH pool: unexpected bytes at title+{rva:#x}, keeping the original pool"
            );
            return;
        }
    }
    BASE.store(base, Ordering::Release);
    // SAFETY: verified original call, same signature, no running title threads.
    match unsafe {
        larp_loader::call_site(
            base + SIZE_STRUCTURES_CALL,
            &CALL,
            if small { size_small as *const () as usize } else { size_structures as *const () as usize },
        )
    } {
        Ok(()) if small => {}
        Ok(()) => tracing::info!(
            "BVH pool: 1024 moving objects, {} MiB of dedicated memory",
            card_bytes >> 20
        ),
        Err(why) => tracing::warn!("BVH pool: keeping the original pool: {why}"),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn low_gets_mediums_room_for_corners_only_where_the_card_has_it() {
        let cards = [0, 6 << 30, 8188 << 20, ROOMY_CARD - 1, ROOMY_CARD, 24 << 30];
        assert_eq!(cards.map(|card| small(card, true)), [false, false, true, true, false, false]);
        assert!(!small(8188 << 20, false));
        let card = 8188u64 << 20;
        assert!(spare(card, Some([200 << 20, 7200 << 20])));
        assert!(!spare(card, None) && !spare(card, Some([200 << 20, 6000 << 20])) && !spare(card, Some([6500 << 20, 7200 << 20])) && !spare(card, Some([8 << 30, 7 << 30])));
        assert_eq!([0, 1, 2, 3].map(|tier| corners(tier, LOW_CORNERS, true)), [MEDIUM_CORNERS, LOW_CORNERS, LOW_CORNERS, LOW_CORNERS]);
        assert_eq!([0, MEDIUM_CORNERS, 0x60_0000].map(|own| corners(0, own, true)), [0, MEDIUM_CORNERS, 0x60_0000]);
        assert_eq!(corners(0, LOW_CORNERS, false), LOW_CORNERS);
        // The program's own instructions write to that place.
        for (rva, bytes) in &CORNERS_GUARDS[..2] {
            let far = i32::from_le_bytes(bytes[2..6].try_into().unwrap());
            assert_eq!((rva + bytes.len()).wrapping_add_signed(far as isize), CORNERS);
        }
    }

    #[test]
    fn small_or_unknown_cards_keep_their_own_pool_even_when_enabled() {
        for bytes in [0, 6 << 30, 8 << 30, ROOMY_CARD - 1] {
            assert!(!eligible(bytes, true));
        }
        for bytes in [ROOMY_CARD, 12 << 30, 32 << 30] {
            assert!(eligible(bytes, true));
            assert!(!eligible(bytes, false));
        }
        assert_eq!(
            SIZE_STRUCTURES_CALL + 5 + u32::from_le_bytes(CALL[1..].try_into().unwrap()) as usize,
            SIZE_STRUCTURES
        );
    }

    #[test]
    #[ignore = "needs the game's program (TEQUILA_TEST_PROGRAM)"]
    fn retail_sizing_changes_the_pool_and_preserves_the_filter() {
        let laid = super::super::program_tests::lay_out();
        let base = laid.base;
        const LARGE_POOL: usize = 0x0842_07d8;
        let at = base + SIZE_STRUCTURES_CALL;
        // SAFETY: isolated verified image. The title's tier-3 path only stores
        // pool sizes and flags. No renderer or title thread has started.
        unsafe {
            install(image::BUILD, base, ROOMY_CARD - 1);
            assert!(image::matches(base, SIZE_STRUCTURES_CALL, &CALL));
            let guard = (base + GUARDS[2].0) as *mut u8;
            let byte = guard.read();
            guard.write(0xcc);
            install(image::BUILD, base, ROOMY_CARD);
            assert!(image::matches(base, SIZE_STRUCTURES_CALL, &CALL));
            guard.write(byte);
            install(image::BUILD, base, ROOMY_CARD);
            if !super::super::enabled("LARP_BVH_LARGE_POOL") {
                assert!(image::matches(base, SIZE_STRUCTURES_CALL, &CALL));
                return;
            }
            assert!(!image::matches(base, SIZE_STRUCTURES_CALL, &CALL));
            let rel = ((at + 1) as *const i32).read_unaligned();
            let hooked: unsafe extern "system" fn(u32) =
                std::mem::transmute((at + 5).wrapping_add_signed(rel as isize));
            for tier in 0..=4 {
                ((base + LARGE_POOL) as *mut u8).write(0);
                hooked(tier);
                assert_eq!(((base + LARGE_POOL) as *const u8).read(), 1);
                assert_eq!(
                    ((base + ANIMATED_OBJECT_FILTER) as *const u8).read(),
                    u8::from(tier == LARGE_POOL_TIER)
                );
            }
        }
    }
}
