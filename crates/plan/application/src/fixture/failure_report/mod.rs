use core::cell::RefCell;
use std::rc::Rc;

use crate::port::failure_report::FailureReport;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Default)]
pub struct FailureReportFixture {
    reports: Rc<RefCell<Vec<String>>>,
}

impl From<Rc<RefCell<Vec<String>>>> for FailureReportFixture {
    fn from(reports: Rc<RefCell<Vec<String>>>) -> Self {
        Self { reports }
    }
}

impl FailureReportFixture {
    pub fn reports(&self) -> Vec<String> {
        self.reports.borrow().clone()
    }
}

impl FailureReport for FailureReportFixture {
    fn report_failure(&self, step_name: &str, status_text: &str) {
        let report = format!("{step_name}: {status_text}");
        self.reports.borrow_mut().push(report);
    }
}
