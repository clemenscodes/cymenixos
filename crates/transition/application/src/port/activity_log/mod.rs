pub trait ActivityLog {
    fn record(&self, line: &str);
}
