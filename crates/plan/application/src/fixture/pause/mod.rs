use core::cell::RefCell;
use core::time::Duration;

use crate::port::pause::Pause;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Default)]
pub struct PauseFixture {
    pauses: RefCell<Vec<Duration>>,
}

impl PauseFixture {
    pub fn pauses(&self) -> Vec<Duration> {
        self.pauses.borrow().clone()
    }
}

impl Pause for PauseFixture {
    fn pause(&self, duration: Duration) {
        self.pauses.borrow_mut().push(duration);
    }
}
