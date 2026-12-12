use core::cell::RefCell;
use core::time::Duration;
use std::rc::Rc;

use crate::port::pause::Pause;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Default)]
pub struct PauseFixture {
    pauses: RefCell<Vec<Duration>>,
    time: Rc<RefCell<Duration>>,
}

impl From<Rc<RefCell<Duration>>> for PauseFixture {
    fn from(time: Rc<RefCell<Duration>>) -> Self {
        Self {
            pauses: RefCell::default(),
            time,
        }
    }
}

impl PauseFixture {
    pub fn pauses(&self) -> Vec<Duration> {
        self.pauses.borrow().clone()
    }
}

impl Pause for PauseFixture {
    fn pause(&self, duration: Duration) {
        self.pauses.borrow_mut().push(duration);
        let mut time = self.time.borrow_mut();
        *time = time.saturating_add(duration);
    }
}
