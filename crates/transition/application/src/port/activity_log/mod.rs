pub trait ActivityLog: Sync {
    fn record(&self, line: &str);
}
