pub mod parts;

use lighting_core_lighting::configuration;

use crate::device::Device;
use crate::server_address::ServerAddress;
use parts::ConfigurationParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct Configuration {
    servers: Vec<ServerAddress>,
    devices: Vec<Device>,
}

impl From<ConfigurationParts> for Configuration {
    fn from(parts: ConfigurationParts) -> Self {
        let ConfigurationParts { servers, devices } = parts;
        Self { servers, devices }
    }
}

impl Configuration {
    #[must_use]
    pub fn servers(&self) -> &[ServerAddress] {
        &self.servers
    }

    #[must_use]
    pub fn devices(&self) -> &[Device] {
        &self.devices
    }
}

impl From<Configuration> for configuration::Configuration {
    fn from(configuration: Configuration) -> Self {
        let Configuration { servers, devices } = configuration;
        Self::from(configuration::parts::ConfigurationParts {
            servers: servers.into_iter().map(Into::into).collect(),
            devices: devices.into_iter().map(Into::into).collect(),
        })
    }
}
