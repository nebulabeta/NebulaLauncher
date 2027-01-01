//! An interior that is no longer there is one without restrictions, for a check of the game's own.
//!
//! The function at title+0x625430 asks three things of an object's place. It asks for the interior (+0x4EF6280) at its start and holds the answer
//! against none; further on, for one kind of object, it asks again and reads the flags at +15h and +A1h without looking. An interior that has gone is
//! none there, and the read of address 15h ended the game at +0x62569D: on 2026-12-16 and again on 2026-12-22, by the same way each time.
//!
//! That one call goes to [`flags_of`] now. For an interior that is there it answers what the game's function answers; for none, a record of zeros: both
//! flags are down, and the function goes on where it goes for any interior without them, which holds its first answer against none by itself.
//! `LARP_PC_GAME_GUARDS=0` leaves the game's code as it is.

use std::sync::atomic::{AtomicU64, AtomicUsize, Ordering::Relaxed};

use crate::engine::title_code::{self, Site};

/// `mov rbx, rcx; mov ecx, [rcx+9Ch]`, the call, and both flags' tests with the ways they lead to.
const CHECK: Site = Site {
    at: 0x62_568F,
    bytes: &[
        0x48, 0x89, 0xCB, 0x8B, 0x89, 0x9C, 0x00, 0x00, 0x00, 0xE8, 0xE3, 0x0B, 0x8D, 0x04, // the call
        0xF6, 0x40, 0x15, 0x20, 0x40, 0xB5, 0x01, 0x0F, 0x85, 0x14, 0xFF, 0xFF, 0xFF, // test byte ptr [rax+15h], 20h; mov bpl, 1; jne
        0xF6, 0x80, 0xA1, 0x00, 0x00, 0x00, 0x20, 0x48, 0x89, 0xD9, // test byte ptr [rax+A1h], 20h; mov rcx, rbx
        0x0F, 0x85, 0x04, 0xFF, 0xFF, 0xFF, 0xE9, 0x13, 0xFE, 0xFF, 0xFF, // jne; jmp on
    ],
};
/// Where the call is in it.
const CALL: usize = 9;
const CALL_BYTES: [u8; 5] = [0xE8, 0xE3, 0x0B, 0x8D, 0x04];
/// The start of what it calls: `mov eax, ecx; and eax, 3E0000h; cmp eax, 60000h`.
const INTERIOR: Site = Site { at: 0x4EF_6280, bytes: &[0x89, 0xC8, 0x25, 0x00, 0x00, 0x3E, 0x00, 0x3D, 0x00, 0x00, 0x06, 0x00] };

/// What is read of an interior that is none: more than the last flag's place, all down.
static NONE: [u64; 0x100 / 8] = [0; 0x100 / 8];
/// The game's own function.
static ASK: AtomicUsize = AtomicUsize::new(0);
/// How many were not there: each would have ended the game.
static PASSED: AtomicU64 = AtomicU64::new(0);

extern "system" fn flags_of(place: u32) -> usize {
    // SAFETY: set to the game's function, compared, before the call leads here.
    let there = unsafe { std::mem::transmute::<usize, extern "system" fn(u32) -> usize>(ASK.load(Relaxed)) }(place);
    if there != 0 {
        return there;
    }
    let passed = PASSED.fetch_add(1, Relaxed) + 1;
    if title_code::to_say(passed) {
        tracing::info!("absent interior: {passed} checks of an interior that is gone so far (said at 1, 2, 4, 8, ...)");
    }
    NONE.as_ptr() as usize
}

/// # Safety
/// `base` is a mapped image that reaches past both, and no title code runs yet.
unsafe fn place(base: usize) -> Result<(), String> {
    // SAFETY: by contract.
    unsafe { title_code::compare(base, &[&CHECK, &INTERIOR]) }?;
    ASK.store(base + INTERIOR.at, Relaxed);
    // SAFETY: a direct call, compared above; ours takes and answers the same.
    unsafe { larp_loader::call_site(base + CHECK.at + CALL, &CALL_BYTES, flags_of as *const () as usize) }.map_err(|e| e.to_string())
}

/// Call before the game runs.
pub(super) fn install(base: usize) {
    // SAFETY: the mapped image of the build, before any thread of the game runs.
    title_code::guard(title_code::GUARDS, "an interior that is gone", "its flags are read at 0x15, which ends the game", || unsafe { place(base) });
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::engine::title_code::image::Image;

    #[test]
    fn the_call_is_the_one_of_the_function_that_finds_the_interior() {
        assert_eq!(CHECK.bytes[CALL..CALL + 5], CALL_BYTES);
        let distance = u32::from_le_bytes(CALL_BYTES[1..].try_into().unwrap()) as usize;
        assert_eq!(CHECK.at + CALL + 5 + distance, INTERIOR.at);
    }

    /// The game's own code of the check: 1 where a flag is up, 0 where it goes on. The function it asks answers the handle's entry of a table.
    #[test]
    fn a_flag_is_seen_as_before_and_an_interior_that_is_gone_has_none() {
        let image = Image::new(&[&CHECK, &INTERIOR]);
        // push rbx; push rbp; sub rsp, 28h
        let before = [0x53, 0x55, 0x48, 0x83, 0xEC, 0x28];
        image.write(CHECK.at - before.len(), &before);
        // mov eax, n; add rsp, 28h; pop rbp; pop rbx; ret
        let leave = |n| [0xB8, n, 0, 0, 0, 0x48, 0x83, 0xC4, 0x28, 0x5D, 0x5B, 0xC3];
        image.write(0x62_55BE, &leave(1));
        image.write(0x62_54D2, &leave(0));
        let record = |at: Option<usize>| {
            let mut r = Box::new([0u64; 0x100 / 8]);
            if let Some(at) = at {
                r[at / 8] = 0x20 << (at % 8 * 8);
            }
            r
        };
        let (plain, first, second) = (record(None), record(Some(0x15)), record(Some(0xA1)));
        let table = [plain.as_ptr() as usize, first.as_ptr() as usize, second.as_ptr() as usize, 0];
        // After the compared start: mov rax, table; mov ecx, ecx; mov rax, [rax+rcx*8]; ret
        let mut find = vec![0x48, 0xB8];
        find.extend((table.as_ptr() as u64).to_le_bytes());
        find.extend([0x89, 0xC9, 0x48, 0x8B, 0x04, 0xC8, 0xC3]);
        image.write(INTERIOR.at + INTERIOR.bytes.len(), &find);
        // SAFETY: the code just written, for this signature.
        let check = unsafe { std::mem::transmute::<usize, extern "system" fn(*const u32) -> u32>(image.base + CHECK.at - before.len()) };
        let ask = |handle: u32| {
            let mut object = [0u32; 0xA0 / 4];
            object[0x9C / 4] = handle;
            check(object.as_ptr())
        };
        let all = || [ask(0), ask(1), ask(2)];
        assert_eq!(all(), [0, 1, 1], "as the game has it");
        // SAFETY: the test's own image, which nothing runs now.
        unsafe { place(image.base) }.unwrap();
        assert_eq!(all(), [0, 1, 1], "as before");
        // Before, this read address 15h.
        assert_eq!(ask(3), 0);
    }

    #[test]
    fn other_code_is_left_as_it_is() {
        let sites = [&CHECK, &INTERIOR];
        Image::new(&sites).refuses_other_code(&sites, place);
    }
}
