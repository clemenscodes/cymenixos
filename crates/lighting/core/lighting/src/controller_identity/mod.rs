pub mod parts;

use alloc::string::String;

use crate::controller::Controller;
use crate::identity_match::IdentityMatch;
use parts::ControllerIdentityParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct ControllerIdentity {
    name: String,
    serial: Option<String>,
}

impl From<ControllerIdentityParts> for ControllerIdentity {
    fn from(parts: ControllerIdentityParts) -> Self {
        let ControllerIdentityParts { name, serial } = parts;
        Self { name, serial }
    }
}

impl ControllerIdentity {
    #[must_use]
    pub fn name(&self) -> &str {
        &self.name
    }

    #[must_use]
    pub fn maybe_serial(&self) -> Option<&str> {
        self.serial.as_deref()
    }

    #[must_use]
    pub fn maybe_match(&self, controller: &Controller) -> Option<IdentityMatch> {
        match &self.serial {
            Some(serial) if serial == controller.serial() => Some(IdentityMatch::Serial),
            None if self.name == controller.name() => Some(IdentityMatch::Name),
            Some(_) | None => None,
        }
    }
}
