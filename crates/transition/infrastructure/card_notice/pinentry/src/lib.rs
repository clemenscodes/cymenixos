use std::env;
use std::io::Write as _;
use std::process::Child;
use std::process::Command;
use std::process::Stdio;
use std::sync::Mutex;
use std::sync::MutexGuard;

use rustix::io::Errno;
use rustix::process::Pid;
use rustix::process::Signal;
use rustix::process::kill_process;
use transition_application::port::card_notice;
use transition_application::window_heading::headed_notice_text;

const PROGRAM_VARIABLE: &str = "PINENTRY_PROGRAM";

#[derive(Debug, Default)]
pub struct CardNotice {
    window: Mutex<Option<Child>>,
}

impl From<()> for CardNotice {
    fn from((): ()) -> Self {
        Self::default()
    }
}

#[must_use]
pub fn notice_requests(text: &str) -> String {
    let escaped = text
        .trim_end()
        .replace('%', "%25")
        .replace('\r', "%0D")
        .replace('\n', "%0A");
    format!("SETDESC {escaped}\nMESSAGE\nBYE\n")
}

impl CardNotice {
    fn window(&self) -> MutexGuard<'_, Option<Child>> {
        match self.window.lock() {
            Ok(window) => window,
            Err(poisoned) => poisoned.into_inner(),
        }
    }
}

fn close_window(window: &mut Option<Child>) {
    let Some(mut child) = window.take() else {
        return;
    };
    match kill_process(Pid::from_child(&child), Signal::TERM) {
        Ok(()) => {}
        Err(error) if error == Errno::SRCH => {}
        Err(error) => eprintln!("cymenixos: the window of a card was not closed: {error}"),
    }
    if let Err(error) = child.wait() {
        eprintln!("cymenixos: the window of a card did not end: {error}");
    }
}

impl card_notice::CardNotice for CardNotice {
    fn show(&self, text: &str) {
        let mut window = self.window();
        close_window(&mut window);
        let Ok(program) = env::var(PROGRAM_VARIABLE) else {
            return;
        };
        let text = headed_notice_text(text);
        let spawned = Command::new(&program)
            .stdin(Stdio::piped())
            .stdout(Stdio::null())
            .spawn();
        let mut child = match spawned {
            Ok(child) => child,
            Err(error) => {
                eprintln!("cymenixos: {program} shows no window of a card: {error}");
                return;
            }
        };
        if let Some(mut input) = child.stdin.take()
            && let Err(error) = input.write_all(notice_requests(&text).as_bytes())
        {
            eprintln!("cymenixos: {program} shows no window of a card: {error}");
        }
        *window = Some(child);
    }

    fn close(&self) {
        close_window(&mut self.window());
    }
}

impl Drop for CardNotice {
    fn drop(&mut self) {
        close_window(&mut self.window());
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_notice_reaches_the_pinentry_as_its_description_and_a_message() {
        let requests = notice_requests("Touch a card\nfor 50% of oro\n");

        assert_eq!(
            requests,
            "SETDESC Touch a card%0Afor 50%25 of oro\nMESSAGE\nBYE\n"
        );
    }

    #[test]
    fn a_notice_without_a_window_closes_in_silence() {
        let notice = CardNotice::from(());

        card_notice::CardNotice::close(&notice);

        assert!(notice.window().is_none());
    }
}
