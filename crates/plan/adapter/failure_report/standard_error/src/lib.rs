use plan_application::port::failure_report;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct FailureReport;

impl From<()> for FailureReport {
    fn from((): ()) -> Self {
        Self
    }
}

impl failure_report::FailureReport for FailureReport {
    fn report_failure(&self, step_name: &str, status_text: &str) {
        eprintln!("cymenixos-plan: the step {step_name} ended with {status_text}");
    }
}
