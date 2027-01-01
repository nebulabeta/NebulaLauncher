//! What an entity is drawn by, made from a model that is gone. `LARP_PC_GAME_GUARDS=0` leaves the game's code as it is.
//!
//! When the game puts an entity in the world it works out how that one is drawn (title+0x82C970): it goes to the entity's own record, from there to the
//! model's description, and from there to a table (+18h of the description), one entry of 64 bytes for each level of detail (title+0x13F50F0). In a
//! player's session of 45 minutes, with cars and people from mods and the card's memory full, the description was no longer one: its table was at 15h,
//! and the game ended with a read of 49h (title+0x13F512F, 2026-12-30). Why it was gone is not known; the memory held something else by then.
//!
//! On 2027-01-01 the table was sound and the entry of the third level of detail was not: nothing stood for the first 200h bytes the game copies
//! from it, and it ended with a read of 0 in that copy (called at title+0x13F5187).
//!
//! The way to the table: the record's +10h says the model, the model's +10h its description, and the description's +18h the table. The game then
//! copies from two places the entry names (+18h, +28h), one of a second table of 40 bytes an entry (description's +28h; its entry's +18h), and one
//! the description names (+60h). The one call that leads there asks first, by the game's own reckoning of both entries, whether each of these can be
//! an address at all. If not, the game takes the way out it has itself for an entity with nothing to draw (title+0x82CBC4: the answer is no), which
//! its caller expects. The entity is not seen; the game goes on. Where all can be addresses nothing changes.
use std::sync::atomic::{AtomicU64, AtomicUsize, Ordering::Relaxed};

use crate::engine::title_code::{self, Site};

/// `call title+0x5516C80`, which reads the table.
const CALL: Site = Site { at: 0x82_CC0B, bytes: &[0xE8, 0x70, 0xA0, 0xCE, 0x04] };
/// `xor r13d, r13d; mov eax, r13d; lea rsp, [rbp+0FB8h]`: the way out, which sets the stack by itself.
const OUT: Site = Site { at: 0x82_CBC4, bytes: &[0x45, 0x31, 0xED, 0x44, 0x89, 0xE8, 0x48, 0x8D, 0xA5, 0xB8, 0x0F, 0, 0] };
/// `mov rcx, [rcx+10h]` in the function called: where the description comes from.
const READS: Site = Site { at: 0x551_6C9E, bytes: &[0x48, 0x8B, 0x49, 0x10] };
/// `mov r15, [rcx+10h]` in the one that one calls: the description, from the model.
const DESCRIPTION: Site = Site { at: 0x13F_5100, bytes: &[0x4C, 0x8B, 0x79, 0x10] };
/// `mov r12, [r15+18h]`: where its table does.
const TABLE: Site = Site { at: 0x13F_5128, bytes: &[0x4D, 0x8B, 0x67, 0x18] };
/// `mov rdx, [r12+r13+18h]` and its call: the copy that read 0.
const COPY: Site = Site { at: 0x13F_5182, bytes: &[0x4B, 0x8B, 0x54, 0x2C, 0x18, 0xE8] };
/// `movzx ecx, word [r15+20h]`, and the same of +30h: how many entries each table has.
const LEVELS: Site = Site { at: 0x13F_5139, bytes: &[0x41, 0x0F, 0xB7, 0x4F, 0x20] };
const PARTS: Site = Site { at: 0x13F_5153, bytes: &[0x41, 0x0F, 0xB7, 0x4F, 0x30] };
const SITES: [&Site; 8] = [&CALL, &OUT, &READS, &DESCRIPTION, &TABLE, &COPY, &LEVELS, &PARTS];
/// The function called.
const TITLE: usize = 0x551_6C80;

static GOES_ON: AtomicUsize = AtomicUsize::new(0);
static GOES_OUT: AtomicUsize = AtomicUsize::new(0);
static MET: AtomicU64 = AtomicU64::new(0);

/// Whether an address of the game can be this: it lies between 64 KiB and 128 TiB. Anything else ends the game when read.
fn address(at: usize) -> bool {
    (0x1_0000..0x7FFF_FFFF_0000).contains(&at)
}

