pub mod device_document;
pub mod server_document;

use lighting_core_lighting::Error;
use lighting_core_lighting::configuration::Configuration;
use lighting_core_lighting::configuration::parts::ConfigurationParts;
use lighting_core_lighting::device::Device;
use lighting_core_lighting::server_address::ServerAddress;
use serde::Deserialize;

use device_document::DeviceDocument;
use server_document::ServerDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct ConfigurationDocument {
    servers: Vec<ServerDocument>,
    devices: Vec<DeviceDocument>,
}

impl TryFrom<ConfigurationDocument> for Configuration {
    type Error = Error;

    fn try_from(document: ConfigurationDocument) -> Result<Self, Self::Error> {
        let ConfigurationDocument { servers, devices } = document;
        let devices = devices
            .into_iter()
            .map(Device::try_from)
            .collect::<Result<Vec<_>, _>>()?;
        let parts = ConfigurationParts {
            servers: servers.into_iter().map(ServerAddress::from).collect(),
            devices,
        };
        Ok(Self::from(parts))
    }
}
