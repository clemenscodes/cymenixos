use lighting_core_lighting::configuration::Configuration;

pub trait ConfigurationSource {
    type Error: core::error::Error;

    fn try_read_configuration(&self) -> Result<Configuration, Self::Error>;
}
