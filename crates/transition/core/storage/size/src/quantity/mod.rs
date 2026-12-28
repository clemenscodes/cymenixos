use alloc::borrow::ToOwned;
use core::fmt;

use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;

use crate::Error;
use crate::decimal::Decimal;
use crate::decimal::parts::DecimalParts;

const UNIT_BASE: u64 = 1024;
const UNIT_SYMBOLS: [&str; 4] = ["K", "M", "G", "T"];
const UNIT_NAMES: [&str; 7] = ["B", "KiB", "MiB", "GiB", "TiB", "PiB", "EiB"];

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct Quantity {
    byte_count: u64,
}

impl From<u64> for Quantity {
    fn from(byte_count: u64) -> Self {
        Self { byte_count }
    }
}

impl TryFrom<&str> for Quantity {
    type Error = Error;

    fn try_from(text: &str) -> Result<Self, Self::Error> {
        let notation_error = || Error::Notation {
            text: text.to_owned(),
        };
        let digit_length = text.len().saturating_sub(1);
        let digits = text.get(..digit_length).ok_or_else(notation_error)?;
        let symbol = text.get(digit_length..).ok_or_else(notation_error)?;
        let unit_index = UNIT_SYMBOLS
            .iter()
            .position(|unit_symbol| *unit_symbol == symbol)
            .ok_or_else(notation_error)?;
        let parts = DecimalParts {
            digits,
            notation: text,
        };
        let decimal = Decimal::try_from(parts)?;
        let multiplier = UNIT_SYMBOLS
            .iter()
            .take(unit_index)
            .try_fold(UNIT_BASE, |product, _| product.checked_mul(UNIT_BASE))
            .ok_or_else(notation_error)?;
        let byte_count = decimal
            .value()
            .checked_mul(multiplier)
            .filter(|count| *count > 0)
            .ok_or_else(notation_error)?;
        Ok(Self { byte_count })
    }
}

impl Quantity {
    #[must_use]
    pub fn byte_count(&self) -> u64 {
        self.byte_count
    }

    fn unit_index(self) -> usize {
        let mut unit_index = 0;
        let mut unit = 1u64;
        while let Some(larger_unit) = unit.checked_mul(UNIT_BASE) {
            let last_index = unit_index + 1 >= UNIT_NAMES.len();
            if self.byte_count < larger_unit || last_index {
                break;
            }
            unit = larger_unit;
            unit_index += 1;
        }
        unit_index
    }
}

impl fmt::Display for Quantity {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        let unit_index = self.unit_index();
        let unit = UNIT_NAMES
            .iter()
            .take(unit_index)
            .fold(1u64, |product, _| product.saturating_mul(UNIT_BASE));
        let unit_name = UNIT_NAMES.get(unit_index).copied().unwrap_or_default();
        let whole_count = self.byte_count / unit;
        let tenth_count = self.byte_count % unit * 10 / unit;
        if tenth_count == 0 {
            write!(formatter, "{whole_count} {unit_name}")
        } else {
            write!(formatter, "{whole_count}.{tenth_count} {unit_name}")
        }
    }
}

impl Layer for Quantity {
    type Layer = DomainLayer;
}

impl ValueObject for Quantity {}

#[cfg(test)]
mod tests {
    use super::*;
    use alloc::string::String;
    use alloc::string::ToString;
    use alloc::vec;
    use alloc::vec::Vec;

    #[test]
    fn an_amount_in_mebibytes_is_its_count_of_bytes() {
        let text = "256M";

        let quantity = Quantity::try_from(text);

        let expectation = Ok(Quantity::from(256 * 1024 * 1024));
        assert_eq!(quantity, expectation);
    }

    #[test]
    fn every_unit_is_a_power_of_1024() {
        let texts = ["3K", "3M", "3G", "3T"];

        let quantities: Vec<Result<Quantity, Error>> =
            texts.into_iter().map(Quantity::try_from).collect();

        let expectation = vec![
            Ok(Quantity::from(3 * 1024)),
            Ok(Quantity::from(3 * 1024 * 1024)),
            Ok(Quantity::from(3 * 1024 * 1024 * 1024)),
            Ok(Quantity::from(3 * 1024 * 1024 * 1024 * 1024)),
        ];
        assert_eq!(quantities, expectation);
    }

    #[test]
    fn a_text_without_a_unit_or_digits_or_with_a_sign_is_an_error() {
        let texts = [
            "256",
            "M",
            "",
            "+5M",
            "5MB",
            "0M",
            "99999999999T",
            "1.5G",
            "5m",
        ];

        let quantities: Vec<Result<Quantity, Error>> =
            texts.into_iter().map(Quantity::try_from).collect();

        let expectation: Vec<Result<Quantity, Error>> = texts
            .into_iter()
            .map(|text| {
                Err(Error::Notation {
                    text: text.to_owned(),
                })
            })
            .collect();
        assert_eq!(quantities, expectation);
    }

    #[test]
    fn a_quantity_shows_the_largest_unit_it_reaches_with_one_decimal() {
        let byte_counts = [512, 40 * 1024 * 1024 * 1024, 1536 * 1024, 2u64 << 40];

        let texts: Vec<String> = byte_counts
            .into_iter()
            .map(|byte_count| Quantity::from(byte_count).to_string())
            .collect();

        assert_eq!(texts, vec!["512 B", "40 GiB", "1.5 MiB", "2 TiB"]);
    }
}
