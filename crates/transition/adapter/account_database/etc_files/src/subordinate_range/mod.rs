use core::fmt;

pub const FIRST_ACCOUNT_IDENTIFIER: u32 = 1000;
const FIRST_SUBORDINATE_IDENTIFIER: u64 = 100_000;
const RANGE_SIZE: u64 = 65_536;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct SubordinateRange {
    start: u64,
    size: u64,
}

impl From<u32> for SubordinateRange {
    fn from(identifier: u32) -> Self {
        let account_offset = identifier.saturating_sub(FIRST_ACCOUNT_IDENTIFIER);
        let offset = u64::from(account_offset);
        let start = FIRST_SUBORDINATE_IDENTIFIER + offset * RANGE_SIZE;
        Self {
            start,
            size: RANGE_SIZE,
        }
    }
}

impl fmt::Display for SubordinateRange {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        let Self { start, size } = self;
        write!(formatter, "{start}:{size}")
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_first_account_receives_the_range_from_100000_on() {
        let identifier = FIRST_ACCOUNT_IDENTIFIER;

        let range = SubordinateRange::from(identifier);

        let text = range.to_string();
        assert_eq!(text, "100000:65536");
    }

    #[test]
    fn the_range_of_the_next_account_follows_without_overlap() {
        let identifier = 1001;

        let range = SubordinateRange::from(identifier);

        let text = range.to_string();
        assert_eq!(text, "165536:65536");
    }

    #[test]
    fn a_range_is_written_as_its_start_and_its_size() {
        let identifier = 1002;

        let range = SubordinateRange::from(identifier);

        let text = range.to_string();
        assert_eq!(text, "231072:65536");
    }
}