/// Whether all the game copies for `record` can be read, by the reads the game makes itself (title+0x13F50F0 and +0x13F53B0), in its order.
///
/// # Safety
/// `record` is the game's own, which it reads next.
unsafe fn sound(record: usize) -> bool {
    // SAFETY: each place is read only after its address was asked about, and the game reads the same ones.
    unsafe {
        let word = |at: usize| (at as *const usize).read_unaligned();
        let count = |at: usize| (at as *const u16).read_unaligned();
        // The last entry for one past the end, as the game has it: both the count and the entry are bytes there.
        let held = |n: u16, asked: u8| if (n & 0xFF) > u16::from(asked) { asked } else { (n as u8).wrapping_sub(1) };
        let model = word(record + 0x10);
        if !address(model) {
            return false;
        }
        let description = word(model + 0x10);
        if !address(description) {
            return false;
        }
        let (levels, parts) = (word(description + 0x18), word(description + 0x28));
        if !address(levels) || !address(parts) || !address(word(description + 0x60)) {
            return false;
        }
        let asked = ((record + 0x51) as *const u8).read();
        let level = levels + usize::from(held(count(description + 0x20), asked)) * 0x40;
        if !address(word(level + 0x18)) || !address(word(level + 0x28)) {
            return false;
        }
        let kind = ((levels + usize::from(asked) * 0x40 + 0x34) as *const u32).read_unaligned();
        let n = count(description + 0x30);
        let found = (0..n.min(0x100) as usize).find(|i| ((parts + i * 0x28 + 0x20) as *const u32).read_unaligned() == kind);
        let part = parts + usize::from(held(n, found.unwrap_or(0) as u8)) * 0x28;
        address(word(part + 0x18))
    }
}

extern "system" fn says(record: usize) -> u32 {
    // SAFETY: the record of the call this stands in front of.
    u32::from(unsafe { sound(record) })
}

/// In the place of the function: its three arguments are kept over the question. The way out sets the stack itself, so the place to return to may
/// stay on it; `sub rsp, 38h` has it even for the calls.
#[unsafe(naked)]
unsafe extern "system" fn asks(record: usize, entity: usize, to: usize) {
    core::arch::naked_asm!(
        "sub rsp, 0x38",
        "mov [rsp+0x20], rcx",
        "mov [rsp+0x28], rdx",
        "mov [rsp+0x30], r8",
        "call {says}",
        "mov rcx, [rsp+0x20]",
        "mov rdx, [rsp+0x28]",
        "mov r8, [rsp+0x30]",
        "test eax, eax",
        "jz 2f",
        "add rsp, 0x38",
        "jmp qword ptr [rip+{on}]",
        "2:",
        "mov rcx, rdx",
        "call {met}",
        "add rsp, 0x38",
        "jmp qword ptr [rip+{out}]",
        says = sym says,
        on = sym GOES_ON,
        out = sym GOES_OUT,
        met = sym met,
    )
}

/// `entity`'s +9Ch says which model it is of; the game has read it by now.
extern "system" fn met(entity: *const u8) {
    let n = MET.fetch_add(1, Relaxed) + 1;
    if title_code::to_say(n) {
        // SAFETY: the game's own entity, whose +30h it has looked at before the call; none is said for a null one.
        let model = if entity.is_null() { 0 } else { unsafe { entity.add(0x9C).cast::<u32>().read_unaligned() } };
        tracing::warn!("a model with a part of its description gone (index {model:#x}): the entity is not drawn, the game goes on ({n} so far)");
    }
}

/// # Safety
/// `base` is the mapped program of the build, of which nothing runs yet.
unsafe fn place(base: usize) -> Result<(), String> {
    // SAFETY: by contract.
    unsafe { title_code::compare(base, &SITES) }?;
    GOES_ON.store(base + TITLE, Relaxed);
    GOES_OUT.store(base + OUT.at, Relaxed);
    let old: &[u8; 5] = CALL.bytes.try_into().expect("a call of five bytes");
    // SAFETY: as above; the call has just been compared.
    unsafe { larp_loader::call_site(base + CALL.at, old, asks as *const () as usize) }.map_err(|e| e.to_string())
}

/// Puts it in the program mapped at `base`, of which nothing runs yet.
pub(super) fn install(base: usize) {
    // SAFETY: by contract.
    title_code::guard(title_code::GUARDS, "an entity whose model's description is gone", "it ends the game at +0x13f512f", || unsafe { place(base) });
}

#[cfg(test)]
mod tests {
    use super::*;

    /// What the game's function does here: it answers through `to`.
    extern "system" fn title(_record: usize, _entity: usize, to: *mut u32) {
        // SAFETY: the test's own.
        unsafe { to.write(1) };
    }

    /// As in the game: rbp has the frame, the call is one of several, and the way out sets the stack by it.
    #[unsafe(naked)]
    unsafe extern "system" fn frame(_record: usize, _entity: usize, _to: *mut u32) -> u32 {
        core::arch::naked_asm!(
            "push rbp",
            "mov rbp, rsp",
            "sub rsp, 0x20",
            "call {asks}",
            "mov eax, 1",
            "mov rsp, rbp",
            "pop rbp",
            "ret",
            asks = sym asks,
        )
    }

