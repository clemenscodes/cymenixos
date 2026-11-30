use crate::Error;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct Percentage {
    value: u8,
}

impl Percentage {
    pub const FULL: Self = Self { value: 100 };

    #[must_use]
    pub fn value(&self) -> u8 {
        self.value
    }

    pub fn try_share(&self, whole: Self) -> Result<Self, Error> {
        let product = i64::from(self.value) * i64::from(whole.value);
        let rounded = (product + 50) / 100;
        Self::try_from(rounded)
    }
}

impl TryFrom<i64> for Percentage {
    type Error = Error;

    fn try_from(value: i64) -> Result<Self, Self::Error> {
        let range_error = Error::PercentageRange { value };
        let byte = u8::try_from(value).map_err(|_| range_error.clone())?;
        if byte > 100 {
            return Err(range_error);
        }
        Ok(Self { value: byte })
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_value_from_0_to_100_is_a_percentage() -> Result<(), Error> {
        let value = 42;

        let percentage = Percentage::try_from(value)?;

        assert_eq!(percentage.value(), 42);
        Ok(())
    }

    #[test]
    fn a_value_above_100_is_no_percentage() {
        let value = 101;

        let outcome = Percentage::try_from(value);

        assert_eq!(outcome, Err(Error::PercentageRange { value: 101 }));
    }

    #[test]
    fn a_share_of_a_percentage_rounds_to_the_nearest_percent() -> Result<(), Error> {
        let base = Percentage::try_from(75)?;
        let whole = Percentage::try_from(50)?;

        let share = base.try_share(whole)?;

        assert_eq!(share.value(), 38);
        Ok(())
    }
}
