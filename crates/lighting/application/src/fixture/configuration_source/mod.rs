use lighting_core_lighting::configuration::Configuration;

use crate::fixture::error::Error;
use crate::port::configuration_source;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ConfigurationSource {
    pub configuration: Configuration,
}

impl configuration_source::ConfigurationSource for ConfigurationSource {
    type Error = Error;

    fn try_read_configuration(&self) -> Result<Configuration, Self::Error> {
        Ok(self.configuration.clone())
    }
}
