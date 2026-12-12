use core::cell::RefCell;
use core::time::Duration;
use std::rc::Rc;

use crate::port::clock::Clock;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Default)]
pub struct ClockFixture {
    time: Rc<RefCell<Duration>>,
    reading_duration: RefCell<Duration>,
}

impl From<Rc<RefCell<Duration>>> for ClockFixture {
    fn from(time: Rc<RefCell<Duration>>) -> Self {
        Self {
            time,
            reading_duration: RefCell::default(),
        }
    }
}

impl ClockFixture {
    pub fn insert_reading_duration(&self, reading_duration: Duration) {
        *self.reading_duration.borrow_mut() = reading_duration;
    }
}

impl Clock for ClockFixture {
    fn read_time(&self) -> Duration {
        let reading_duration = *self.reading_duration.borrow();
        let mut time = self.time.borrow_mut();
        let reading = *time;
        *time = reading.saturating_add(reading_duration);
        reading
    }
}