    #[unsafe(naked)]
    unsafe extern "system" fn out() {
        core::arch::naked_asm!("xor eax, eax", "mov rsp, rbp", "pop rbp", "ret")
    }

    /// A model as the game has one: three levels of detail, two parts, and all the places it copies from.
    struct Model {
        levels: Vec<[usize; 8]>,
        parts: Vec<[usize; 5]>,
        description: [usize; 13],
        asked: u8,
    }

    const FINE: usize = 0x18_0000_0000;

    impl Model {
        fn whole(asked: u8) -> Self {
            let mut levels = vec![[0usize; 8]; 3];
            for (i, l) in levels.iter_mut().enumerate() {
                (l[3], l[5]) = (FINE, FINE);
                // +34h: the part it goes with, the upper half of the word at +30h.
                l[6] = (if i == 0 { 7 } else { 9 }) << 32;
            }
            let mut description = [0usize; 13];
            (description[4], description[6], description[12]) = (3, 2, FINE);
            Self { levels, parts: vec![[0, 0, 0, FINE, 7], [0, 0, 0, FINE, 9]], description, asked }
        }

        /// Asks as the game does, and says whether it went on.
        fn ask(mut self, table: Option<usize>) -> bool {
            self.description[3] = table.unwrap_or(self.levels.as_ptr() as usize);
            if self.description[5] == 0 {
                self.description[5] = self.parts.as_ptr() as usize;
            }
            // The model's own +18h is no table, and says nothing: the 1.12's first trial left out healthy cars by it.
            let model = [0, 0, self.description.as_ptr() as usize, 0];
            record(model.as_ptr() as usize, self.asked)
        }
    }

    fn record(model: usize, asked: u8) -> bool {
        let (mut record, mut called, entity) = ([0usize; 12], 0, [0u8; 0xA0]);
        record[2] = model;
        record[10] = usize::from(asked) << 8;
        // SAFETY: functions of our own, and memory of ours.
        let went_on = unsafe { frame(record.as_ptr() as usize, entity.as_ptr() as usize, &mut called) };
        assert_eq!(went_on, called);
        went_on == 1
    }

    #[test]
    fn only_what_cannot_be_read_takes_the_way_out() {
        GOES_ON.store(title as *const () as usize, Relaxed);
        GOES_OUT.store(out as *const () as usize, Relaxed);
        let with = |asked, change: fn(&mut Model)| {
            let mut m = Model::whole(asked);
            change(&mut m);
            m.ask(None)
        };
        // Whole ones are drawn, also a level past the last, which the game takes the last one for. (Its +34h is read unheld: kept in the table here.)
        for asked in 0..3 {
            assert!(with(asked, |_| ()), "level {asked}");
        }
        assert!(with(2, |m| m.description[4] = 2), "past the last level");
        assert!(with(2, |m| (m.description[4], m.levels[2][3]) = (2, 0)), "the last level is the one copied");
        // 2027-01-01: the third level names nothing. The others of that model stay drawn.
        assert!(!with(2, |m| m.levels[2][3] = 0));
        assert!(!with(2, |m| m.levels[2][5] = 0x15));
        assert!(with(0, |m| m.levels[2][3] = 0) && with(1, |m| m.levels[2][5] = 0));
        // The part goes by what the level asks for; with none found it is the first.
        assert!(!with(1, |m| m.parts[1][3] = 0) && with(0, |m| m.parts[1][3] = 0));
        assert!(!with(1, |m| (m.parts[0][3], m.parts[1][4]) = (0, 8)));
        assert!(!with(0, |m| m.description[12] = 0) && !with(0, |m| m.description[5] = 0x15));
        // 2026-12-30: the table itself.
        for table in [0, 0x15, 0xFFFF, 0x8000_0000_0000, 0x57D4_084F_3694_B400, usize::MAX] {
            assert!(!Model::whole(0).ask(Some(table)), "{table:#x}");
        }
        assert!(!record(0, 0) && !record(0x15, 0), "no model");
        for description in [0usize, 0x15] {
            assert!(!record([0, 0, description, 0].as_ptr() as usize, 0), "no description");
        }
        assert!(MET.load(Relaxed) >= 16);
        assert!(address(0x1_0000) && address(0x7FFF_FFFE_FFFF) && !address(0x7FFF_FFFF_0000));
    }

    #[test]
    fn other_code_is_left_alone() {
        crate::engine::title_code::image::Image::new(&SITES).refuses_other_code(&SITES, place);
    }
}
