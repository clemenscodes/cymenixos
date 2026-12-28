use alloc::borrow::ToOwned;

use crate::Error;
use crate::percentage::Percentage;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum BrightnessAdjustment {
    Setting { brightness: Percentage },
    Change { difference: i64 },
}

impl TryFrom<&str> for BrightnessAdjustment {
    type Error = Error;

    fn try_from(text: &str) -> Result<Self, Self::Error> {
        let form_error = |_| Error::AdjustmentForm {
            text: text.to_owned(),
        };
        if text.starts_with('+') || text.starts_with('-') {
            let difference = text.parse::<i64>().map_err(form_error)?;
            return Ok(Self::Change { difference });
        }
        let value = text.parse::<i64>().map_err(form_error)?;
        let brightness = Percentage::try_from(value)?;
        Ok(Self::Setting { brightness })
    }
}

impl BrightnessAdjustment {
    pub fn try_brightness(&self, current: Percentage) -> Result<Percentage, Error> {
        match self {
            Self::Setting { brightness } => Ok(*brightness),
            Self::Change { difference } => {
                let sum = i64::from(current.value()).saturating_add(*difference);
                let bounded = sum.clamp(0, 100);
                Percentage::try_from(bounded)
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_signed_value_changes_the_brightness_within_its_range() -> Result<(), Error> {
        let adjustment = BrightnessAdjustment::try_from("+25")?;
        let current = Percentage::try_from(90)?;

        let brightness = adjustment.try_brightness(current)?;

        assert_eq!(brightness, Percentage::FULL);
        Ok(())
    }

    #[test]
    fn a_plain_value_sets_the_brightness() -> Result<(), Error> {
        let adjustment = BrightnessAdjustment::try_from("40")?;

        let brightness = adjustment.try_brightness(Percentage::FULL)?;

        assert_eq!(brightness.value(), 40);
        Ok(())
    }

    #[test]
    fn a_text_without_digits_is_no_adjustment() {
        let text = "bright";

        let outcome = BrightnessAdjustment::try_from(text);

        let expectation = Err(Error::AdjustmentForm {
            text: "bright".to_owned(),
        });
        assert_eq!(outcome, expectation);
    }
}
