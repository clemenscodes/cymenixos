use core::fmt;

use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;

use crate::Error;
use crate::quantity::Quantity;
use crate::share::Share;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum Size {
    Amount { quantity: Quantity },
    Share { share: Share },
}

impl TryFrom<&str> for Size {
    type Error = Error;

    fn try_from(text: &str) -> Result<Self, Self::Error> {
        if text.ends_with('%') {
            let share = Share::try_from(text)?;
            Ok(Self::Share { share })
        } else {
            let quantity = Quantity::try_from(text)?;
            Ok(Self::Amount { quantity })
        }
    }
}

impl fmt::Display for Size {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Amount { quantity } => write!(formatter, "{quantity}"),
            Self::Share { share } => write!(formatter, "{share}"),
        }
    }
}

impl Layer for Size {
    type Layer = DomainLayer;
}

impl ValueObject for Size {}

#[cfg(test)]
mod tests {
    use super::*;
    use alloc::borrow::ToOwned;
    use alloc::string::ToString;

    #[test]
    fn a_text_with_a_unit_is_an_amount() {
        let text = "4G";

        let size = Size::try_from(text);

        let quantity = Quantity::from(4 * 1024 * 1024 * 1024);
        assert_eq!(size, Ok(Size::Amount { quantity }));
    }

    #[test]
    fn a_text_with_a_percent_sign_is_a_share() {
        let text = "50%";

        let size = Size::try_from(text);

        let share = Share::Fraction {
            scaled_percentage: 50,
            denominator: 1,
        };
        assert_eq!(size, Ok(Size::Share { share }));
    }

    #[test]
    fn a_text_that_is_neither_is_an_error_naming_the_text() {
        let text = "half";

        let size = Size::try_from(text);

        let expectation = Err(Error::Notation {
            text: "half".to_owned(),
        });
        assert_eq!(size, expectation);
    }

    #[test]
    fn a_size_error_names_the_text() {
        let error = Error::Notation {
            text: "12X".to_owned(),
        };

        let text = error.to_string();

        assert_eq!(text, "size 12X is neither an amount nor a share");
    }
}
