use lighting_core_lighting::percentage;

use crate::value_error::ValueError;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct Percentage {
    percentage: percentage::Percentage,
}

impl Percentage {
    pub const FULL: Self = Self {
        percentage: percentage::Percentage::FULL,
    };

    #[must_use]
    pub fn value(&self) -> u8 {
        self.percentage.value()
    }
}

impl TryFrom<i64> for Percentage {
    type Error = ValueError;

    fn try_from(value: i64) -> Result<Self, Self::Error> {
        let percentage = percentage::Percentage::try_from(value)?;
        Ok(Self { percentage })
    }
}

impl From<Percentage> for percentage::Percentage {
    fn from(percentage: Percentage) -> Self {
        percentage.percentage
    }
}

impl From<percentage::Percentage> for Percentage {
    fn from(percentage: percentage::Percentage) -> Self {
        Self { percentage }
    }
}
