use core::time::Duration;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct Retry {
    interval: Duration,
    time_bound: Duration,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct RetryParts {
    pub interval: Duration,
    pub time_bound: Duration,
}

impl From<RetryParts> for Retry {
    fn from(parts: RetryParts) -> Self {
        let RetryParts {
            interval,
            time_bound,
        } = parts;
        Self {
            interval,
            time_bound,
        }
    }
}

impl Retry {
    #[must_use]
    pub fn interval(&self) -> Duration {
        self.interval
    }

    #[must_use]
    pub fn attempt_count(&self) -> u128 {
        let interval_nanoseconds = self.interval.as_nanos().max(1);
        let bound_nanoseconds = self.time_bound.as_nanos();
        let attempt_count = bound_nanoseconds / interval_nanoseconds;
        attempt_count.max(1)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_retry_attempts_as_often_as_its_interval_fits_into_its_time_bound() {
        let parts = RetryParts {
            interval: Duration::from_millis(100),
            time_bound: Duration::from_secs(2),
        };

        let retry = Retry::from(parts);

        let attempt_count = retry.attempt_count();
        assert_eq!(attempt_count, 20);
    }

    #[test]
    fn a_retry_attempts_at_least_once() {
        let parts = RetryParts {
            interval: Duration::from_secs(5),
            time_bound: Duration::from_secs(1),
        };

        let retry = Retry::from(parts);

        let attempt_count = retry.attempt_count();
        assert_eq!(attempt_count, 1);
    }

    #[test]
    fn a_retry_yields_its_interval() {
        let interval = Duration::from_millis(250);
        let parts = RetryParts {
            interval,
            time_bound: Duration::from_secs(1),
        };

        let retry = Retry::from(parts);

        let retry_interval = retry.interval();
        assert_eq!(retry_interval, interval);
    }
}
