//! What of earlier releases' shaders and pipelines this one keeps.
//!
//! A translation and a pipeline are known by what made them, so another translator would make all of them again: more than 100,000 pipelines, up to an
//! hour at the first start (Nebula Engine 1.9.0 was taken back for that). This release's translator makes the same bytes as 1.12's for every program
//! but those in [`CHANGED`], and 1.12's the same as 1.11's for every program but those in [`CHANGED_BY_1_12`]. Found by translating each of the 19,091
//! programs the game had made on the author's computer with both, for waves of 32 and of 64 lanes, and by comparing both packs of shaders written by
//! hand. So each program goes under the name of the translator that first made it as it is now.
//!
//! A program nobody compared stays under 1.11's name too. That is no mistake: what is kept there draws the same picture, it only lacks what is new.
//!
//! [`FILES`] ties all this to the translator that was compared. With any other nothing is taken over, and a test says so.

/// `LARP_TRANSLATOR_FILES` (`build.rs`) of the translator compared.
const FILES: &str = "685095a15e8da1f4";
/// `shader_cache::sources_digest` of 1.8.0, 1.10.0 and 1.11.0.
const SOURCES: &str = "7f0fdd4a8897250bc544b9e731443b1f262cf91f6a8a8f143a465c40ec6db364";
/// `shader_cache::sources_digest` of 1.12.0 and 1.12.1.
const SOURCES_OF_1_12: &str = "f74a152b67598f31dfb0e9f6270619ec8603b80187b1d494cb68cb64d2734709";
/// `shader_replace::identity` of 1.10.0's and 1.11.0's pack, then of 1.12.0's and 1.12.1's
/// (the second for cards whose shadow program is the one made without optimisation).
pub(crate) const REPLACEMENTS: &[&str] = &["71e0a99173564931c0b8acc52d2685a8e39c64dc52e3d02390fdac2a12b155cb"];
/// The programs that are made otherwise than by 1.12, in order.
const CHANGED: &[u64] = include!("earlier/changed.rs");
/// Those 1.12 made otherwise than 1.11, in order.
const CHANGED_BY_1_12: &[u64] = include!("earlier/changed_by_1_12.rs");

/// Whether this program has the translator compared.
pub(crate) fn same() -> bool {
    FILES == env!("LARP_TRANSLATOR_FILES")
}

/// Whether program `hash` (16 hex digits) is made otherwise than by `than`, or may be. `None`: a release with this very translator (2.0.0), which
/// makes all of them alike.
pub(crate) fn changed(hash: &str, than: Option<Release>) -> bool {
    u64::from_str_radix(hash, 16).map_or(true, |h| match than {
        None => false,
        Some(Release::Recent) => changed_number(h),
        Some(Release::Before) => changed_number(h) || by_1_12(h),
    })
}

fn changed_number(hash: u64) -> bool {
    CHANGED.binary_search(&hash).is_ok() || larp_shader::emit::hdr_join::needs_layer_constants(hash)
}

fn by_1_12(hash: u64) -> bool {
    CHANGED_BY_1_12.binary_search(&hash).is_ok()
}

/// The sources' digest the translation of `container` goes under, if not this translator's own.
pub(crate) fn sources_of(container: &[u8]) -> Option<(&'static [u8; 32], Release)> {
    static EARLIER: std::sync::OnceLock<Option<[[u8; 32]; 2]>> = std::sync::OnceLock::new();
    let digest = |hex| blake3::Hash::from_hex(hex).ok().map(|h| *h.as_bytes());
    let sources = EARLIER.get_or_init(|| same().then(|| Some([digest(SOURCES)?, digest(SOURCES_OF_1_12)?])).flatten()).as_ref()?;
    let hash = blake3::hash(container);
    let hash = u64::from_be_bytes(hash.as_bytes()[..8].try_into().expect("eight bytes"));
    let release = release_of(hash)?;
    Some((&sources[release as usize], release))
}

/// A release whose translations are kept.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum Release {
    /// 1.8, 1.10 and 1.11.
    Before = 0,
    /// 1.12.
    Recent = 1,
}

/// The one that first made program `hash` as it is now. `None`: this one.
fn release_of(hash: u64) -> Option<Release> {
    (!changed_number(hash)).then(|| if by_1_12(hash) { Release::Recent } else { Release::Before })
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Fails when the translator changes: players would wait for every shader and pipeline again. Compare the two, then write down what changed.
    #[test]
    fn the_translator_is_the_one_compared() {
        assert_eq!(FILES, env!("LARP_TRANSLATOR_FILES"));
        assert!(SOURCES != SOURCES_OF_1_12 && [SOURCES, SOURCES_OF_1_12].iter().all(|s| blake3::Hash::from_hex(s).is_ok()));
        assert!(!REPLACEMENTS.is_empty() && REPLACEMENTS.iter().all(|r| blake3::Hash::from_hex(r).is_ok()));
    }

    #[test]
    fn the_changed_ones_are_in_order_and_go_under_their_own_name() {
        for list in [CHANGED, CHANGED_BY_1_12] {
            assert!(!list.is_empty() && list.is_sorted_by(|a, b| a < b));
        }
        assert!(CHANGED.iter().all(|&h| release_of(h).is_none() && changed(&format!("{h:016x}"), Some(Release::Recent)) && !changed(&format!("{h:016x}"), None)));
        let only = CHANGED_BY_1_12.iter().copied().filter(|&h| !changed_number(h)).collect::<Vec<_>>();
        assert!(!only.is_empty() && only.iter().all(|&h| release_of(h) == Some(Release::Recent)));
        let name = format!("{:016x}", only[0]);
        assert!(changed(&name, Some(Release::Before)) && !changed(&name, Some(Release::Recent)));
        assert!(release_of(1) == Some(Release::Before) && !changed("0000000000000001", Some(Release::Before)));
        assert!([None, Some(Release::Recent), Some(Release::Before)].iter().all(|&than| changed("no hash", than)));
        assert_eq!(sources_of(b"another program").is_some(), same());
    }
}
