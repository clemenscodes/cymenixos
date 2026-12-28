pub mod parts;

use lighting_core_lighting::lighting_state;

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

impl From<LightingState> for lighting_state::LightingState {
    fn from(lighting_state: LightingState) -> Self {
        let LightingState {
            appearance,
            brightness,
        } = lighting_state;
        Self::from(lighting_state::parts::LightingStateParts {
            appearance: appearance.into(),
            brightness: brightness.into(),
        })
    }
}

impl From<lighting_state::LightingState> for LightingState {
    fn from(lighting_state: lighting_state::LightingState) -> Self {
        let lighting_state::parts::LightingStateParts {
            appearance,
            brightness,
        } = lighting_state.into();
        Self {
            appearance: appearance.into(),
            brightness: brightness.into(),
        }
    }
}
