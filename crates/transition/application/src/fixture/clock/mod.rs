use core::time::Duration;
use std::sync::Mutex;

use crate::port::clock::Clock;

#[derive(Debug, Default)]
pub struct ClockFixture {
    elapsed_time: Mutex<Duration>,
}

impl Clock for ClockFixture {
    fn elapsed_time(&self) -> Duration {
        self.elapsed_time
            .lock()
            .map_or(Duration::ZERO, |elapsed_time| *elapsed_time)
    }

    fn pause(&self, duration: Duration) {
        if let Ok(mut elapsed_time) = self.elapsed_time.lock() {
            *elapsed_time += duration;
        }
    }
}
