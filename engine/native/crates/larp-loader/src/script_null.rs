//! A script's method call on an object that is gone (build 1.0.2.1), answered "no" instead of
//! ending the game. On by default, `LARP_SCRIPT_NULL=0` leaves the crash.
//!
//! The title's script interpreter reads a called object's class at `+0x3de5cea` without looking
//! whether there is an object. Mission scripts whose object is gone by then end the game there
//! (three scripts seen, each at the same place of its script every time). Where the
//! script's next steps show that one answer is right (`one_answer_is_right`), a call without an object
//! is given the answer 0: the arguments are taken off the script's stack but for the first slot, which is
//! the missing object itself and so already 0, and the interpreter goes on as after any call. The script
//! then takes the way it has for "no". Every other call is left alone, and the log says which steps
//! follow it: how many answers it has is not known there, and one too few would do harm.
//!
//! The place, the stack's layout and the way back in are those of Vodka 0.8.1's guard for one such
//! call (`parachute_guard.rs`, GPL-3.0-or-later); the reading of the next steps is Darner's
//! (`darner-loader` `script_null.rs`, GPL-3.0-or-later); which steps show that one answer is right is
//! Mandy's (`5ffb6c5ad`, GPL-3.0-or-later).

use crate::crash::diagnostic_read;
use std::sync::atomic::{AtomicUsize, Ordering::Relaxed};
use windows_sys::Win32::Foundation::EXCEPTION_ACCESS_VIOLATION;
use windows_sys::Win32::System::Diagnostics::Debug::{CONTEXT, EXCEPTION_RECORD, WriteProcessMemory};
use windows_sys::Win32::System::Threading::GetCurrentProcess;

/// `mov rdi, [r15] ; mov rcx, rdi ; vzeroupper`: the object's class read.
const READ: (usize, [u8; 9]) = (0x3de_5cea, [0x49, 0x8b, 0x3f, 0x48, 0x89, 0xf9, 0xc5, 0xf8, 0x77]);
/// Where the interpreter goes on after a call: `lea r12, [the steps' table] ; jmp`.
const GO_ON: (usize, [u8; 12]) = (0x3de_5e47, [0x4c, 0x8d, 0x25, 0xb2, 0xda, 0x76, 0x02, 0xe9, 0xd2, 0x37, 0, 0]);
/// The most arguments a call may have here (the count is a byte of the step).
const MOST_ARGS: u64 = 255;

fn read<const N: usize>(at: usize) -> Option<[u8; N]> {
    let mut b = [0; N];
    diagnostic_read(at, &mut b).then_some(b)
}

fn word(base: usize, offset: usize) -> Option<usize> {
    Some(usize::from_le_bytes(read(base.checked_add(offset)?)?))
}

/// The number of the step whose two bytes are `b`, as the interpreter finds it (`+0x3de2671`).
fn step(b: [u8; 2]) -> u16 {
    u16::from_le_bytes(b).wrapping_mul(0x3315)
}

/// What is read of the script's next steps: a step's number, a byte of its own at the most, and the number of the one behind it.
const NEXT: usize = 5;

/// The numbers of the two steps at `next`; the second behind one alone whose length is known here.
fn next_steps(next: [u8; NEXT]) -> (u16, Option<u16>) {
    let at = |at: usize| step([next[at], next[at + 1]]);
    let second = match at(0) {
        0x18..=0x1e | 0x21..=0x2b | 0x80 => Some(at(2)),
        0x09 | 0x17 | 0x20 | 0x81 => Some(at(3)),
        _ => None,
    };
    (at(0), second)
}

/// Whether a single 0 is the right answer of the call before the steps at `next`. A jump on the answer, or on it and a small
/// number compared (32 such jumps); the function ends (`0x90`, `0x91`), which puts the stack back whatever lies on it; or one
/// value is thrown away or stored and then it ends.
fn one_answer_is_right(next: [u8; NEXT]) -> bool {
    match next_steps(next) {
        (0x9f..=0xa4 | 0x90 | 0x91, _) => true,
        (0x21..=0x2b, Some(0xa5..=0xc4)) => true,
        (0x80 | 0x09 | 0x17..=0x1e, Some(0x90)) => true,
        _ => false,
    }
}

/// What the script does next, for the log.
fn goes_on(next: [u8; NEXT]) -> String {
    let (first, second) = next_steps(next);
    format!("the script goes on with step {first:#x}{}", second.map_or(String::new(), |second| format!(" and {second:#x}")))
}

/// Whether `LARP_SCRIPT_NULL` (its value) leaves the crash.
fn off(value: Option<&std::ffi::OsStr>) -> bool {
    value.is_some_and(|v| v == "0")
}

/// Where the title is mapped; nought: such a call is left to crash.
static TITLE: AtomicUsize = AtomicUsize::new(0);

