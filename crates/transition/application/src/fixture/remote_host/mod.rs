use core::cell::RefCell;

use crate::fixture::error::FixtureError;
use crate::port::remote_host::RemoteAddress;
use crate::port::remote_host::RemoteHost;
use crate::port::remote_host::RemoteInstallation;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Default)]
pub struct RemoteHostFixture {
    failing_step: RefCell<Option<String>>,
    steps: RefCell<Vec<String>>,
}

impl RemoteHostFixture {
    pub fn fail_at(&self, step: &str) {
        *self.failing_step.borrow_mut() = Some(step.to_owned());
    }

    pub fn steps(&self) -> Vec<String> {
        self.steps.borrow().clone()
    }

    fn try_record(&self, step: &str, description: String) -> Result<(), FixtureError> {
        self.steps.borrow_mut().push(description);
        if self.failing_step.borrow().as_deref() == Some(step) {
            return Err(FixtureError::from(format!("{step} refused")));
        }
        Ok(())
    }
}

fn address_text(address: &RemoteAddress) -> String {
    format!("{}:{}", address.host, address.port)
}

impl RemoteHost for RemoteHostFixture {
    type Error = FixtureError;

    fn try_send_image(&self, address: &RemoteAddress, image: &str) -> Result<(), Self::Error> {
        let description = format!("image {image} to {}", address_text(address));
        self.try_record("image", description)
    }

    fn try_start_image(&self, address: &RemoteAddress) -> Result<(), Self::Error> {
        self.try_record("start", format!("start {}", address_text(address)))
    }

    fn try_await_image(&self, address: &RemoteAddress) -> Result<(), Self::Error> {
        self.try_record("session", format!("session {}", address_text(address)))
    }

    fn try_send_closure(&self, address: &RemoteAddress, closure: &str) -> Result<(), Self::Error> {
        let description = format!("closure {closure} to {}", address_text(address));
        self.try_record("closure", description)
    }

    fn try_install(
        &self,
        address: &RemoteAddress,
        installation: &RemoteInstallation,
    ) -> Result<(), Self::Error> {
        let description = format!(
            "installation {} over {} on {}",
            installation.generation,
            installation.overwrites.join(" "),
            address_text(address)
        );
        self.try_record("installation", description)
    }

    fn try_restart(&self, address: &RemoteAddress) -> Result<(), Self::Error> {
        self.try_record("restart", format!("restart {}", address_text(address)))
    }
}
