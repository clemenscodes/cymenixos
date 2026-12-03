use lighting_core_lighting::configuration::Configuration;

use crate::fixture::error::Error;
use crate::port::configuration_source;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ConfigurationSource {
    configuration: Configuration,
}

impl From<Configuration> for ConfigurationSource {
    fn from(configuration: Configuration) -> Self {
        Self { configuration }
    }
}

impl configuration_source::ConfigurationSource for ConfigurationSource {
    type Error = Error;

    fn try_read_configuration(&self) -> Result<Configuration, Self::Error> {
        Ok(self.configuration.clone())
    }
}
