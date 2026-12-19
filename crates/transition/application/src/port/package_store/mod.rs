use transition_core_package::closure::Closure;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum ConfigurationOutput {
    Generation,
    Closure,
    MemoryImage,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ConfigurationRequest {
    pub location: Option<String>,
    pub build_arguments: Vec<String>,
    pub output: ConfigurationOutput,
}

pub trait PackageStore {
    type Error: core::error::Error;

    fn store_directory(&self) -> &str;

    fn try_realise_configuration(
        &self,
        configuration: &ConfigurationRequest,
    ) -> Result<String, Self::Error>;

    fn try_read_closure(&self, paths: &[String]) -> Result<Closure, Self::Error>;

    fn try_protect_store(&self) -> Result<(), Self::Error>;
}
