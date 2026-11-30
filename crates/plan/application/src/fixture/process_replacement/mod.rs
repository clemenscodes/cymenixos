use core::cell::RefCell;
use core::convert::Infallible;
use std::rc::Rc;

use crate::command::Command;
use crate::fixture::command_line;
use crate::fixture::error::FixtureError;
use crate::port::process_replacement::ProcessReplacement;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Default)]
pub struct ProcessReplacementFixture {
    replacements: RefCell<Vec<String>>,
    reports: Rc<RefCell<Vec<String>>>,
    reports_before_replacement: RefCell<Vec<usize>>,
}

impl From<Rc<RefCell<Vec<String>>>> for ProcessReplacementFixture {
    fn from(reports: Rc<RefCell<Vec<String>>>) -> Self {
        Self {
            replacements: RefCell::default(),
            reports,
            reports_before_replacement: RefCell::default(),
        }
    }
}

impl ProcessReplacementFixture {
    pub fn replacements(&self) -> Vec<String> {
        self.replacements.borrow().clone()
    }

    pub fn reports_before_replacement(&self) -> Vec<usize> {
        self.reports_before_replacement.borrow().clone()
    }
}

impl ProcessReplacement for ProcessReplacementFixture {
    type Error = FixtureError;

    fn try_replace_process(&self, command: &Command) -> Result<Infallible, Self::Error> {
        let line = command_line(command);
        self.replacements.borrow_mut().push(line);
        let report_count = self.reports.borrow().len();
        self.reports_before_replacement
            .borrow_mut()
            .push(report_count);
        let description = "the fixture replaces no process";
        Err(FixtureError::from(description))
    }
}
