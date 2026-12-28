pub mod parts;

use lighting_core_lighting::range;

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

impl From<Range> for range::Range {
    fn from(range: Range) -> Self {
        let Range { minimum, maximum } = range;
        Self::from(range::parts::RangeParts { minimum, maximum })
    }
}
