use alloc::borrow::ToOwned;
use core::fmt;

use crate::Error;

const MODE_MAXIMUM: u32 = 0o7777;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct Mode {
    value: u32,
}

impl TryFrom<&str> for Mode {
    type Error = Error;

    fn try_from(text: &str) -> Result<Self, Self::Error> {
        let not_octal = || Error::ModeNotOctal {
            text: text.to_owned(),
        };
        if text.is_empty() || !text.chars().all(|digit| ('0'..='7').contains(&digit)) {
            return Err(not_octal());
        }
        let value = u32::from_str_radix(text, 8).map_err(|_| Error::ModeExcess {
            text: text.to_owned(),
        })?;
        if value > MODE_MAXIMUM {
            return Err(Error::ModeExcess {
                text: text.to_owned(),
            });
        }
        Ok(Self { value })
    }
}

impl From<u32> for Mode {
    fn from(value: u32) -> Self {
        Self {
            value: value & MODE_MAXIMUM,
        }
    }
}

impl Mode {
    #[must_use]
    pub fn value(&self) -> u32 {
        self.value
    }
}

impl fmt::Display for Mode {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(formatter, "{:04o}", self.value)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use alloc::string::String;
    use alloc::string::ToString;

    #[test]
    fn a_mode_of_four_octal_digits_parses() {
        let text = "0644";

        let mode = Mode::try_from(text);

        assert_eq!(mode.map(|value| value.value()), Ok(0o644));
    }

    #[test]
    fn a_mode_with_the_setuid_bit_parses() {
        let text = "4755";

        let mode = Mode::try_from(text);

        assert_eq!(mode.map(|value| value.value()), Ok(0o4755));
    }

    #[test]
    fn a_mode_with_the_sticky_bit_parses() {
        let text = "1777";

        let mode = Mode::try_from(text);

        assert_eq!(mode.map(|value| value.value()), Ok(0o1777));
    }

    #[test]
    fn a_mode_that_is_not_octal_is_an_error() {
        let text = "0689";

        let mode = Mode::try_from(text);

        let expectation = Err(Error::ModeNotOctal {
            text: "0689".to_owned(),
        });
        assert_eq!(mode, expectation);
    }

    #[test]
    fn an_empty_mode_is_an_error() {
        let text = "";

        let mode = Mode::try_from(text);

        let expectation = Err(Error::ModeNotOctal {
            text: String::new(),
        });
        assert_eq!(mode, expectation);
    }

    #[test]
    fn a_mode_above_the_special_bits_is_an_error() {
        let text = "10000";

        let mode = Mode::try_from(text);

        let expectation = Err(Error::ModeExcess {
            text: "10000".to_owned(),
        });
        assert_eq!(mode, expectation);
    }

    #[test]
    fn a_mode_displays_as_four_octal_digits() {
        let mode = Mode::try_from("755");

        let text = mode.map(|value| value.to_string());

        assert_eq!(text, Ok("0755".to_owned()));
    }
}
