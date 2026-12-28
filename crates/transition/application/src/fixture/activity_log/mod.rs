use std::sync::Mutex;

use crate::port::activity_log::ActivityLog;

#[derive(Debug, Default)]
pub struct ActivityLogFixture {
    lines: Mutex<Vec<String>>,
}

impl ActivityLogFixture {
    pub fn lines(&self) -> Vec<String> {
        self.lines
            .lock()
            .map(|lines| lines.clone())
            .unwrap_or_default()
    }
}

impl ActivityLog for ActivityLogFixture {
    fn record(&self, line: &str) {
        if let Ok(mut lines) = self.lines.lock() {
            lines.push(line.to_owned());
        }
    }
}
