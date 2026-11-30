pub mod parts;

use crate::percentage::Percentage;
use parts::RangeParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct Range {
    minimum: u32,
    maximum: u32,
}

impl From<RangeParts> for Range {
    fn from(parts: RangeParts) -> Self {
        let RangeParts { minimum, maximum } = parts;
        Self { minimum, maximum }
    }
}

impl Range {
    #[must_use]
    pub fn minimum(&self) -> u32 {
        self.minimum
    }

    #[must_use]
    pub fn maximum(&self) -> u32 {
        self.maximum
    }

    #[must_use]
    pub fn value(&self, percentage: Percentage) -> u32 {
        let share = u32::from(percentage.value());
        let offset = |span: u32| span / 100 * share + (span % 100 * share + 50) / 100;
        if self.maximum >= self.minimum {
            self.minimum + offset(self.maximum - self.minimum)
        } else {
            self.minimum - offset(self.minimum - self.maximum)
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::Error;

    #[test]
    fn a_percentage_of_a_range_counts_from_its_minimum() -> Result<(), Error> {
        let parts = RangeParts {
            minimum: 100,
            maximum: 300,
        };
        let range = Range::from(parts);
        let percentage = Percentage::try_from(25)?;

        let value = range.value(percentage);

        assert_eq!(value, 150);
        Ok(())
    }

    #[test]
    fn a_range_that_counts_downwards_yields_its_maximum_at_full() {
        let parts = RangeParts {
            minimum: 255,
            maximum: 0,
        };
        let range = Range::from(parts);

        let value = range.value(Percentage::FULL);

        assert_eq!(value, 0);
    }
}
