use plan_application::port::error_report;
use std::io::Write as _;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct ErrorReport;

impl From<()> for ErrorReport {
    fn from((): ()) -> Self {
        Self
    }
}

impl error_report::ErrorReport for ErrorReport {
    fn report_error(&self, step_name: &str, status_text: &str) {
        writeln!(
            std::io::stderr(),
            "error: cymenixos plan: step {step_name} failed ({status_text})"
        )
        .ok();
    }
}
