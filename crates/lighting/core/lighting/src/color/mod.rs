pub mod parts;

use alloc::borrow::ToOwned;

use crate::Error;
use parts::ColorParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct Color {
    red: u8,
    green: u8,
    blue: u8,
}

impl Color {
    pub const BLACK: Self = Self {
        red: 0,
        green: 0,
        blue: 0,
    };

    #[must_use]
    pub fn red(&self) -> u8 {
        self.red
    }

    #[must_use]
    pub fn green(&self) -> u8 {
        self.green
    }

    #[must_use]
    pub fn blue(&self) -> u8 {
        self.blue
    }
}

impl From<ColorParts> for Color {
    fn from(parts: ColorParts) -> Self {
        let ColorParts { red, green, blue } = parts;
        Self { red, green, blue }
    }
}

impl TryFrom<&str> for Color {
    type Error = Error;

    fn try_from(text: &str) -> Result<Self, Self::Error> {
        let form_error = || Error::ColorForm {
            text: text.to_owned(),
        };
        let digit_presence = text.chars().all(|character| character.is_ascii_hexdigit());
        if text.len() != 6 || !digit_presence {
            return Err(form_error());
        }
        let channel = |start: usize| {
            let digits = text.get(start..start + 2).ok_or_else(form_error)?;
            u8::from_str_radix(digits, 16).map_err(|_| form_error())
        };
        let red = channel(0)?;
        let green = channel(2)?;
        let blue = channel(4)?;
        Ok(Self { red, green, blue })
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn six_hexadecimal_digits_are_a_color() -> Result<(), Error> {
        let text = "FF8000";

        let color = Color::try_from(text)?;

        let channels = [color.red(), color.green(), color.blue()];
        assert_eq!(channels, [255, 128, 0]);
        Ok(())
    }

    #[test]
    fn a_text_of_another_length_is_no_color() {
        let text = "FFF";

        let outcome = Color::try_from(text);

        let expectation = Err(Error::ColorForm {
            text: "FFF".to_owned(),
        });
        assert_eq!(outcome, expectation);
    }

    #[test]
    fn a_text_with_a_letter_beyond_f_is_no_color() {
        let text = "00GG00";

        let outcome = Color::try_from(text);

        let expectation = Err(Error::ColorForm {
            text: "00GG00".to_owned(),
        });
        assert_eq!(outcome, expectation);
    }
}
