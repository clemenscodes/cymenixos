use std::sync::Mutex;

use crate::port::card_notice::CardNotice;

#[derive(Debug, Default)]
pub struct CardNoticeFixture {
    windows: Mutex<Vec<String>>,
}

impl CardNoticeFixture {
    pub fn windows(&self) -> Vec<String> {
        self.windows
            .lock()
            .map(|windows| windows.clone())
            .unwrap_or_default()
    }

    fn note_window(&self, window: &str) {
        if let Ok(mut windows) = self.windows.lock() {
            windows.push(window.to_owned());
        }
    }
}

impl CardNotice for CardNoticeFixture {
    fn show(&self, text: &str) {
        self.note_window(text);
    }

    fn close(&self) {
        self.note_window("closed");
    }
}
