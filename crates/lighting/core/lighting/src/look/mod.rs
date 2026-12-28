pub mod parts;

use alloc::string::String;
use alloc::vec::Vec;

use crate::color::Color;
use crate::direction::Direction;
use crate::percentage::Percentage;
use parts::LookParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Look {
    effect: String,
    colors: Vec<Color>,
    speed: Option<Percentage>,
    brightness: Option<Percentage>,
    direction: Option<Direction>,
}

impl From<LookParts> for Look {
    fn from(parts: LookParts) -> Self {
        let LookParts {
            effect,
            colors,
            speed,
            brightness,
            direction,
        } = parts;
        Self {
            effect,
            colors,
            speed,
            brightness,
            direction,
        }
    }
}

impl Look {
    #[must_use]
    pub fn effect(&self) -> &str {
        &self.effect
    }

    #[must_use]
    pub fn colors(&self) -> &[Color] {
        &self.colors
    }

    #[must_use]
    pub fn maybe_speed(&self) -> Option<Percentage> {
        self.speed
    }

    #[must_use]
    pub fn maybe_brightness(&self) -> Option<Percentage> {
        self.brightness
    }

    #[must_use]
    pub fn maybe_direction(&self) -> Option<Direction> {
        self.direction
    }
}
