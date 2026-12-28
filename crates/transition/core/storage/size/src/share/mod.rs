use alloc::borrow::ToOwned;
use alloc::string::ToString;
use core::fmt;

use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;

use crate::Error;
use crate::decimal::Decimal;
use crate::decimal::parts::DecimalParts;

const PERCENT: u64 = 100;
const DECIMAL_DIGIT_LIMIT: u32 = 6;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum Share {
    Whole,
    Fraction {
        scaled_percentage: u64,
        denominator: u64,
    },
}

impl TryFrom<&str> for Share {
    type Error = Error;

    fn try_from(text: &str) -> Result<Self, Self::Error> {
        let notation_error = || Error::Notation {
            text: text.to_owned(),
        };
        let percentage = text.strip_suffix('%').ok_or_else(notation_error)?;
        let integer_digits = percentage
            .split_once('.')
            .map_or(percentage, |(integer_part, _)| integer_part);
        let integer_parts = DecimalParts {
            digits: integer_digits,
            notation: text,
        };
        let integer = Decimal::try_from(integer_parts)?;
        let maybe_fraction = match percentage.split_once('.') {
            Some((_, fraction_digits)) => {
                let fraction_parts = DecimalParts {
                    digits: fraction_digits,
                    notation: text,
                };
                let fraction = Decimal::try_from(fraction_parts)?;
                Some(fraction)
            }
            None => None,
        };
        let decimal_digits = maybe_fraction.map_or(0, |fraction| fraction.digit_count());
        let fraction_value = maybe_fraction.map_or(0, |fraction| fraction.value());
        if decimal_digits > DECIMAL_DIGIT_LIMIT {
            return Err(notation_error());
        }
        let denominator = 10u64.pow(decimal_digits);
        let scaled_percentage = integer
            .value()
            .checked_mul(denominator)
            .and_then(|scaled_integer| scaled_integer.checked_add(fraction_value))
            .ok_or_else(notation_error)?;
        let whole_percentage = PERCENT * denominator;
        if scaled_percentage == 0 || scaled_percentage > whole_percentage {
            return Err(notation_error());
        }
        if scaled_percentage == whole_percentage {
            return Ok(Self::Whole);
        }
        Ok(Self::Fraction {
            scaled_percentage,
            denominator,
        })
    }
}

impl Share {
    #[must_use]
    pub fn portion(&self, byte_count: u64) -> u64 {
        match self {
            Self::Whole => byte_count,
            Self::Fraction {
                scaled_percentage,
                denominator,
            } => {
                let whole_percentage = PERCENT.saturating_mul(*denominator).max(1);
                let quotient = byte_count / whole_percentage;
                let remainder = byte_count % whole_percentage;
                let quotient_portion = quotient.saturating_mul(*scaled_percentage);
                let remainder_portion =
                    remainder.saturating_mul(*scaled_percentage) / whole_percentage;
                quotient_portion.saturating_add(remainder_portion)
            }
        }
    }
}

impl fmt::Display for Share {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Whole => write!(formatter, "{PERCENT}%"),
            Self::Fraction {
                scaled_percentage,
                denominator,
            } => {
                let divisor = (*denominator).max(1);
                let integer = scaled_percentage / divisor;
                let fraction = scaled_percentage % divisor;
                let width = divisor.to_string().len() - 1;
                if width == 0 {
                    write!(formatter, "{integer}%")
                } else {
                    write!(formatter, "{integer}.{fraction:0width$}%")
                }
            }
        }
    }
}

impl Layer for Share {
    type Layer = DomainLayer;
}

impl ValueObject for Share {}

#[cfg(test)]
mod tests {
    use super::*;
    use alloc::string::String;
    use alloc::vec;
    use alloc::vec::Vec;

    #[test]
    fn a_hundred_percent_is_the_whole() {
        let texts = ["100%", "100.00%"];

        let shares: Vec<Result<Share, Error>> = texts.into_iter().map(Share::try_from).collect();

        assert_eq!(shares, vec![Ok(Share::Whole), Ok(Share::Whole)]);
    }

    #[test]
    fn a_decimal_share_retains_its_decimal_locations() {
        let text = "33.3%";

        let share = Share::try_from(text);

        let expectation = Ok(Share::Fraction {
            scaled_percentage: 333,
            denominator: 10,
        });
        assert_eq!(share, expectation);
    }

    #[test]
    fn a_share_of_zero_above_a_hundred_or_without_digits_is_an_error() {
        let texts = [
            "0%",
            "0.0%",
            "100.5%",
            "101%",
            "%",
            ".5%",
            "5.%",
            "50",
            "1.0000001%",
        ];

        let shares: Vec<Result<Share, Error>> = texts.into_iter().map(Share::try_from).collect();

        let expectation: Vec<Result<Share, Error>> = texts
            .into_iter()
            .map(|text| {
                Err(Error::Notation {
                    text: text.to_owned(),
                })
            })
            .collect();
        assert_eq!(shares, expectation);
    }

    #[test]
    fn a_share_is_its_portion_rounded_down() {
        let share = Share::Fraction {
            scaled_percentage: 333,
            denominator: 10,
        };

        let portion = share.portion(1000);

        assert_eq!(portion, 333);
    }

    #[test]
    fn the_portion_of_a_share_of_a_large_count_does_not_overflow() {
        let share = Share::Fraction {
            scaled_percentage: 50,
            denominator: 1,
        };

        let portion = share.portion(u64::MAX);

        assert_eq!(portion, u64::MAX / 2);
    }

    #[test]
    fn the_whole_is_the_entire_count() {
        let share = Share::Whole;

        let portion = share.portion(4096);

        assert_eq!(portion, 4096);
    }

    #[test]
    fn a_share_shows_its_percentage() {
        let shares = [
            Share::Whole,
            Share::Fraction {
                scaled_percentage: 50,
                denominator: 1,
            },
            Share::Fraction {
                scaled_percentage: 305,
                denominator: 100,
            },
        ];

        let texts: Vec<String> = shares.iter().map(Share::to_string).collect();

        assert_eq!(texts, vec!["100%", "50%", "3.05%"]);
    }
}
