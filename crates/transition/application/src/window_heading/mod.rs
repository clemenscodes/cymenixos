use std::env;
use std::sync::Mutex;
use std::sync::MutexGuard;
use std::sync::atomic::AtomicBool;
use std::sync::atomic::Ordering;

pub const HEADING_VARIABLE: &str = "CYMENIXOS_WINDOW_HEADING";
pub const STEP_VARIABLE: &str = "CYMENIXOS_WINDOW_STEP";
pub const STEP_MARK: &str = "{step}";

#[derive(Clone, Debug, Default, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct WindowHeading {
    pub text: String,
    pub step: usize,
}

static HEADING: Mutex<WindowHeading> = Mutex::new(WindowHeading {
    text: String::new(),
    step: 0,
});
static PIN_PRESENCE: AtomicBool = AtomicBool::new(false);

fn heading_guard() -> MutexGuard<'static, WindowHeading> {
    match HEADING.lock() {
        Ok(heading) => heading,
        Err(poisoned) => poisoned.into_inner(),
    }
}

pub fn set_window_heading(heading: &WindowHeading) {
    heading.clone_into(&mut heading_guard());
    PIN_PRESENCE.store(false, Ordering::SeqCst);
}

#[must_use]
pub fn window_heading() -> WindowHeading {
    let heading = heading_guard().clone();
    if !heading.text.is_empty() {
        return heading;
    }
    let text = env::var(HEADING_VARIABLE).unwrap_or_default();
    let step = env::var(STEP_VARIABLE)
        .ok()
        .and_then(|step| step.parse().ok())
        .unwrap_or_default();
    WindowHeading { text, step }
}

fn headed_text(text: &str, offset: usize) -> String {
    let heading = window_heading();
    if heading.text.is_empty() {
        return text.to_owned();
    }
    let step = (heading.step + offset).to_string();
    let heading_text = heading.text.replace(STEP_MARK, &step);
    format!("{heading_text}\n\n{text}")
}

#[must_use]
pub fn headed_prompt_text(text: &str) -> String {
    let headed = headed_text(text, 0);
    PIN_PRESENCE.store(true, Ordering::SeqCst);
    headed
}

#[must_use]
pub fn headed_repetition_text(text: &str) -> String {
    let headed = headed_text(text, 1);
    PIN_PRESENCE.store(true, Ordering::SeqCst);
    headed
}

#[must_use]
pub fn headed_notice_text(text: &str) -> String {
    let offset = usize::from(PIN_PRESENCE.load(Ordering::SeqCst));
    headed_text(text, offset)
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum DeploymentPart {
    Passphrase,
    Enrollment,
    Installation,
    Unlock,
}

#[derive(Clone, Copy, Debug, Default, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct DeploymentWindows {
    pub passphrase: usize,
    pub enrollment: usize,
    pub installation: usize,
    pub unlock: usize,
    pub typed_passphrase: bool,
}

impl DeploymentWindows {
    #[must_use]
    pub const fn total(&self) -> usize {
        self.passphrase + self.enrollment + self.installation + self.unlock
    }

    #[must_use]
    pub const fn first_step(&self, part: DeploymentPart) -> usize {
        let earlier = match part {
            DeploymentPart::Passphrase => 0,
            DeploymentPart::Enrollment => self.passphrase,
            DeploymentPart::Installation => self.passphrase + self.enrollment,
            DeploymentPart::Unlock => self.passphrase + self.enrollment + self.installation,
        };
        earlier + 1
    }

    #[must_use]
    pub fn heading(&self, host: &str, part: DeploymentPart, index: usize) -> WindowHeading {
        let purpose = match part {
            DeploymentPart::Passphrase if self.typed_passphrase => format!(
                "{host} now runs a temporary system from memory, so its disks can be erased and \
                 set up from scratch.\nThe new disks will be encrypted with the passphrase you \
                 type here. You enter it twice, so a typing error cannot lock you out."
            ),
            DeploymentPart::Passphrase => format!(
                "{host} now runs a temporary system from memory, so its disks can be erased and \
                 set up from scratch.\nThe new disks will be encrypted with a passphrase, which is \
                 stored encrypted for your cards,\nso you don't have to type it during the \
                 deployment."
            ),
            DeploymentPart::Enrollment => format!(
                "Each of your cards gets its own key slot on the disks of {host}.\nAfterwards, \
                 any one of your cards unlocks the disks together with the passphrase."
            ),
            DeploymentPart::Installation => format!(
                "{host} sets up its disks, installs the new system and signs its boot \
                 files.\nEach time {host} starts, it only boots files with a valid signature."
            ),
            DeploymentPart::Unlock => format!(
                "{host} has restarted into the installed system.\nIts disks stay locked until you \
                 enter the disk passphrase and one of your cards answers."
            ),
        };
        let total = self.total();
        WindowHeading {
            text: format!("Deployment of {host}, step {STEP_MARK} of {total}\n{purpose}"),
            step: self.first_step(part) + index,
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_steps_of_a_deployment_follow_the_windows_its_declaration_asks_for() {
        let windows = DeploymentWindows {
            passphrase: 2,
            enrollment: 1,
            installation: 2,
            unlock: 2,
            typed_passphrase: false,
        };
        let without_signature = DeploymentWindows {
            installation: 0,
            ..windows
        };

        set_window_heading(&windows.heading("oro", DeploymentPart::Passphrase, 0));
        let prompt = headed_prompt_text("Enter the PIV PIN.");
        let notice = headed_notice_text("Touch a blinking card.");
        set_window_heading(&without_signature.heading("oro", DeploymentPart::Unlock, 0));
        let unlock = headed_prompt_text("Enter the disk passphrase.");
        set_window_heading(&WindowHeading::default());

        assert!(prompt.starts_with("Deployment of oro, step 1 of 7\noro now runs"));
        assert!(notice.starts_with("Deployment of oro, step 2 of 7\noro now runs"));
        assert!(unlock.starts_with("Deployment of oro, step 4 of 5\noro has restarted"));
        assert_eq!(windows.first_step(DeploymentPart::Installation), 4);
    }
}
