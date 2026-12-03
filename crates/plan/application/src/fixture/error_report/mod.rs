use core::cell::RefCell;
use std::rc::Rc;

use crate::port::error_report::ErrorReport;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Default)]
pub struct ErrorReportFixture {
    reports: Rc<RefCell<Vec<String>>>,
}

impl From<Rc<RefCell<Vec<String>>>> for ErrorReportFixture {
    fn from(reports: Rc<RefCell<Vec<String>>>) -> Self {
        Self { reports }
    }
}

impl ErrorReportFixture {
    pub fn reports(&self) -> Vec<String> {
        self.reports.borrow().clone()
    }
}

impl ErrorReport for ErrorReportFixture {
    fn report_error(&self, step_name: &str, status_text: &str) {
        let report = format!("{step_name}: {status_text}");
        self.reports.borrow_mut().push(report);
    }
}
