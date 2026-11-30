pub trait FailureReport {
    fn report_failure(&self, step_name: &str, status_text: &str);
}
