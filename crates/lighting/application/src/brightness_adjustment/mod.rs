use lighting_core_lighting::brightness_adjustment;

use crate::value_error::ValueError;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct BrightnessAdjustment {
    adjustment: brightness_adjustment::BrightnessAdjustment,
}

impl TryFrom<&str> for BrightnessAdjustment {
    type Error = ValueError;

    fn try_from(text: &str) -> Result<Self, Self::Error> {
        let adjustment = brightness_adjustment::BrightnessAdjustment::try_from(text)?;
        Ok(Self { adjustment })
    }
}

impl From<BrightnessAdjustment> for brightness_adjustment::BrightnessAdjustment {
    fn from(adjustment: BrightnessAdjustment) -> Self {
        adjustment.adjustment
    }
}
