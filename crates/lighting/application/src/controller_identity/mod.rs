pub mod parts;

use lighting_core_lighting::controller_identity;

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
}

impl From<ControllerIdentity> for controller_identity::ControllerIdentity {
    fn from(controller_identity: ControllerIdentity) -> Self {
        let ControllerIdentity { name, serial } = controller_identity;
        Self::from(controller_identity::parts::ControllerIdentityParts { name, serial })
    }
}
