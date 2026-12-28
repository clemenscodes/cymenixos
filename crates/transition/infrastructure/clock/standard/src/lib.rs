use core::time::Duration;
use std::thread;
use std::time::Instant;

use transition_application::port::clock;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct Clock {
    start: Instant,
}

impl From<()> for Clock {
    fn from((): ()) -> Self {
        Self {
            start: Instant::now(),
        }
    }
}

impl clock::Clock for Clock {
    fn elapsed_time(&self) -> Duration {
        self.start.elapsed()
    }

    fn pause(&self, duration: Duration) {
        thread::sleep(duration);
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use clock::Clock as _;

    #[test]
    fn a_pause_lasts_at_least_as_long_as_requested() {
        let clock = Clock::from(());
        let start = clock.elapsed_time();
        let duration = Duration::from_millis(10);

        clock.pause(duration);

        assert!(clock.elapsed_time() >= start + duration);
    }
}
