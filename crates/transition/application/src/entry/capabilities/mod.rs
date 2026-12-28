use core::fmt;

use transition_core_entry::capabilities;

use crate::entry::value_error::ValueError;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct Capabilities {
    capabilities: capabilities::Capabilities,
}

impl TryFrom<&str> for Capabilities {
    type Error = ValueError;

    fn try_from(text: &str) -> Result<Self, Self::Error> {
        let capabilities = capabilities::Capabilities::try_from(text)?;
        Ok(Self { capabilities })
    }
}

impl Capabilities {
    #[must_use]
    pub fn effective(&self) -> u64 {
        self.capabilities.effective()
    }

    #[must_use]
    pub fn inheritable(&self) -> u64 {
        self.capabilities.inheritable()
    }

    #[must_use]
    pub fn permitted(&self) -> u64 {
        self.capabilities.permitted()
    }
}

impl fmt::Display for Capabilities {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        self.capabilities.fmt(formatter)
    }
}

impl From<Capabilities> for capabilities::Capabilities {
    fn from(value: Capabilities) -> Self {
        value.capabilities
    }
}

impl From<capabilities::Capabilities> for Capabilities {
    fn from(capabilities: capabilities::Capabilities) -> Self {
        Self { capabilities }
    }
}
