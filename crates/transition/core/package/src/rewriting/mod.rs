pub mod encoding;

use alloc::collections::BTreeMap;
use alloc::string::String;
use alloc::vec::Vec;

use crate::rewriting::encoding::EncodedReferences;
use crate::rewriting::encoding::EncodedReferencesParts;
use crate::rewriting::encoding::TextEncoding;

pub const REWRITING_REVISION: u32 = 4;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ReferenceRewriting {
    encodings: Vec<EncodedReferences>,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ReferenceRewritingParts {
    pub store_directory: String,
    pub hierarchy_directory: String,
    pub replacements: BTreeMap<String, String>,
}

impl From<ReferenceRewritingParts> for ReferenceRewriting {
    fn from(parts: ReferenceRewritingParts) -> Self {
        let ReferenceRewritingParts {
            store_directory,
            hierarchy_directory,
            replacements,
        } = parts;
        let encodings = [TextEncoding::Bytes, TextEncoding::WideCharacters]
            .into_iter()
            .map(|encoding| {
                EncodedReferences::from(EncodedReferencesParts {
                    encoding,
                    store_directory: &store_directory,
                    hierarchy_directory: &hierarchy_directory,
                    replacements: &replacements,
                })
            })
            .collect();
        Self { encodings }
    }
}

impl ReferenceRewriting {
    #[must_use]
    pub fn rewritten_text(&self, text: &str) -> String {
        let rewritten_bytes = self.rewritten_bytes(text.as_bytes());
        String::from_utf8_lossy(&rewritten_bytes).into_owned()
    }

    #[must_use]
    pub fn rewritten_bytes(&self, data: &[u8]) -> Vec<u8> {
        let mut rewritten_bytes = data.to_vec();
        let limit = rewritten_bytes.len();
        self.rewrite_before(&mut rewritten_bytes, limit);
        rewritten_bytes
    }

    pub fn rewrite_before(&self, data: &mut [u8], limit: usize) {
        for encoding in &self.encodings {
            encoding.rewrite_before(data, limit);
        }
    }

    #[must_use]
    pub fn reference_extent(&self) -> usize {
        self.encodings
            .iter()
            .map(EncodedReferences::reference_extent)
            .max()
            .unwrap_or(0)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use alloc::borrow::ToOwned;

    fn rewriting_factory() -> ReferenceRewriting {
        ReferenceRewriting::from(ReferenceRewritingParts {
            store_directory: "/nix/store/".to_owned(),
            hierarchy_directory: "/usr/lib///".to_owned(),
            replacements: BTreeMap::from([
                (
                    "/nix/store/aaaa-bash-5.3".to_owned(),
                    "/usr/lib///bbbb-bash-5.3".to_owned(),
                ),
                (
                    "/nix/store/cccc-bash".to_owned(),
                    "/usr/lib///dddd-bash".to_owned(),
                ),
            ]),
        })
    }

    #[test]
    fn a_rewriting_before_a_limit_leaves_every_reference_from_the_limit_on_as_it_is() {
        let rewriting = rewriting_factory();
        let mut data =
            b"#!/nix/store/aaaa-bash-5.3/bin/bash\0PATH=/nix/store/cccc-bash:/x".to_vec();
        let limit = data.len() - "/nix/store/cccc-bash:/x".len();

        rewriting.rewrite_before(&mut data, limit);

        assert_eq!(
            data,
            b"#!/usr/lib///bbbb-bash-5.3/bin/bash\0PATH=/nix/store/cccc-bash:/x"
        );
    }

    #[test]
    fn a_reference_reaches_no_further_than_the_extent_of_the_rewriting() {
        let rewriting = rewriting_factory();

        let extent = rewriting.reference_extent();

        assert_eq!(extent, 2 * ("/nix/store/".len() + 256));
    }

    #[test]
    fn a_reference_becomes_its_padded_location_and_retains_every_byte_around_it() {
        let rewriting = rewriting_factory();
        let data = b"#!/nix/store/aaaa-bash-5.3/bin/bash\0PATH=/nix/store/cccc-bash:/x";

        let rewritten_bytes = rewriting.rewritten_bytes(data);

        assert_eq!(
            rewritten_bytes,
            b"#!/usr/lib///bbbb-bash-5.3/bin/bash\0PATH=/usr/lib///dddd-bash:/x"
        );
    }

    #[test]
    fn a_reference_in_wide_characters_becomes_its_location_in_wide_characters() {
        let rewriting = rewriting_factory();
        let wide_bytes =
            |text: &str| -> Vec<u8> { text.encode_utf16().flat_map(u16::to_le_bytes).collect() };
        let data = wide_bytes("/nix/store/aaaa-bash-5.3/libexec/helper");

        let rewritten_bytes = rewriting.rewritten_bytes(&data);

        assert_eq!(
            rewritten_bytes,
            wide_bytes("/usr/lib///bbbb-bash-5.3/libexec/helper")
        );
    }

    #[test]
    fn a_short_name_outside_the_closure_and_the_bare_directory_stay_as_they_are() {
        let rewriting = rewriting_factory();
        let data = b"/nix/store/eeee-perl/bin and /nix/store/";

        let rewritten_bytes = rewriting.rewritten_bytes(data);

        assert_eq!(rewritten_bytes, data);
    }

    #[test]
    fn a_path_of_a_hash_outside_the_closure_names_the_hierarchy_with_its_hash() {
        let rewriting = rewriting_factory();
        let data = b"/nix/store/0my2p7psgdzqc5pq6dyl4ld9w6g0np58-glibc-2.31-dev/include\0\
                     /nix/store/eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee-gcc-16.2";

        let rewritten_bytes = rewriting.rewritten_bytes(data);

        assert_eq!(
            rewritten_bytes,
            b"/usr/lib///0my2p7psgdzqc5pq6dyl4ld9w6g0np58-glibc-2.31-dev/include\0\
                     /usr/lib///eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee-gcc-16.2"
        );
    }

    #[test]
    fn a_path_of_a_hash_outside_the_closure_in_wide_characters_names_the_hierarchy() {
        let rewriting = rewriting_factory();
        let wide_bytes =
            |text: &str| -> Vec<u8> { text.encode_utf16().flat_map(u16::to_le_bytes).collect() };
        let data = wide_bytes("/nix/store/0my2p7psgdzqc5pq6dyl4ld9w6g0np58-qt/plugins");

        let rewritten_bytes = rewriting.rewritten_bytes(&data);

        assert_eq!(
            rewritten_bytes,
            wide_bytes("/usr/lib///0my2p7psgdzqc5pq6dyl4ld9w6g0np58-qt/plugins")
        );
    }
}
