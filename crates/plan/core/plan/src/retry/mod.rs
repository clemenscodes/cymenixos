pub mod decision;
pub mod parts;

use core::time::Duration;

use decision::Decision;
use parts::RetryParts;

pub const SHORTEST_INTERVAL: Duration = Duration::from_millis(10);

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct Retry {
    interval: Duration,
    time_bound: Duration,
}

impl From<RetryParts> for Retry {
    fn from(parts: RetryParts) -> Self {
        let RetryParts {
            interval,
            time_bound,
        } = parts;
        Self {
            interval: interval.max(SHORTEST_INTERVAL),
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
    pub fn time_bound(&self) -> Duration {
        self.time_bound
    }

    #[must_use]
    pub fn decide_attempt(&self, elapsed_time: Duration) -> Decision {
        let next_attempt_time = elapsed_time.saturating_add(self.interval);
        if next_attempt_time <= self.time_bound {
            Decision::Attempt
        } else {
            Decision::Expiry
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_retry_attempts_again_while_the_next_attempt_starts_within_its_time_bound() {
        let parts = RetryParts {
            interval: Duration::from_millis(100),
            time_bound: Duration::from_secs(2),
        };
        let retry = Retry::from(parts);

        let decision = retry.decide_attempt(Duration::from_millis(1900));

        assert_eq!(decision, Decision::Attempt);
    }

    #[test]
    fn a_retry_expires_once_the_next_attempt_would_start_after_its_time_bound() {
        let parts = RetryParts {
            interval: Duration::from_millis(100),
            time_bound: Duration::from_secs(2),
        };
        let retry = Retry::from(parts);

        let decision = retry.decide_attempt(Duration::from_millis(1901));

        assert_eq!(decision, Decision::Expiry);
    }

    #[test]
    fn a_retry_counts_the_time_its_attempts_take_and_not_their_count() {
        let parts = RetryParts {
            interval: Duration::from_millis(100),
            time_bound: Duration::from_secs(2),
        };
        let retry = Retry::from(parts);

        let decision = retry.decide_attempt(Duration::from_secs(5));

        assert_eq!(decision, Decision::Expiry);
    }

    #[test]
    fn a_retry_yields_its_interval_and_its_time_bound() {
        let interval = Duration::from_millis(250);
        let time_bound = Duration::from_secs(1);
        let parts = RetryParts {
            interval,
            time_bound,
        };

        let retry = Retry::from(parts);

        assert_eq!(retry.interval(), interval);
        assert_eq!(retry.time_bound(), time_bound);
    }

    #[test]
    fn a_retry_raises_an_interval_of_zero_to_the_shortest_interval() {
        let parts = RetryParts {
            interval: Duration::ZERO,
            time_bound: Duration::from_secs(1),
        };

        let retry = Retry::from(parts);

        assert_eq!(retry.interval(), SHORTEST_INTERVAL);
    }
}
