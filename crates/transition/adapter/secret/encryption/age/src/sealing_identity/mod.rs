use age::x25519;
use age_core::primitives::bech32_encode;
use bech32::Hrp;

use crate::error::Error;
use crate::error::program_error;

const IDENTITY_PREFIX: &str = "AGE-SECRET-KEY-";
const KEY_BYTES: usize = 32;
const RADIX: u32 = 16;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct SealingIdentity {
    text: String,
}

fn try_decode_key(sealing_key: &str) -> Result<[u8; KEY_BYTES], Error> {
    let key_error = || {
        let length = sealing_key.len();
        program_error(&format!(
            "a sealing key of {length} characters is no {KEY_BYTES} bytes in hexadecimal"
        ))
    };
    let digits = sealing_key.trim().as_bytes();
    let (pairs, remainder) = digits.as_chunks::<2>();
    let digit_conformity = digits.iter().all(u8::is_ascii_hexdigit);
    if !digit_conformity || !remainder.is_empty() || pairs.len() != KEY_BYTES {
        return Err(key_error());
    }
    let mut key = [0; KEY_BYTES];
    for (byte, pair) in key.iter_mut().zip(pairs) {
        let text = core::str::from_utf8(pair).map_err(|_| key_error())?;
        *byte = u8::from_str_radix(text, RADIX).map_err(|_| key_error())?;
    }
    Ok(key)
}

impl TryFrom<&str> for SealingIdentity {
    type Error = Error;

    fn try_from(sealing_key: &str) -> Result<Self, Self::Error> {
        let key = try_decode_key(sealing_key)?;
        let prefix = Hrp::parse(IDENTITY_PREFIX).map_err(|error| program_error(&error))?;
        let text = bech32_encode(prefix, &key).to_uppercase();
        Ok(Self { text })
    }
}

impl SealingIdentity {
    #[must_use]
    pub fn text(&self) -> &str {
        &self.text
    }

    pub fn try_derive_recipient(&self) -> Result<String, Error> {
        let identity = self
            .text
            .parse::<x25519::Identity>()
            .map_err(|error| program_error(&error))?;
        Ok(identity.to_public().to_string())
    }
}

#[cfg(test)]
mod tests {
    use core::fmt::Write as _;

    use bech32::primitives::decode::CheckedHrpstring;

    use super::*;

    const AGE_IDENTITY: &str =
        "AGE-SECRET-KEY-1GQ9778VQXMMJVE8SK7J6VT8UJ4HDQAJUVSFCWCM02D8GEWQ72PVQ2Y5J33";
    const AGE_RECIPIENT: &str = "age1t7rxyev2z3rw82stdlrrepyc39nvn86l5078zqkf5uasdy86jp6svpy7pa";

    fn identity_key(identity: &str) -> Result<String, String> {
        let parsed =
            CheckedHrpstring::new::<bech32::Bech32>(identity).map_err(|error| error.to_string())?;
        let key = parsed.byte_iter().fold(String::new(), |mut text, byte| {
            write!(text, "{byte:02x}").ok();
            text
        });
        Ok(key)
    }

    #[test]
    fn a_sealing_key_is_the_scalar_of_the_identity_of_x25519_that_age_encodes() {
        let key = identity_key(AGE_IDENTITY);

        let identity = key.and_then(|key| {
            SealingIdentity::try_from(key.as_str()).map_err(|error| error.to_string())
        });

        let text = identity.map(|identity| identity.text().to_owned());
        assert_eq!(text, Ok(AGE_IDENTITY.to_owned()));
    }

    #[test]
    fn the_recipient_of_a_sealing_key_is_the_recipient_age_derives_from_its_identity() {
        let key = identity_key(AGE_IDENTITY);

        let recipient = key.and_then(|key| {
            SealingIdentity::try_from(key.as_str())
                .and_then(|identity| identity.try_derive_recipient())
                .map_err(|error| error.to_string())
        });

        assert_eq!(recipient, Ok(AGE_RECIPIENT.to_owned()));
    }

    #[test]
    fn a_sealing_key_of_the_keyring_with_its_newline_derives_the_same_identity() {
        let key = identity_key(AGE_IDENTITY).map(|key| format!("{key}\n"));

        let identity = key.and_then(|key| {
            SealingIdentity::try_from(key.as_str()).map_err(|error| error.to_string())
        });

        let text = identity.map(|identity| identity.text().to_owned());
        assert_eq!(text, Ok(AGE_IDENTITY.to_owned()));
    }

    #[test]
    fn a_sealing_key_that_is_no_32_bytes_in_hexadecimal_derives_nothing() {
        let key = "ab01";

        let identity = SealingIdentity::try_from(key);

        assert!(identity.is_err());
    }

    #[test]
    fn a_sealing_key_with_a_letter_beyond_hexadecimal_derives_nothing() {
        let key = "zz".repeat(32);

        let identity = SealingIdentity::try_from(key.as_str());

        assert!(identity.is_err());
    }
}
