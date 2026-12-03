pub trait ErrorReport {
    fn report_error(&self, step_name: &str, status_text: &str);
}
