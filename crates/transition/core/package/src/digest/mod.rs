const DIGEST_BYTE_COUNT: usize = 20;
use alloc::borrow::ToOwned;
use alloc::string::String;

use crate::Error;

const DIGEST_LENGTH: usize = 32;
const BASE32_ALPHABET: &[u8; 32] = b"0123456789abcdfghijklmnpqrsvwxyz";
const BITS_PER_CHARACTER: usize = 5;
const BITS_PER_BYTE: usize = 8;
const CHARACTER_MASK: u32 = 31;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PackageDigest {
    text: String,
}

impl From<&[u8; 32]> for PackageDigest {
    fn from(hash: &[u8; 32]) -> Self {
        let digest_bytes = &hash[..DIGEST_BYTE_COUNT];
        let character_count = (DIGEST_BYTE_COUNT * BITS_PER_BYTE).div_ceil(BITS_PER_CHARACTER);
        let mut text = String::with_capacity(character_count);
        for character_position in (0..character_count).rev() {
            let bit_position = character_position * BITS_PER_CHARACTER;
            let byte_index = bit_position / BITS_PER_BYTE;
            let bit_shift = bit_position % BITS_PER_BYTE;
            let low_bits = digest_bytes.get(byte_index).copied().map_or(0, u32::from) >> bit_shift;
            let high_bits = digest_bytes
                .get(byte_index + 1)
                .copied()
                .map_or(0, u32::from)
                << (BITS_PER_BYTE - bit_shift);
            let alphabet_index = (low_bits | high_bits) & CHARACTER_MASK;
            let character = BASE32_ALPHABET
                .iter()
                .zip(0..)
                .find_map(|(alphabet_character, index): (&u8, u32)| {
                    (index == alphabet_index).then_some(char::from(*alphabet_character))
                })
                .unwrap_or('0');
            text.push(character);
        }
        Self { text }
    }
}

impl TryFrom<&str> for PackageDigest {
    type Error = Error;

    fn try_from(text: &str) -> Result<Self, Self::Error> {
        let is_digest = text.len() == DIGEST_LENGTH
            && text
                .bytes()
                .all(|character| BASE32_ALPHABET.contains(&character));
        if is_digest {
            Ok(Self {
                text: text.to_owned(),
            })
        } else {
            Err(Error::DigestForm {
                text: text.to_owned(),
            })
        }
    }
}

impl PackageDigest {
    #[must_use]
    pub fn text(&self) -> &str {
        &self.text
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_digest_is_thirty_two_characters_of_the_base32_alphabet_of_nix() {
        let hash = [0xff_u8; 32];

        let digest = PackageDigest::from(&hash);

        assert_eq!(digest.text(), "zzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzz");
    }

    #[test]
    fn a_digest_reads_the_first_twenty_bytes_from_the_last_character() {
        let mut hash = [0_u8; 32];
        hash[0] = 1;
        hash[20] = 0xff;

        let digest = PackageDigest::from(&hash);

        assert_eq!(digest.text(), "00000000000000000000000000000001");
    }

    #[test]
    fn a_digest_read_back_from_its_text_equals_the_digest() -> Result<(), Error> {
        let digest = PackageDigest::from(&[7_u8; 32]);

        let read_digest = PackageDigest::try_from(digest.text())?;

        assert_eq!(read_digest, digest);
        Ok(())
    }

    #[test]
    fn a_text_with_a_letter_outside_the_alphabet_is_no_digest() {
        let text = "eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee";

        let digest = PackageDigest::try_from(text);

        assert!(matches!(digest, Err(Error::DigestForm { .. })));
    }
}
