use std::io::Write as _;

use transition_application::port::activity_log;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct ActivityLog;

impl From<()> for ActivityLog {
    fn from((): ()) -> Self {
        Self
    }
}

impl activity_log::ActivityLog for ActivityLog {
    fn record(&self, line: &str) {
        let mut standard_error = std::io::stderr().lock();
        let outcome = writeln!(standard_error, "{line}");
        drop(outcome);
    }
}
