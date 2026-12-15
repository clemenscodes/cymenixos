use core::cell::RefCell;

use crate::port::activity_log::ActivityLog;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Default)]
pub struct ActivityLogFixture {
    lines: RefCell<Vec<String>>,
}

impl ActivityLogFixture {
    pub fn lines(&self) -> Vec<String> {
        self.lines.borrow().clone()
    }
}

impl ActivityLog for ActivityLogFixture {
    fn record(&self, line: &str) {
        self.lines.borrow_mut().push(line.to_owned());
    }
}
