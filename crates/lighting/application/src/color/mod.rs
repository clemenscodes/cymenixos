pub mod parts;

use lighting_core_lighting::color;

use crate::value_error::ValueError;
use parts::ColorParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct Color {
    color: color::Color,
}

impl Color {
    pub const BLACK: Self = Self {
        color: color::Color::BLACK,
    };

    #[must_use]
    pub fn red(&self) -> u8 {
        self.color.red()
    }

    #[must_use]
    pub fn green(&self) -> u8 {
        self.color.green()
    }

    #[must_use]
    pub fn blue(&self) -> u8 {
        self.color.blue()
    }
}

impl From<ColorParts> for Color {
    fn from(parts: ColorParts) -> Self {
        let ColorParts { red, green, blue } = parts;
        let color = color::Color::from(color::parts::ColorParts { red, green, blue });
        Self { color }
    }
}

impl TryFrom<&str> for Color {
    type Error = ValueError;

    fn try_from(text: &str) -> Result<Self, Self::Error> {
        let color = color::Color::try_from(text)?;
        Ok(Self { color })
    }
}

impl From<Color> for color::Color {
    fn from(color: Color) -> Self {
        color.color
    }
}

impl From<color::Color> for Color {
    fn from(color: color::Color) -> Self {
        Self { color }
    }
}