/// Has such calls answered in the title mapped at `base`, the build these places are of; whether it does.
pub fn answer_gone_objects(base: usize) -> bool {
    let on = !off(std::env::var_os("LARP_SCRIPT_NULL").as_deref()) && read(base + READ.0) == Some(READ.1) && read(base + GO_ON.0) == Some(GO_ON.1);
    TITLE.store(if on { base } else { 0 }, Relaxed);
    on
}

/// Answers such a call and lets the thread go on: whether it did.
pub(crate) fn recover(record: &EXCEPTION_RECORD, ctx: &mut CONTEXT) -> bool {
    if record.ExceptionCode != EXCEPTION_ACCESS_VIOLATION || ctx.R15 != 0 {
        return false;
    }
    let Some(base) = (ctx.Rip as usize).checked_sub(READ.0) else { return false };
    base == TITLE.load(Relaxed) && recover_at(base, record, ctx)
}

fn recover_at(base: usize, record: &EXCEPTION_RECORD, ctx: &mut CONTEXT) -> bool {
    if record.NumberParameters != 2
        || record.ExceptionInformation[..2] != [0, 0]
        || ctx.R15 != 0
        || !(1..=MOST_ARGS).contains(&ctx.R14)
        || base == 0
        || base.checked_add(READ.0) != Some(ctx.Rip as usize)
        || read(base + READ.0) != Some(READ.1)
        || read(base + GO_ON.0) != Some(GO_ON.1)
    {
        return false;
    }
    let Some(call) = call_of(ctx) else { return false };
    let (kind, method, at, script) = (ctx.Rbx as u32, ctx.Rbp as u32, call.at, call.script);
    if !one_answer_is_right(call.next) {
        tracing::warn!("script {script:#010x}: method {method} of type {kind:#x} called at {at:#x} on an object that is gone, left to crash: {}", goes_on(call.next));
        return false;
    }
    let top = call.args + 8;
    let mut wrote = 0;
    // SAFETY: the kernel checks the place, which was read above as the script stack's top; the
    // new top is inside the arguments it held.
    let ok = unsafe { WriteProcessMemory(GetCurrentProcess(), ctx.R13 as *mut _, (&raw const top).cast(), 8, &mut wrote) };
    if ok == 0 || wrote != 8 {
        return false;
    }
    ctx.Rbp = call.vm as u64;
    ctx.Rdi = ctx.R14 * 8;
    ctx.Rip = (base + GO_ON.0) as u64;
    static SEEN: std::sync::Mutex<Vec<(u32, usize)>> = std::sync::Mutex::new(Vec::new());
    let mut seen = SEEN.lock().unwrap_or_else(|e| e.into_inner());
    if !seen.contains(&(script, at)) {
        seen.push((script, at));
        tracing::warn!("script {script:#010x}: method {method} of type {kind:#x} called at {at:#x} on an object that is gone, answered 0 (LARP_SCRIPT_NULL)");
    }
    true
}

/// A call as the interpreter holds it: the script's state, the first argument's address, the
/// script's number and the place in it, and its next steps.
struct Call {
    vm: usize,
    args: usize,
    script: u32,
    at: usize,
    next: [u8; NEXT],
}

