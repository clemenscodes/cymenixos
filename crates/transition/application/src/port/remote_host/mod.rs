#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct RemoteAddress {
    pub host: String,
    pub port: u16,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct RemoteInstallation {
    pub generation: String,
    pub closure: String,
    pub overwrites: Vec<String>,
    pub key_file: Option<String>,
    pub passphrase_file: Option<String>,
}

pub trait RemoteHost {
    type Error: core::error::Error;

    fn try_send_image(&self, address: &RemoteAddress, image: &str) -> Result<(), Self::Error>;

    fn try_start_image(&self, address: &RemoteAddress) -> Result<(), Self::Error>;

    fn try_await_image(&self, address: &RemoteAddress) -> Result<(), Self::Error>;

    fn try_send_closure(&self, address: &RemoteAddress, closure: &str) -> Result<(), Self::Error>;

    fn try_install(
        &self,
        address: &RemoteAddress,
        installation: &RemoteInstallation,
    ) -> Result<(), Self::Error>;

    fn try_restart(&self, address: &RemoteAddress) -> Result<(), Self::Error>;
}
