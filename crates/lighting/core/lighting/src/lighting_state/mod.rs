pub mod parts;

use crate::appearance::Appearance;
use crate::percentage::Percentage;
use parts::LightingStateParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct LightingState {
    appearance: Appearance,
    brightness: Percentage,
}

impl Default for LightingState {
    fn default() -> Self {
        Self {
            appearance: Appearance::Illumination,
            brightness: Percentage::FULL,
        }
    }
}

impl From<LightingStateParts> for LightingState {
    fn from(parts: LightingStateParts) -> Self {
        let LightingStateParts {
            appearance,
            brightness,
        } = parts;
        Self {
            appearance,
            brightness,
        }
    }
}

impl From<LightingState> for LightingStateParts {
    fn from(lighting_state: LightingState) -> Self {
        let LightingState {
            appearance,
            brightness,
        } = lighting_state;
        Self {
            appearance,
            brightness,
        }
    }
}

impl LightingState {
    #[must_use]
    pub fn appearance(&self) -> Appearance {
        self.appearance
    }

    #[must_use]
    pub fn brightness(&self) -> Percentage {
        self.brightness
    }
}