fn call_of(ctx: &CONTEXT) -> Option<Call> {
    let program = word(ctx.Rsp as usize, 0x50)?;
    let vm = word(ctx.Rsp as usize, 0x58)?;
    let pc = ctx.Rsi as usize;
    if vm.checked_add(0x90)? != ctx.R13 as usize || word(word(vm, 0x48)?, 0)? != pc {
        return None;
    }
    let args = word(vm, 0x90)?.checked_sub(ctx.R14 as usize * 8)?;
    if !args.is_multiple_of(8) || word(args, 0)? != 0 {
        return None;
    }
    Some(Call {
        vm,
        args,
        script: u32::from_le_bytes(read(program.checked_add(0x10)?)?),
        at: pc.checked_sub(word(program, 0xe8)?)?,
        next: read(pc)?,
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Two steps, by their numbers; the first with a byte of its own where it has one.
    fn steps(first: u16, second: u16) -> [u8; NEXT] {
        let bytes = |number| (0..=u16::MAX).map(u16::to_le_bytes).find(|&b| step(b) == number).unwrap();
        let ([a, b], [c, d]) = (bytes(first), bytes(second));
        if matches!(first, 0x09 | 0x17 | 0x20 | 0x81) { [a, b, 0x80, c, d] } else { [a, b, c, d, 0] }
    }

    #[test]
    fn one_answer_is_right_before_these_steps_alone() {
        assert!(one_answer_is_right([0x20, 0xa6, 0xc7, 0x7a, 0]));
        assert!(one_answer_is_right([0x57, 0x14, 0x45, 0x4c, 0]));
        assert!(!one_answer_is_right([0; NEXT]));
        // Each kind, and the numbers beside it. (The reasons and every pair: the Stable's test of the same name.)
        for (first, second, right) in [
            (0x9e, 0x90, false), (0x9f, 0x23, true), (0xa4, 0x23, true), (0xa5, 0x23, false),
            (0x20, 0xa9, false), (0x21, 0xa5, true), (0x2b, 0xc4, true), (0x2c, 0xa9, false),
            (0x23, 0xa4, false), (0x23, 0xb5, true), (0x23, 0xb6, true), (0x23, 0xc4, true), (0x23, 0xc5, false), (0x23, 0x23, false),
            (0x8f, 0x23, false), (0x90, 0x23, true), (0x91, 0x23, true), (0x92, 0x23, false),
            (0x80, 0x90, true), (0x80, 0x8f, false), (0x80, 0x91, false), (0x80, 0x80, false), (0x80, 0x23, false), (0x81, 0x90, false), (0x7f, 0x90, false),
            (0x08, 0x90, false), (0x09, 0x90, true), (0x0a, 0x90, false), (0x16, 0x90, false), (0x17, 0x90, true), (0x18, 0x90, true), (0x1e, 0x90, true),
            (0x1f, 0x90, false), (0x20, 0x90, false), (0x17, 0x17, false), (0x18, 0x19, false), (0x17, 0x91, false),
        ] {
            assert_eq!(one_answer_is_right(steps(first, second)), right, "{first:#x} {second:#x}");
        }
    }

    #[test]
    fn the_log_says_what_the_script_goes_on_with() {
        assert_eq!(goes_on(steps(0x80, 0x23)), "the script goes on with step 0x80 and 0x23");
        assert_eq!(goes_on(steps(0x81, 0x35)), "the script goes on with step 0x81 and 0x35");
        assert_eq!(goes_on(steps(0x35, 0x80)), "the script goes on with step 0x35");
    }

    #[test]
    fn on_unless_0() {
        assert!(!off(None));
        assert!(!off(Some("1".as_ref())));
        assert!(off(Some("0".as_ref())));
    }

    #[test]
    fn a_tested_call_without_an_object_is_answered_and_others_are_left() {
        let gap = GO_ON.0 - READ.0;
        let mut image = vec![0u8; gap + GO_ON.1.len()];
        image[..READ.1.len()].copy_from_slice(&READ.1);
        image[gap..].copy_from_slice(&GO_ON.1);
        let base = image.as_ptr() as usize - READ.0;
        let mut code = [0u8, 0, 0, 0, 0x57, 0x14, 0x45, 0x4c, 0];
        let first = code.as_mut_ptr();
        let pc = first as usize + 4;
        // SAFETY: a byte of `code`, which outlives every call.
        let step = |b: u8| unsafe { std::ptr::write_volatile(first.add(4), b) };
        let mut program = [0usize; 30];
        program[2] = 0x1234_5678;
        program[0xe8 / 8] = first as usize;
        let frame = [pc];
        let stack = [123usize, 0, 7, 8, 9, 10];
        let full = stack.as_ptr().wrapping_add(6) as usize;
        let mut vm = [0usize; 19];
        vm[0x48 / 8] = frame.as_ptr() as usize;
        vm[0x90 / 8] = full;
        let mut rsp = [0usize; 12];
        rsp[0x50 / 8] = program.as_ptr() as usize;
        rsp[0x58 / 8] = vm.as_ptr() as usize;
        // SAFETY: plain numbers, pointers and byte arrays.
        let (mut ctx, mut record): (CONTEXT, EXCEPTION_RECORD) = unsafe { (std::mem::zeroed(), std::mem::zeroed()) };
        ctx.Rip = (base + READ.0) as u64;
        ctx.Rsp = rsp.as_ptr() as u64;
        ctx.R13 = vm.as_mut_ptr().wrapping_add(0x90 / 8) as u64;
        ctx.R14 = 5;
        ctx.Rsi = pc as u64;
        record.ExceptionCode = EXCEPTION_ACCESS_VIOLATION;
        record.NumberParameters = 2;

        // Its answer not tested, a write, no arguments, an object there: left.
        step(0);
        assert!(!recover_at(base, &record, &mut ctx));
        step(0x57);
        record.ExceptionInformation[0] = 1;
        assert!(!recover_at(base, &record, &mut ctx));
        record.ExceptionInformation[0] = 0;
        ctx.R14 = 0;
        assert!(!recover_at(base, &record, &mut ctx));
        ctx.R14 = 4;
        assert!(!recover_at(base, &record, &mut ctx));
        ctx.R14 = 5;
        image[gap] ^= 1;
        assert!(!recover_at(base, &record, &mut ctx));
        image[gap] ^= 1;
        // SAFETY: read as the kernel wrote it, if it did.
        let top = || unsafe { std::ptr::read_volatile(vm.as_ptr().add(0x90 / 8)) };
        assert_eq!(top(), full);

        assert!(recover_at(base, &record, &mut ctx));
        assert_eq!(top(), full - 4 * 8);
        assert_eq!((ctx.Rip as usize, ctx.Rbp as usize, ctx.Rsi as usize), (base + GO_ON.0, vm.as_ptr() as usize, pc));
        assert_eq!(stack, [123, 0, 7, 8, 9, 10]);
    }
}
