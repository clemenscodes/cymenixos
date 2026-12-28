use alloc::borrow::ToOwned;

use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;

pub mod parts;

use crate::Error;
use parts::DecimalParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct Decimal {
    value: u64,
    digit_count: u32,
}

impl TryFrom<DecimalParts<'_>> for Decimal {
    type Error = Error;

    fn try_from(parts: DecimalParts<'_>) -> Result<Self, Self::Error> {
        let DecimalParts { digits, notation } = parts;
        let notation_error = || Error::Notation {
            text: notation.to_owned(),
        };
        let mut value = 0u64;
        let mut digit_count = 0u32;
        for character in digits.chars() {
            let digit = character.to_digit(10).ok_or_else(notation_error)?;
            let digit_value = u64::from(digit);
            value = value
                .checked_mul(10)
                .and_then(|product| product.checked_add(digit_value))
                .ok_or_else(notation_error)?;
            digit_count += 1;
        }
        if digit_count == 0 {
            return Err(notation_error());
        }
        Ok(Self { value, digit_count })
    }
}

impl Decimal {
    #[must_use]
    pub fn value(&self) -> u64 {
        self.value
    }

    #[must_use]
    pub fn digit_count(&self) -> u32 {
        self.digit_count
    }
}

impl Layer for Decimal {
    type Layer = DomainLayer;
}

impl ValueObject for Decimal {}

#[cfg(test)]
mod tests {
    use super::*;
    use alloc::vec;
    use alloc::vec::Vec;

    #[test]
    fn digits_are_their_decimal_value_and_count() {
        let parts = DecimalParts {
            digits: "0042",
            notation: "0042M",
        };

        let decimal = Decimal::try_from(parts);

        let expectation = Ok(Decimal {
            value: 42,
            digit_count: 4,
        });
        assert_eq!(decimal, expectation);
    }

    #[test]
    fn no_digits_a_sign_or_an_overflow_are_an_error_naming_the_notation() {
        let digit_texts = ["", "+5", "5a", "99999999999999999999"];

        let decimals: Vec<Result<Decimal, Error>> = digit_texts
            .into_iter()
            .map(|digits| {
                let parts = DecimalParts {
                    digits,
                    notation: "text",
                };
                Decimal::try_from(parts)
            })
            .collect();

        let error = Err(Error::Notation {
            text: "text".to_owned(),
        });
        assert_eq!(
            decimals,
            vec![error.clone(), error.clone(), error.clone(), error]
        );
    }
}
