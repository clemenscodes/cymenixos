pub mod encoding;

use std::collections::BTreeMap;

use crate::rewriting::encoding::EncodedReferences;
use crate::rewriting::encoding::EncodedReferencesParts;
use crate::rewriting::encoding::TextEncoding;

pub const REWRITING_REVISION: u32 = 3;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ReferenceRewriting {
    encodings: Vec<EncodedReferences>,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ReferenceRewritingParts {
    pub store_directory: String,
    pub replacements: BTreeMap<String, String>,
}

impl From<ReferenceRewritingParts> for ReferenceRewriting {
    fn from(parts: ReferenceRewritingParts) -> Self {
        let ReferenceRewritingParts {
            store_directory,
            replacements,
        } = parts;
        let encodings = [TextEncoding::Bytes, TextEncoding::WideCharacters]
            .into_iter()
            .map(|encoding| {
                EncodedReferences::from(EncodedReferencesParts {
                    encoding,
                    store_directory: &store_directory,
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
        for encoding in &self.encodings {
            encoding.rewrite(&mut rewritten_bytes);
        }
        rewritten_bytes
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn rewriting_factory() -> ReferenceRewriting {
        ReferenceRewriting::from(ReferenceRewritingParts {
            store_directory: "/nix/store/".to_owned(),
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
    fn a_reference_becomes_its_padded_place_and_keeps_every_byte_around_it() {
        let rewriting = rewriting_factory();
        let data = b"#!/nix/store/aaaa-bash-5.3/bin/bash\0PATH=/nix/store/cccc-bash:/x";

        let rewritten_bytes = rewriting.rewritten_bytes(data);

        assert_eq!(
            rewritten_bytes,
            b"#!/usr/lib///bbbb-bash-5.3/bin/bash\0PATH=/usr/lib///dddd-bash:/x"
        );
    }

    #[test]
    fn a_reference_in_wide_characters_becomes_its_place_in_wide_characters() {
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
    fn a_reference_outside_the_closure_and_the_bare_directory_stay_as_they_are() {
        let rewriting = rewriting_factory();
        let data = b"/nix/store/eeee-perl/bin and /nix/store/";

        let rewritten_bytes = rewriting.rewritten_bytes(data);

        assert_eq!(rewritten_bytes, data);
    }
}
