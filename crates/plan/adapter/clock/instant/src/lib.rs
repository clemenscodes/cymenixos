use core::time::Duration;
use std::time::Instant;

use plan_application::port::clock;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct Clock {
    origin: Instant,
}

impl From<()> for Clock {
    fn from((): ()) -> Self {
        let origin = Instant::now();
        Self { origin }
    }
}

impl clock::Clock for Clock {
    fn read_time(&self) -> Duration {
        self.origin.elapsed()
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use clock::Clock as _;

    #[test]
    fn a_later_reading_of_the_clock_is_never_earlier() {
        let clock = Clock::from(());
        let first_reading = clock.read_time();

        let second_reading = clock.read_time();

        assert!(second_reading >= first_reading);
    }
}
