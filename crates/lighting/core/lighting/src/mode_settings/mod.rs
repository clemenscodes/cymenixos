pub mod parts;

use alloc::vec::Vec;

use crate::color::Color;
use crate::direction::Direction;
use parts::ModeSettingsParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct ModeSettings {
    colors: Option<Vec<Color>>,
    speed: Option<u32>,
    brightness: Option<u32>,
    direction: Option<Direction>,
}

impl From<ModeSettingsParts> for ModeSettings {
    fn from(parts: ModeSettingsParts) -> Self {
        let ModeSettingsParts {
            colors,
            speed,
            brightness,
            direction,
        } = parts;
        Self {
            colors,
            speed,
            brightness,
            direction,
        }
    }
}

impl From<ModeSettings> for ModeSettingsParts {
    fn from(mode_settings: ModeSettings) -> Self {
        let ModeSettings {
            colors,
            speed,
            brightness,
            direction,
        } = mode_settings;
        Self {
            colors,
            speed,
            brightness,
            direction,
        }
    }
}

impl ModeSettings {
    #[must_use]
    pub fn maybe_colors(&self) -> Option<&[Color]> {
        self.colors.as_deref()
    }

    #[must_use]
    pub fn maybe_speed(&self) -> Option<u32> {
        self.speed
    }

    #[must_use]
    pub fn maybe_brightness(&self) -> Option<u32> {
        self.brightness
    }

    #[must_use]
    pub fn maybe_direction(&self) -> Option<Direction> {
        self.direction
    }
}
