use core::time::Duration;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct RetryParts {
    pub interval: Duration,
    pub time_bound: Duration,
}
