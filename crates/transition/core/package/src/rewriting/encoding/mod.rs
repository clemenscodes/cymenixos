use alloc::collections::BTreeMap;
use alloc::string::String;
use alloc::vec::Vec;

const HASH_LENGTH: usize = 32;
const LONGEST_NAME_LENGTH: usize = 256;
const SEPARATOR: u8 = b'/';

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum TextEncoding {
    Bytes,
    WideCharacters,
}

impl TextEncoding {
    fn encoded_bytes(self, text: &str) -> Vec<u8> {
        match self {
            Self::Bytes => text.as_bytes().to_vec(),
            Self::WideCharacters => text.encode_utf16().flat_map(u16::to_le_bytes).collect(),
        }
    }

    fn unit_width(self) -> usize {
        match self {
            Self::Bytes => 1,
            Self::WideCharacters => 2,
        }
    }
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct EncodedReferences {
    encoding: TextEncoding,
    store_directory: Vec<u8>,
    hierarchy_directory: Vec<u8>,
    replacements: BTreeMap<Vec<u8>, Vec<u8>>,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct EncodedReferencesParts<'text> {
    pub encoding: TextEncoding,
    pub store_directory: &'text str,
    pub hierarchy_directory: &'text str,
    pub replacements: &'text BTreeMap<String, String>,
}

impl From<EncodedReferencesParts<'_>> for EncodedReferences {
    fn from(parts: EncodedReferencesParts<'_>) -> Self {
        let EncodedReferencesParts {
            encoding,
            store_directory,
            hierarchy_directory,
            replacements,
        } = parts;
        let encoded_hierarchy_directory = encoding.encoded_bytes(hierarchy_directory);
        let encoded_store_directory = encoding.encoded_bytes(store_directory);
        Self {
            encoding,
            hierarchy_directory: if encoded_hierarchy_directory.len()
                == encoded_store_directory.len()
            {
                encoded_hierarchy_directory
            } else {
                Vec::new()
            },
            store_directory: encoded_store_directory,
            replacements: replacements
                .iter()
                .map(|(source, target)| {
                    (
                        encoding.encoded_bytes(source),
                        encoding.encoded_bytes(target),
                    )
                })
                .collect(),
        }
    }
}

impl EncodedReferences {
    fn is_hash(&self, name: &[u8]) -> bool {
        let unit_width = self.encoding.unit_width();
        let hash_units: Vec<&[u8]> = name.chunks_exact(unit_width).take(HASH_LENGTH).collect();
        hash_units.len() == HASH_LENGTH
            && hash_units.iter().all(|unit| {
                let character = unit.first().copied().unwrap_or(0);
                let is_high_byte_empty = unit.iter().skip(1).all(|byte| *byte == 0);
                (character.is_ascii_lowercase() || character.is_ascii_digit()) && is_high_byte_empty
            })
    }

    #[must_use]
    pub fn reference_extent(&self) -> usize {
        self.store_directory.len() + LONGEST_NAME_LENGTH * self.encoding.unit_width()
    }

    pub fn rewrite_before(&self, data: &mut [u8], limit: usize) {
        let directory_length = self.store_directory.len();
        if directory_length == 0 {
            return;
        }
        let unit_width = self.encoding.unit_width();
        let mut position = 0;
        while let Some(offset) = data.get(position..).and_then(|remainder| {
            remainder
                .windows(directory_length)
                .position(|window| window == self.store_directory.as_slice())
        }) {
            let start = position + offset;
            if start >= limit {
                break;
            }
            let name_start = start + directory_length;
            let name_unit_count = data
                .get(name_start..)
                .unwrap_or_default()
                .chunks_exact(unit_width)
                .take(LONGEST_NAME_LENGTH)
                .take_while(|unit| {
                    let character = unit.first().copied().unwrap_or(0);
                    let is_high_byte_empty = unit.iter().skip(1).all(|byte| *byte == 0);
                    character != SEPARATOR && character.is_ascii_graphic() && is_high_byte_empty
                })
                .count();
            let maybe_replacement = (1..=name_unit_count).rev().find_map(|unit_count| {
                let candidate = data.get(start..name_start + unit_count * unit_width)?;
                let target = self.replacements.get(candidate)?;
                (target.len() == candidate.len()).then(|| target.clone())
            });
            match maybe_replacement {
                Some(target) => {
                    let end = start + target.len();
                    if let Some(span) = data.get_mut(start..end) {
                        span.copy_from_slice(&target);
                    }
                    position = end;
                }
                None if !self.hierarchy_directory.is_empty()
                    && self.is_hash(data.get(name_start..).unwrap_or_default()) =>
                {
                    if let Some(span) = data.get_mut(start..name_start) {
                        span.copy_from_slice(&self.hierarchy_directory);
                    }
                    position = name_start;
                }
                None => position = start + unit_width,
            }
        }
    }
}
